const OTP_TTL = 300;
const SESSION_TTL = 600;
const MAX_ATTEMPTS = 5;
const encoder = new TextEncoder();

function response(data, status = 200) {
    return new Response(JSON.stringify(data), {
        status,
        headers: {
            "Content-Type": "application/json",
            "Cache-Control": "no-store",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
            "Access-Control-Allow-Headers": "Content-Type, Authorization"
        }
    });
}

function hex(bytes) {
    return Array.from(bytes, b => b.toString(16).padStart(2, "0")).join("");
}

function randomHex(length = 32) {
    const bytes = new Uint8Array(length);
    crypto.getRandomValues(bytes);
    return hex(bytes);
}

function randomOtp() {
    const bytes = new Uint32Array(1);
    crypto.getRandomValues(bytes);
    return String(bytes[0] % 1000000).padStart(6, "0");
}

async function hmac(value, secret) {
    const key = await crypto.subtle.importKey(
        "raw",
        encoder.encode(secret),
        { name: "HMAC", hash: "SHA-256" },
        false,
        ["sign"]
    );

    const signature = await crypto.subtle.sign(
        "HMAC",
        key,
        encoder.encode(value)
    );

    return hex(new Uint8Array(signature));
}

function safeEqual(a, b) {
    if (a.length !== b.length) return false;
    let difference = 0;
    for (let i = 0; i < a.length; i++) {
        difference |= a.charCodeAt(i) ^ b.charCodeAt(i);
    }
    return difference === 0;
}

async function readBody(request) {
    const raw = await request.text();
    if (raw.length > 8192) throw new Error("REQUEST_TOO_LARGE");
    return JSON.parse(raw);
}

function validEmail(email) {
    return typeof email === "string" &&
        email.length <= 254 &&
        /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

async function rateLimit(db, key, now, windowSeconds, maxRequests) {
    const windowStart = now - windowSeconds;
    const result = await db.prepare(`
        INSERT INTO rate_limits
            (bucket_key, window_started_at, request_count, expires_at)
        VALUES (?, ?, 1, ?)
        ON CONFLICT(bucket_key) DO UPDATE SET
            request_count = CASE
                WHEN rate_limits.window_started_at <= ?
                THEN 1
                ELSE rate_limits.request_count + 1
            END,
            window_started_at = CASE
                WHEN rate_limits.window_started_at <= ?
                THEN ?
                ELSE rate_limits.window_started_at
            END,
            expires_at = ?
        RETURNING request_count
    `).bind(
        key,
        now,
        now + windowSeconds,
        windowStart,
        windowStart,
        now,
        now + windowSeconds
    ).first();

    return Number(result?.request_count ?? 0) <= maxRequests;
}

async function authenticateFirebase(request, env) {
    const authorization = request.headers.get("Authorization") || "";
    const idToken = authorization.startsWith("Bearer ")
        ? authorization.slice(7).trim()
        : "";

    if (!idToken || !env.FIREBASE_WEB_API_KEY) {
        return null;
    }

    const result = await fetch(
        `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(env.FIREBASE_WEB_API_KEY)}`,
        {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ idToken })
        }
    );

    if (!result.ok) return null;

    const data = await result.json();
    const user = data.users?.[0];

    if (!user?.localId || user.disabled === true) return null;

    return {
        uid: user.localId,
        email: user.email || ""
    };
}

function base64UrlEncodeBytes(bytes) {
    let binary = "";
    for (const byte of bytes) binary += String.fromCharCode(byte);
    return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}

function base64UrlEncodeJson(value) {
    return base64UrlEncodeBytes(encoder.encode(JSON.stringify(value)));
}

async function getFirebaseAdminAccessToken(serviceAccount) {
    const tokenUri = serviceAccount.token_uri || "https://oauth2.googleapis.com/token";
    const now = Math.floor(Date.now() / 1000);

    const header = base64UrlEncodeJson({ alg: "RS256", typ: "JWT" });
    const claims = base64UrlEncodeJson({
        iss: serviceAccount.client_email,
        scope: "https://www.googleapis.com/auth/identitytoolkit",
        aud: tokenUri,
        iat: now,
        exp: now + 3600
    });

    const unsigned = `${header}.${claims}`;
    const pem = String(serviceAccount.private_key || "")
        .replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, "");

    const der = Uint8Array.from(atob(pem), c => c.charCodeAt(0));
    const key = await crypto.subtle.importKey(
        "pkcs8",
        der.buffer,
        { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
        false,
        ["sign"]
    );

    const signature = await crypto.subtle.sign(
        "RSASSA-PKCS1-v1_5",
        key,
        encoder.encode(unsigned)
    );

    const assertion = `${unsigned}.${base64UrlEncodeBytes(new Uint8Array(signature))}`;

    const tokenResponse = await fetch(tokenUri, {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
            grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
            assertion
        })
    });

    const tokenData = await tokenResponse.json().catch(() => ({}));

    if (!tokenResponse.ok || !tokenData.access_token) {
        throw new Error("FIREBASE_ADMIN_AUTH_FAILED");
    }

    return tokenData.access_token;
}

async function forgotPassword(request, env) {
    const body = await readBody(request);
    const email = String(body.email || "").trim().toLowerCase();
    const verificationToken = String(body.verificationToken || "").trim();
    const password = String(body.password || "");

    if (
        !validEmail(email) ||
        !/^[0-9a-f]{64}$/i.test(verificationToken) ||
        password.length < 6 ||
        password.length > 128
    ) {
        return response({ error: "Invalid password reset request." }, 400);
    }

    if (!env.OTP_PEPPER || !env.FIREBASE_SERVICE_ACCOUNT_JSON) {
        return response({ error: "Password reset service is not configured." }, 503);
    }

    let serviceAccount;

    try {
        serviceAccount = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
    } catch {
        return response({ error: "Password reset service is not configured." }, 503);
    }

    if (!serviceAccount.project_id || !serviceAccount.client_email || !serviceAccount.private_key) {
        return response({ error: "Password reset service is not configured." }, 503);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);
    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    const ipHash = await hmac(ip, env.OTP_PEPPER);
    const emailHash = await hmac(email, env.OTP_PEPPER);

    const ipAllowed = await rateLimit(
        db, `forgot-password:ip:${ipHash}`, now, 3600, 10
    );
    const emailAllowed = await rateLimit(
        db, `forgot-password:email:${emailHash}`, now, 3600, 5
    );

    if (!ipAllowed || !emailAllowed) {
        return response({ error: "Too many attempts. Please try again later." }, 429);
    }

    const tokenHash = await hmac(verificationToken, env.OTP_PEPPER);

    const claimed = await db.prepare(`
        UPDATE verified_sessions
        SET status = 'claimed', claimed_at = ?
        WHERE token_hash = ?
          AND email = ?
          AND status = 'verified'
          AND expires_at > ?
    `).bind(now, tokenHash, email, now).run();

    if (!claimed.meta?.changes) {
        return response({
            error: "Email verification expired. Please verify again."
        }, 403);
    }

    let passwordUpdated = false;

    try {
        const accessToken = await getFirebaseAdminAccessToken(serviceAccount);
        const baseUrl = `https://identitytoolkit.googleapis.com/v1/projects/${encodeURIComponent(serviceAccount.project_id)}`;

        const lookupResponse = await fetch(`${baseUrl}/accounts:lookup`, {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${accessToken}`,
                "Content-Type": "application/json"
            },
            body: JSON.stringify({ email: [email] })
        });

        const lookupData = await lookupResponse.json().catch(() => ({}));

        if (!lookupResponse.ok) {
            throw new Error("FIREBASE_LOOKUP_FAILED");
        }

        const firebaseUser = lookupData.users?.find(
            user => String(user.email || "").toLowerCase() === email
        );

        if (!firebaseUser?.localId) {
            await db.prepare(`
                UPDATE verified_sessions
                SET status = 'completed', completed_at = ?
                WHERE token_hash = ? AND status = 'claimed'
            `).bind(now, tokenHash).run();

            return response({
                error: "Could not reset password. Check the email and try again."
            }, 404);
        }

        const updateResponse = await fetch(`${baseUrl}/accounts:update`, {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${accessToken}`,
                "Content-Type": "application/json"
            },
            body: JSON.stringify({
                localId: firebaseUser.localId,
                password
            })
        });

        if (!updateResponse.ok) {
            throw new Error("FIREBASE_PASSWORD_UPDATE_FAILED");
        }

        passwordUpdated = true;

        await db.prepare(`
            UPDATE verified_sessions
            SET status = 'completed', completed_at = ?
            WHERE token_hash = ? AND status = 'claimed'
        `).bind(Math.floor(Date.now() / 1000), tokenHash).run();

        return response({
            success: true,
            message: "Password updated successfully. Please log in with your new password."
        });
    } catch {
        if (!passwordUpdated) {
            await db.prepare(`
                UPDATE verified_sessions
                SET status = 'verified', claimed_at = NULL
                WHERE token_hash = ? AND status = 'claimed'
                  AND expires_at > ?
            `).bind(tokenHash, Math.floor(Date.now() / 1000)).run().catch(() => {});
        }

        return response({
            error: "Password reset service is temporarily unavailable. Please try again."
        }, 503);
    }
}
async function syncAccountEmail(request, env) {
    const user = await authenticateFirebase(request, env);

    if (!user) {
        return response({ error: "Please log in again." }, 401);
    }

    const email = String(user.email || "").trim().toLowerCase();

    if (!validEmail(email)) {
        return response({ error: "A valid account email was not found." }, 400);
    }

    const db = env.KIDZSHORTS_OTP_DB;

    const account = await db.prepare(`
        SELECT mobile_hash
        FROM account_mobile_lookup
        WHERE firebase_uid = ?
        LIMIT 1
    `).bind(user.uid).first();

    if (!account) {
        return response({ error: "Mobile registration not found." }, 404);
    }

    await db.prepare(`
        UPDATE account_mobile_lookup
        SET email = ?
        WHERE firebase_uid = ?
    `).bind(email, user.uid).run();

    return response({
        success: true,
        message: "Account email synced successfully."
    });
}
async function forgotEmail(request, env) {
    const body = await readBody(request);
    const idToken = String(body.idToken || "").trim();

    if (idToken.length < 100 || idToken.length > 8192) {
        return response({ error: "Enter a valid mobile number." }, 400);
    }

    if (!env.FIREBASE_WEB_API_KEY || !env.OTP_PEPPER) {
        return response({ error: "Account service is not configured." }, 503);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);
    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    const ipHash = await hmac(ip, env.OTP_PEPPER);

    const allowed = await rateLimit(
        db, `forgot-email:ip:${ipHash}`, now, 3600, 10
    );

    if (!allowed) {
        return response({
            error: "Too many attempts. Please try again later."
        }, 429);
    }

    let firebaseResponse;

    try {
        firebaseResponse = await fetch(
            `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(env.FIREBASE_WEB_API_KEY)}`,
            {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ idToken })
            }
        );
    } catch {
        return response({
            error: "Account service temporarily unavailable."
        }, 503);
    }

    if (!firebaseResponse.ok) {
        return response({ error: "Enter a valid mobile number." }, 400);
    }

    const firebaseData = await firebaseResponse.json().catch(() => ({}));
    const verifiedUser = firebaseData.users?.[0];
    const verifiedMobile = verifiedUser?.phoneNumber || "";

    if (
        !verifiedUser?.localId ||
        verifiedUser.disabled === true ||
        !/^\+91[6-9][0-9]{9}$/.test(verifiedMobile)
    ) {
        return response({ error: "Enter a valid mobile number." }, 400);
    }

    const mobileHash = await hmac(verifiedMobile, env.OTP_PEPPER);

    const account = await db.prepare(`
        SELECT firebase_uid, email
        FROM account_mobile_lookup
        WHERE mobile_hash = ?
          AND status = 'active'
        LIMIT 1
    `).bind(mobileHash).first();

    if (!account?.firebase_uid) {
        return response({ error: "Enter a valid mobile number." }, 404);
    }

    let recoveredEmail = String(account.email || "").trim().toLowerCase();

    if (!validEmail(recoveredEmail)) {
        try {
            if (!env.FIREBASE_SERVICE_ACCOUNT_JSON) {
                throw new Error("FIREBASE_ADMIN_NOT_CONFIGURED");
            }

            const serviceAccount = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);

            if (
                !serviceAccount.project_id ||
                !serviceAccount.client_email ||
                !serviceAccount.private_key
            ) {
                throw new Error("FIREBASE_ADMIN_NOT_CONFIGURED");
            }

            const accessToken = await getFirebaseAdminAccessToken(serviceAccount);
            const baseUrl = `https://identitytoolkit.googleapis.com/v1/projects/${encodeURIComponent(serviceAccount.project_id)}`;

            const lookupResponse = await fetch(`${baseUrl}/accounts:lookup`, {
                method: "POST",
                headers: {
                    "Authorization": `Bearer ${accessToken}`,
                    "Content-Type": "application/json"
                },
                body: JSON.stringify({
                    localId: [account.firebase_uid]
                })
            });

            const lookupData = await lookupResponse.json().catch(() => ({}));

            if (!lookupResponse.ok) {
                throw new Error("FIREBASE_LOOKUP_FAILED");
            }

            const firebaseUser = lookupData.users?.find(
                user => user.localId === account.firebase_uid
            );

            recoveredEmail = String(firebaseUser?.email || "").trim().toLowerCase();

            if (!validEmail(recoveredEmail)) {
                return response({ error: "Enter a valid mobile number." }, 404);
            }

            await db.prepare(`
                UPDATE account_mobile_lookup
                SET email = ?
                WHERE mobile_hash = ?
                  AND firebase_uid = ?
                  AND status = 'active'
            `).bind(recoveredEmail, mobileHash, account.firebase_uid).run();

        } catch {
            return response({
                error: "Account service temporarily unavailable."
            }, 503);
        }
    }

    return response({
        success: true,
        email: recoveredEmail,
        message: "Email retrieved successfully."
    });
}
async function razorpayRequest(env, path, method = "GET", body = null) {
    if (!env.RAZORPAY_KEY_ID || !env.RAZORPAY_KEY_SECRET) {
        throw new Error("RAZORPAY_NOT_CONFIGURED");
    }

    const headers = {
        "Authorization": `Basic ${btoa(`${env.RAZORPAY_KEY_ID}:${env.RAZORPAY_KEY_SECRET}`)}`,
        "Content-Type": "application/json"
    };
    const result = await fetch(`https://api.razorpay.com/v1${path}`, {
        method,
        headers,
        ...(body ? { body: JSON.stringify(body) } : {})
    });

    const data = await result.json().catch(() => ({}));

    if (!result.ok) {
        console.error("Razorpay API error:", result.status);
        console.error("Razorpay error details:", JSON.stringify({
            code: data?.error?.code,
            description: data?.error?.description,
            field: data?.error?.field,
            source: data?.error?.source,
            step: data?.error?.step,
            reason: data?.error?.reason
        }));
        throw new Error("RAZORPAY_API_ERROR");
    }

    return data;
}
async function createPremiumSubscription(request, env) {
    const user = await authenticateFirebase(request, env);

    if (!user) {
        return response({ error: "Please log in again." }, 401);
    }

    if (!env.RAZORPAY_KEY_ID || !env.RAZORPAY_KEY_SECRET) {
        return response({ error: "Payment service is not configured." }, 503);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const planId = "plan_U77twiO3ojLsds";
    const now = Math.floor(Date.now() / 1000);

    const existing = await db.prepare(`
        SELECT razorpay_subscription_id, status
        FROM premium_subscriptions
        WHERE firebase_uid = ?
          AND status IN ('created', 'authenticated')
          AND entitlement_active = 0
        ORDER BY created_at DESC
        LIMIT 1
    `).bind(user.uid).first();

    if (existing) {
        return response({
            success: true,
            subscriptionId: existing.razorpay_subscription_id,
            keyId: env.RAZORPAY_KEY_ID
        });
    }

    const subscription = await razorpayRequest(
        env,
        "/subscriptions",
        "POST",
        {
            plan_id: planId,
            total_count: 120,
            quantity: 1,
            customer_notify: 0,
            notes: {
                firebase_uid: user.uid,
                app: "KidzShorts"
            }
        }
    );

    if (!subscription.id || subscription.plan_id !== planId) {
        return response({ error: "Could not create subscription." }, 502);
    }

    await db.prepare(`
        INSERT INTO premium_subscriptions (
            razorpay_subscription_id,
            firebase_uid,
            plan_id,
            status,
            entitlement_active,
            total_count,
            created_at,
            updated_at
        ) VALUES (?, ?, ?, ?, 0, ?, ?, ?)
    `).bind(
        subscription.id,
        user.uid,
        planId,
        subscription.status || "created",
        120,
        now,
        now
    ).run();

    return response({
        success: true,
        subscriptionId: subscription.id,
        keyId: env.RAZORPAY_KEY_ID
    });
}
async function getPremiumStatus(request, env) {
    const user = await authenticateFirebase(request, env);

    if (!user) {
        return response({ error: "Please log in again." }, 401);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);

    const record = await db.prepare(`
        SELECT razorpay_subscription_id, plan_id
        FROM premium_subscriptions
        WHERE firebase_uid = ?
        ORDER BY created_at DESC
        LIMIT 1
    `).bind(user.uid).first();

    if (!record) {
        return response({
            success: true,
            premiumActive: false,
            status: "none"
        });
    }

    const subscription = await razorpayRequest(
        env,
        `/subscriptions/${encodeURIComponent(record.razorpay_subscription_id)}`
    );

    const validSubscription =
        subscription.id === record.razorpay_subscription_id &&
        subscription.plan_id === "plan_U77twiO3ojLsds" &&
        subscription.notes?.firebase_uid === user.uid;

    if (!validSubscription) {
        return response({ error: "Subscription verification failed." }, 403);
    }

    const currentEnd = Number(subscription.current_end || 0);
    const premiumActive =
        subscription.status === "active" &&
        currentEnd > now;

    await db.prepare(`
        UPDATE premium_subscriptions
        SET status = ?,
            entitlement_active = ?,
            current_start = ?,
            current_end = ?,
            charge_at = ?,
            paid_count = ?,
            updated_at = ?,
            cancelled_at = ?
        WHERE razorpay_subscription_id = ?
          AND firebase_uid = ?
    `).bind(
        subscription.status,
        premiumActive ? 1 : 0,
        subscription.current_start || null,
        subscription.current_end || null,
        subscription.charge_at || null,
        subscription.paid_count || 0,
        now,
        subscription.status === "cancelled" ? (subscription.ended_at || now) : null,
        record.razorpay_subscription_id,
        user.uid
    ).run();

    return response({
        success: true,
        premiumActive,
        status: subscription.status,
        currentEnd: currentEnd || null
    });
}
async function verifyPremiumPayment(request, env) {
    const user = await authenticateFirebase(request, env);
    if (!user) return response({ error: "Please log in again." }, 401);

    const body = await readBody(request);
    const subscriptionId = String(body.subscriptionId || "");
    const paymentId = String(body.paymentId || "");
    const signature = String(body.signature || "");

    if (
        !/^sub_[A-Za-z0-9]+$/.test(subscriptionId) ||
        !/^pay_[A-Za-z0-9]+$/.test(paymentId) ||
        !/^[a-f0-9]{64}$/i.test(signature)
    ) {
        return response({ error: "Invalid payment verification details." }, 400);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const record = await db.prepare(`
        SELECT razorpay_subscription_id, plan_id
        FROM premium_subscriptions
        WHERE razorpay_subscription_id = ?
          AND firebase_uid = ?
    `).bind(subscriptionId, user.uid).first();

    if (!record || record.plan_id !== "plan_U77twiO3ojLsds") {
        return response({ error: "Subscription not found." }, 404);
    }

    const expectedSignature = await hmac(
        `${paymentId}|${subscriptionId}`,
        env.RAZORPAY_KEY_SECRET
    );

    if (!safeEqual(expectedSignature, signature.toLowerCase())) {
        return response({ error: "Payment signature verification failed." }, 403);
    }

    const [subscription, payment] = await Promise.all([
        razorpayRequest(env, `/subscriptions/${encodeURIComponent(subscriptionId)}`),
        razorpayRequest(env, `/payments/${encodeURIComponent(paymentId)}`)
    ]);

    const valid =
        subscription.id === subscriptionId &&
        subscription.plan_id === record.plan_id &&
        subscription.notes?.firebase_uid === user.uid &&
        subscription.status === "active" &&
        payment.id === paymentId &&
        payment.status === "captured" &&
        (!payment.subscription_id || payment.subscription_id === subscriptionId);

    if (!valid) {
        return response({
            error: "Razorpay has not confirmed an active paid subscription yet.",
            premiumActive: false
        }, 409);
    }

    const now = Math.floor(Date.now() / 1000);
    const currentEnd = Number(subscription.current_end || 0);

    if (currentEnd <= now) {
        return response({ error: "Subscription validity could not be confirmed." }, 409);
    }

    await db.batch([
        db.prepare(`
            UPDATE premium_subscriptions
            SET status = ?,
                entitlement_active = 1,
                current_start = ?,
                current_end = ?,
                charge_at = ?,
                paid_count = ?,
                last_payment_id = ?,
                updated_at = ?
            WHERE razorpay_subscription_id = ?
              AND firebase_uid = ?
        `).bind(
            subscription.status,
            subscription.current_start || null,
            currentEnd,
            subscription.charge_at || null,
            subscription.paid_count || 0,
            paymentId,
            now,
            subscriptionId,
            user.uid
        ),
        db.prepare(`
            INSERT OR IGNORE INTO razorpay_payments (
                payment_id, razorpay_subscription_id, firebase_uid,
                status, amount, currency, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?)
        `).bind(
            paymentId,
            subscriptionId,
            user.uid,
            payment.status,
            payment.amount || null,
            payment.currency || null,
            payment.created_at || now
        )
    ]);

    return response({
        success: true,
        premiumActive: true,
        status: subscription.status,
        currentEnd
    });
}
async function cancelPremiumSubscription(request, env) {
    const user = await authenticateFirebase(request, env);
    if (!user) return response({ error: "Please log in again." }, 401);

    const db = env.KIDZSHORTS_OTP_DB;

    const record = await db.prepare(`
        SELECT razorpay_subscription_id
        FROM premium_subscriptions
        WHERE firebase_uid = ?
          AND entitlement_active = 1
        ORDER BY created_at DESC
        LIMIT 1
    `).bind(user.uid).first();

    if (!record) {
        return response({
            success: true,
            premiumActive: false,
            message: "No active Premium subscription found."
        });
    }

    const subscription = await razorpayRequest(
        env,
        `/subscriptions/${encodeURIComponent(record.razorpay_subscription_id)}/cancel`,
        "POST",
        { cancel_at_cycle_end: false }
    );

    if (
        subscription.id !== record.razorpay_subscription_id ||
        subscription.status !== "cancelled"
    ) {
        return response({
            error: "Cancellation could not be confirmed. Please try again."
        }, 502);
    }

    const now = Math.floor(Date.now() / 1000);

    await db.prepare(`
        UPDATE premium_subscriptions
        SET status = 'cancelled',
            entitlement_active = 0,
            cancelled_at = ?,
            updated_at = ?
        WHERE razorpay_subscription_id = ?
          AND firebase_uid = ?
    `).bind(
        now,
        now,
        record.razorpay_subscription_id,
        user.uid
    ).run();

    return response({
        success: true,
        premiumActive: false,
        status: "cancelled",
        message: "Subscription cancelled and Premium access revoked."
    });
}
async function razorpayWebhook(request, env) {
    if (!env.RAZORPAY_WEBHOOK_SECRET) {
        return response({ error: "Webhook is not configured." }, 503);
    }

    const signature = request.headers.get("X-Razorpay-Signature") || "";
    const eventId = request.headers.get("x-razorpay-event-id") || "";

    if (!/^[a-f0-9]{64}$/i.test(signature) || !eventId || eventId.length > 255) {
        return response({ error: "Invalid webhook headers." }, 400);
    }

    const rawBody = await request.text();

    if (rawBody.length > 1048576) {
        return response({ error: "Webhook payload too large." }, 413);
    }

    const expectedSignature = await hmac(rawBody, env.RAZORPAY_WEBHOOK_SECRET);

    if (!safeEqual(expectedSignature, signature.toLowerCase())) {
        return response({ error: "Invalid webhook signature." }, 401);
    }

    let event;
    try {
        event = JSON.parse(rawBody);
    } catch {
        return response({ error: "Invalid webhook JSON." }, 400);
    }

    const eventType = String(event.event || "");
    const supportedEvents = [
        "subscription.activated",
        "subscription.charged",
        "subscription.pending",
        "subscription.halted",
        "subscription.cancelled",
        "subscription.paused",
        "subscription.resumed",
        "subscription.completed",
        "payment.authorized",
        "payment.failed"
    ];

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);

    await db.prepare(`
        INSERT OR IGNORE INTO razorpay_webhook_events (
            event_id, event_type, received_at
        ) VALUES (?, ?, ?)
    `).bind(eventId, eventType, now).run();

    const savedEvent = await db.prepare(`
        SELECT processed_at
        FROM razorpay_webhook_events
        WHERE event_id = ?
    `).bind(eventId).first();

    if (savedEvent?.processed_at) {
        return response({ success: true, duplicate: true });
    }

    if (supportedEvents.includes(eventType)) {
        const subscriptionEntity = event.payload?.subscription?.entity;
        const paymentEntity = event.payload?.payment?.entity;

        const subscriptionId =
            subscriptionEntity?.id ||
            paymentEntity?.subscription_id ||
            "";

        if (subscriptionId) {
            const subscription = await razorpayRequest(
                env,
                `/subscriptions/${encodeURIComponent(subscriptionId)}`
            );

            const uid = subscription.notes?.firebase_uid || "";

            const record = await db.prepare(`
                SELECT firebase_uid, plan_id
                FROM premium_subscriptions
                WHERE razorpay_subscription_id = ?
            `).bind(subscriptionId).first();

            if (
                record &&
                record.firebase_uid === uid &&
                record.plan_id === "plan_U77twiO3ojLsds" &&
                subscription.plan_id === record.plan_id
            ) {
                const currentEnd = Number(subscription.current_end || 0);
                const premiumActive =
                    subscription.status === "active" &&
                    currentEnd > now;

                await db.prepare(`
                    UPDATE premium_subscriptions
                    SET status = ?,
                        entitlement_active = ?,
                        current_start = ?,
                        current_end = ?,
                        charge_at = ?,
                        paid_count = ?,
                        updated_at = ?,
                        cancelled_at = CASE
                            WHEN ? = 'cancelled' THEN ?
                            ELSE cancelled_at
                        END
                    WHERE razorpay_subscription_id = ?
                      AND firebase_uid = ?
                `).bind(
                    subscription.status,
                    premiumActive ? 1 : 0,
                    subscription.current_start || null,
                    subscription.current_end || null,
                    subscription.charge_at || null,
                    subscription.paid_count || 0,
                    now,
                    subscription.status,
                    subscription.ended_at || now,
                    subscriptionId,
                    uid
                ).run();
            }
        }
    }

    await db.prepare(`
        UPDATE razorpay_webhook_events
        SET processed_at = ?
        WHERE event_id = ?
    `).bind(now, eventId).run();

    return response({ success: true, processed: true });
}
async function sendOtp(request, env) {
    const body = await readBody(request);
    const email = String(body.email || "").trim().toLowerCase();

    if (!validEmail(email)) {
        return response({ error: "Enter a valid email address." }, 400);
    }

    if (!env.BREVO_API_KEY || !env.OTP_PEPPER) {
        return response({ error: "OTP service is not configured." }, 503);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);
    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    const ipHash = await hmac(ip, env.OTP_PEPPER);

    const emailAllowed = await rateLimit(
        db, `send:email:${email}`, now, 3600, 3
    );
    const ipAllowed = await rateLimit(
        db, `send:ip:${ipHash}`, now, 3600, 10
    );

    if (!emailAllowed || !ipAllowed) {
        return response({
            error: "Too many requests. Please try again later."
        }, 429);
    }

    const challengeId = crypto.randomUUID();
    const otp = randomOtp();
    const otpHash = await hmac(
        `${email}:${challengeId}:${otp}`,
        env.OTP_PEPPER
    );

    await db.prepare(`
        DELETE FROM otp_challenges
        WHERE email = ? AND consumed_at IS NULL
    `).bind(email).run();

    await db.prepare(`
        INSERT INTO otp_challenges
        (id, email, otp_hash, expires_at, attempts, created_at, ip_hash)
        VALUES (?, ?, ?, ?, 0, ?, ?)
    `).bind(
        challengeId,
        email,
        otpHash,
        now + OTP_TTL,
        now,
        ipHash
    ).run();

    const emailPayload = {
        sender: {
            name: "KidzShorts",
            email: "kidzshortsapp@gmail.com"
        },
        to: [{ email }],
        subject: "Your KidzShorts verification code",
        textContent:
            `Your KidzShorts verification code is ${otp}. ` +
            `It expires in 5 minutes. Do not share this code with anyone.`
    };

    let mailResponse;

    try {
        mailResponse = await fetch(
            "https://api.brevo.com/v3/smtp/email",
            {
                method: "POST",
                headers: {
                    "accept": "application/json",
                    "api-key": env.BREVO_API_KEY,
                    "content-type": "application/json"
                },
                body: JSON.stringify(emailPayload)
            }
        );
    } catch {
        await db.prepare(
            "DELETE FROM otp_challenges WHERE id = ?"
        ).bind(challengeId).run();

        return response({ error: "Email delivery failed. Try again." }, 502);
    }

    if (!mailResponse.ok) {
        await db.prepare(
            "DELETE FROM otp_challenges WHERE id = ?"
        ).bind(challengeId).run();

        return response({ error: "Email delivery failed. Try again." }, 502);
    }

    return response({
        success: true,
        challengeId,
        message: "Verification code sent."
    });
}

async function verifyOtp(request, env) {
    const body = await readBody(request);
    const email = String(body.email || "").trim().toLowerCase();
    const challengeId = String(body.challengeId || "");
    const otp = String(body.otp || "").trim();

    if (
        !validEmail(email) ||
        !/^[0-9]{6}$/.test(otp) ||
        !/^[0-9a-f-]{36}$/i.test(challengeId)
    ) {
        return response({ error: "Invalid or expired verification code." }, 400);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);

    const challenge = await db.prepare(`
        SELECT otp_hash, expires_at, attempts, consumed_at
        FROM otp_challenges
        WHERE id = ? AND email = ?
    `).bind(challengeId, email).first();

    if (
        !challenge ||
        challenge.consumed_at !== null ||
        Number(challenge.expires_at) <= now ||
        Number(challenge.attempts) >= MAX_ATTEMPTS
    ) {
        return response({ error: "Invalid or expired verification code." }, 400);
    }

    const attempt = await db.prepare(`
        UPDATE otp_challenges
        SET attempts = attempts + 1
        WHERE id = ?
          AND email = ?
          AND expires_at > ?
          AND consumed_at IS NULL
          AND attempts < ?
    `).bind(challengeId, email, now, MAX_ATTEMPTS).run();

    if (Number(attempt.meta?.changes || 0) !== 1) {
        return response({ error: "Invalid or expired verification code." }, 400);
    }

    const expectedHash = await hmac(
        `${email}:${challengeId}:${otp}`,
        env.OTP_PEPPER
    );

    if (!safeEqual(expectedHash, challenge.otp_hash)) {
        return response({ error: "Invalid or expired verification code." }, 400);
    }

    const consumed = await db.prepare(`
        UPDATE otp_challenges
        SET consumed_at = ?
        WHERE id = ? AND email = ? AND consumed_at IS NULL
    `).bind(now, challengeId, email).run();

    if (Number(consumed.meta?.changes || 0) !== 1) {
        return response({ error: "Invalid or expired verification code." }, 400);
    }

    const token = randomHex(32);
    const tokenHash = await hmac(token, env.OTP_PEPPER);

    await db.prepare(`
        INSERT INTO verified_sessions
        (token_hash, email, expires_at, status, created_at)
        VALUES (?, ?, ?, 'verified', ?)
    `).bind(tokenHash, email, now + SESSION_TTL, now).run();

    return response({
        success: true,
        verificationToken: token,
        expiresIn: SESSION_TTL,
        message: "Email verified successfully."
    });
}

async function createAccount(request, env) {
    const body = await readBody(request);
    const email = String(body.email || "").trim().toLowerCase();
    const password = String(body.password || "");
    const verificationToken = String(body.verificationToken || "");
    const displayName = String(body.displayName || "").trim();
    const mobileNumber = String(body.mobileNumber || "").trim();

    if (!validEmail(email)) {
        return response({ error: "Invalid account details." }, 400);
    }

    if (displayName.length < 2 || displayName.length > 50) {
        return response({ error: "Name must be between 2 and 50 characters." }, 400);
    }

    if (!/^\+91[6-9][0-9]{9}$/.test(mobileNumber)) {
        return response({ error: "Enter a valid mobile number." }, 400);
    }

    if (password.length < 6 || password.length > 128) {
        return response({ error: "Password must be at least 6 characters." }, 400);
    }

    if (!/^[0-9a-f]{64}$/i.test(verificationToken)) {
        return response({ error: "Email verification required." }, 403);
    }

    if (!env.FIREBASE_WEB_API_KEY || !env.OTP_PEPPER) {
        return response({ error: "Account service is not configured." }, 503);
    }

    const db = env.KIDZSHORTS_OTP_DB;
    const now = Math.floor(Date.now() / 1000);
    const mobileHash = await hmac(mobileNumber, env.OTP_PEPPER);
    const reservationId = randomHex(16);
    const reservationExpires = now + 900;

    const mobileReservation = await db.prepare(`
        INSERT INTO account_mobile_lookup
            (mobile_hash, reservation_id, firebase_uid, status, expires_at, created_at)
        VALUES (?, ?, NULL, 'pending', ?, ?)
        ON CONFLICT(mobile_hash) DO UPDATE SET
            reservation_id = excluded.reservation_id,
            firebase_uid = NULL,
            status = 'pending',
            expires_at = excluded.expires_at,
            created_at = excluded.created_at
        WHERE account_mobile_lookup.status = 'pending'
          AND account_mobile_lookup.expires_at <= ?
        RETURNING reservation_id
    `).bind(
        mobileHash, reservationId, reservationExpires, now, now
    ).first();

    if (!mobileReservation) {
        return response({
            error: "This mobile number is already registered with us. Please use a different mobile number."
        }, 409);
    }

    const releaseMobileReservation = async () => {
        await db.prepare(`
            DELETE FROM account_mobile_lookup
            WHERE mobile_hash = ?
              AND reservation_id = ?
              AND status = 'pending'
        `).bind(mobileHash, reservationId).run();
    };

    const tokenHash = await hmac(verificationToken, env.OTP_PEPPER);

    const claim = await db.prepare(`
        UPDATE verified_sessions
        SET status = 'claimed', claimed_at = ?
        WHERE token_hash = ?
          AND email = ?
          AND status = 'verified'
          AND expires_at > ?
    `).bind(now, tokenHash, email, now).run();

    if (Number(claim.meta?.changes || 0) !== 1) {
        await releaseMobileReservation();
        return response({
            error: "Email verification expired. Please verify again."
        }, 403);
    }

    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    const ipHash = await hmac(ip, env.OTP_PEPPER);

    const emailAllowed = await rateLimit(
        db, `account:email:${email}`, now, 3600, 5
    );
    const ipAllowed = await rateLimit(
        db, `account:ip:${ipHash}`, now, 3600, 20
    );

    if (!emailAllowed || !ipAllowed) {
        await releaseMobileReservation();
        await db.prepare(`
            UPDATE verified_sessions
            SET status = 'verified', claimed_at = NULL
            WHERE token_hash = ? AND status = 'claimed' AND expires_at > ?
        `).bind(tokenHash, now).run();

        return response({
            error: "Too many account creation attempts. Please try again later."
        }, 429);
    }
    let firebaseResponse;

    try {
        firebaseResponse = await fetch(
            `https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${encodeURIComponent(env.FIREBASE_WEB_API_KEY)}`,
            {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                    email,
                    password,
                    returnSecureToken: true
                })
            }
        );
    } catch {
        await db.prepare(`
            UPDATE verified_sessions
            SET status = 'verified', claimed_at = NULL
            WHERE token_hash = ? AND status = 'claimed' AND expires_at > ?
        `).bind(tokenHash, now).run();

        await releaseMobileReservation();
        return response({ error: "Account service temporarily unavailable." }, 503);
    }

    const firebaseResult = await firebaseResponse.json().catch(() => ({}));
    const firebaseError = firebaseResult?.error?.message || "";

    if (!firebaseResponse.ok) {
        if (firebaseError === "EMAIL_EXISTS") {
            await releaseMobileReservation();
            await db.prepare(`
                UPDATE verified_sessions
                SET status = 'completed', completed_at = ?
                WHERE token_hash = ? AND status = 'claimed'
            `).bind(now, tokenHash).run();

            return response({
                error: "This email already has an account. Please log in."
            }, 409);
        }

        await db.prepare(`
            UPDATE verified_sessions
            SET status = 'verified', claimed_at = NULL
            WHERE token_hash = ? AND status = 'claimed' AND expires_at > ?
        `).bind(tokenHash, now).run();

        await releaseMobileReservation();
        return response({
            error: "Could not create account. Check your details and try again."
        }, 400);
    }

    const keepMobileReservation = async () => {
        await db.prepare(`
            UPDATE account_mobile_lookup
            SET expires_at = NULL
            WHERE mobile_hash = ?
              AND reservation_id = ?
              AND status = 'pending'
        `).bind(mobileHash, reservationId).run();

        await db.prepare(`
            UPDATE verified_sessions
            SET status = 'completed', completed_at = ?
            WHERE token_hash = ? AND status = 'claimed'
        `).bind(now, tokenHash).run();
    };

    if (!firebaseResult.localId) {
        await keepMobileReservation();
        return response({
            error: "Account created, but mobile registration could not be completed. Please contact support."
        }, 500);
    }

    let mobileActivated;

    try {
        mobileActivated = await db.prepare(`
            UPDATE account_mobile_lookup
            SET status = 'active',
                firebase_uid = ?,
                email = ?,
                expires_at = NULL
            WHERE mobile_hash = ?
              AND reservation_id = ?
              AND status = 'pending'
        `).bind(firebaseResult.localId, email, mobileHash, reservationId).run();
    } catch {
        await keepMobileReservation();
        return response({
            error: "Account created, but mobile registration could not be completed. Please contact support."
        }, 500);
    }

    if (Number(mobileActivated.meta?.changes || 0) !== 1) {
        await keepMobileReservation();
        return response({
            error: "Account created, but mobile registration could not be completed. Please contact support."
        }, 500);
    }
    let profileUpdated = false;

    if (firebaseResult.idToken) {
        try {
            const profileResponse = await fetch(
                `https://identitytoolkit.googleapis.com/v1/accounts:update?key=${encodeURIComponent(env.FIREBASE_WEB_API_KEY)}`,
                {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({
                        idToken: firebaseResult.idToken,
                        displayName,
                        returnSecureToken: true
                    })
                }
            );

            profileUpdated = profileResponse.ok;
        } catch {
            profileUpdated = false;
        }
    }

    await db.prepare(`
        UPDATE verified_sessions
        SET status = 'completed', completed_at = ?
        WHERE token_hash = ? AND status = 'claimed'
    `).bind(now, tokenHash).run();

    return response({
        success: true,
        email,
        profileUpdated,
        message: profileUpdated
            ? "Account created successfully."
            : "Account created, but profile name could not be updated. Please update it after login."
    }, 201);
}

export default {
    async fetch(request, env) {
        const url = new URL(request.url);

        if (request.method === "OPTIONS") {
            return response({ success: true });
        }

        if (request.method === "GET" && url.pathname === "/health") {
            return response({ success: true, service: "KidzShorts OTP API" });
        }

        if (request.method !== "POST") {
            return response({ error: "Not found." }, 404);
        }

        try {
            if (url.pathname === "/otp/send") {
                return await sendOtp(request, env);
            }

            if (url.pathname === "/otp/verify") {
                return await verifyOtp(request, env);
            }

            if (url.pathname === "/razorpay/webhook") {
                return await razorpayWebhook(request, env);
            }

            if (url.pathname === "/premium/subscription/cancel") {
                return await cancelPremiumSubscription(request, env);
            }

            if (url.pathname === "/premium/subscription/verify") {
                return await verifyPremiumPayment(request, env);
            }

            if (url.pathname === "/premium/status") {
                return await getPremiumStatus(request, env);
            }

            if (url.pathname === "/premium/subscription/create") {
                return await createPremiumSubscription(request, env);
            }

            if (url.pathname === "/account/sync-email") {
                return await syncAccountEmail(request, env);
            }
            if (url.pathname === "/account/forgot-password") {
                return await forgotPassword(request, env);
            }
            if (url.pathname === "/account/forgot-email") {
                return await forgotEmail(request, env);
            }
            if (url.pathname === "/account/create") {
                return await createAccount(request, env);
            }

            return response({ error: "Not found." }, 404);
        } catch (error) {
            if (error?.message === "REQUEST_TOO_LARGE") {
                return response({ error: "Request too large." }, 413);
            }

            if (error instanceof SyntaxError) {
                return response({ error: "Invalid JSON request." }, 400);
            }

            console.error("OTP worker request failed:", error?.message || "unknown");
            return response({ error: "Internal server error." }, 500);
        }
    }
};
