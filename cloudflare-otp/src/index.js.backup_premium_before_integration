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
            "Access-Control-Allow-Headers": "Content-Type"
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

    if (!validEmail(email)) {
        return response({ error: "Invalid account details." }, 400);
    }

    if (displayName.length < 2 || displayName.length > 50) {
        return response({ error: "Name must be between 2 and 50 characters." }, 400);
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

        return response({ error: "Account service temporarily unavailable." }, 503);
    }

    const firebaseResult = await firebaseResponse.json().catch(() => ({}));
    const firebaseError = firebaseResult?.error?.message || "";

    if (!firebaseResponse.ok) {
        if (firebaseError === "EMAIL_EXISTS") {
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

        return response({
            error: "Could not create account. Check your details and try again."
        }, 400);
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
