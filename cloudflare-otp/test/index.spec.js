import {
    env,
    createExecutionContext,
    waitOnExecutionContext,
    SELF,
} from "cloudflare:test";
import { describe, it, expect, vi } from "vitest";
import worker from "../src";

describe("KidzShorts OTP Worker", () => {
    it("returns health status (unit)", async () => {
        const request = new Request("http://example.com/health");
        const ctx = createExecutionContext();

        const response = await worker.fetch(request, env, ctx);
        await waitOnExecutionContext(ctx);

        expect(response.status).toBe(200);
        expect(await response.json()).toMatchObject({
            success: true,
            service: "KidzShorts OTP API",
        });
    });

    it("returns health status (integration)", async () => {
        const response = await SELF.fetch("http://example.com/health");

        expect(response.status).toBe(200);
        expect(await response.json()).toMatchObject({
            success: true,
            service: "KidzShorts OTP API",
        });
    });

    it("rejects unknown routes", async () => {
        const response = await SELF.fetch("http://example.com/unknown");

        expect(response.status).toBe(404);
    });

    it("rejects a missing Phone Auth token for Forgot Email", async () => {
        const response = await SELF.fetch("http://example.com/account/forgot-email", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({}),
        });

        expect(response.status).toBe(400);
        expect(await response.json()).toMatchObject({
            error: "Enter a valid mobile number.",
        });
    });
    it("rejects invalid email before sending OTP", async () => {
        const response = await SELF.fetch("http://example.com/otp/send", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ email: "invalid-email" }),
        });

        expect(response.status).toBe(400);
    });
    it("rejects malformed OTP before database access", async () => {
        const response = await SELF.fetch("http://example.com/otp/verify", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email: "test@example.com",
                challengeId: "12345678-1234-1234-1234-123456789012",
                otp: "123"
            }),
        });

        expect(response.status).toBe(400);
    });

    it("rejects malformed verification token", async () => {
        const response = await SELF.fetch("http://example.com/account/create", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email: "test@example.com",
                displayName: "Test User",
                mobileNumber: "+919876543210",
                password: "TestPass123",
                verificationToken: "invalid"
            }),
        });

        expect(response.status).toBe(403);
    });

    it("rejects oversized requests", async () => {
        const response = await SELF.fetch("http://example.com/otp/send", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ email: "a".repeat(9000) }),
        });

        expect(response.status).toBe(413);
    });

    it("handles OPTIONS requests", async () => {
        const response = await SELF.fetch("http://example.com/otp/send", {
            method: "OPTIONS",
        });

        expect(response.status).toBe(200);
        expect(await response.json()).toMatchObject({ success: true });
    });
    it("blocks account creation after email rate limit is reached", async () => {
        const db = env.KIDZSHORTS_OTP_DB;
        const email = "ratelimit-test@example.com";
        const pepper = "local-test-pepper-only";
        const token = "a".repeat(64);
        const now = Math.floor(Date.now() / 1000);

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS verified_sessions (
                token_hash TEXT PRIMARY KEY,
                email TEXT NOT NULL,
                expires_at INTEGER NOT NULL,
                status TEXT NOT NULL DEFAULT 'verified',
                created_at INTEGER NOT NULL,
                claimed_at INTEGER,
                completed_at INTEGER
            )
        `).run();

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS rate_limits (
                bucket_key TEXT PRIMARY KEY,
                window_started_at INTEGER NOT NULL,
                request_count INTEGER NOT NULL DEFAULT 0,
                expires_at INTEGER NOT NULL
            )
        `).run();

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS account_mobile_lookup (
                mobile_hash TEXT PRIMARY KEY,
                reservation_id TEXT,
                firebase_uid TEXT UNIQUE,
                status TEXT NOT NULL CHECK(status IN ('pending', 'active')),
                expires_at INTEGER,
                created_at INTEGER NOT NULL, email TEXT
            )
        `).run();

        const key = await crypto.subtle.importKey(
            "raw",
            new TextEncoder().encode(pepper),
            { name: "HMAC", hash: "SHA-256" },
            false,
            ["sign"]
        );

        const signature = await crypto.subtle.sign(
            "HMAC",
            key,
            new TextEncoder().encode(token)
        );

        const tokenHash = Array.from(new Uint8Array(signature))
            .map(byte => byte.toString(16).padStart(2, "0"))
            .join("");

        await db.prepare(`
            INSERT OR REPLACE INTO verified_sessions
            (token_hash, email, expires_at, status, created_at)
            VALUES (?, ?, ?, 'verified', ?)
        `).bind(tokenHash, email, now + 600, now).run();

        await db.prepare(`
            INSERT OR REPLACE INTO rate_limits
            (bucket_key, window_started_at, request_count, expires_at)
            VALUES (?, ?, 5, ?)
        `).bind(`account:email:${email}`, now, now + 3600).run();

        const request = new Request("http://example.com/account/create", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email,
                displayName: "Test User",
                mobileNumber: "+919876543210",
                password: "TestPass123",
                verificationToken: token
            }),
        });

        const ctx = createExecutionContext();
        const testEnv = {
            KIDZSHORTS_OTP_DB: db,
            OTP_PEPPER: pepper,
            FIREBASE_WEB_API_KEY: "local-test-key"
        };

        const response = await worker.fetch(request, testEnv, ctx);
        await waitOnExecutionContext(ctx);

        expect(response.status).toBe(429);

        const session = await db.prepare(
            "SELECT status FROM verified_sessions WHERE token_hash = ?"
        ).bind(tokenHash).first();

        expect(session.status).toBe("verified");
    });
    it("rejects an already registered mobile number", async () => {
        const db = env.KIDZSHORTS_OTP_DB;
        const email = "duplicate-mobile-test@example.com";
        const mobileNumber = "+919876543211";
        const pepper = "local-test-pepper-only";
        const token = "b".repeat(64);
        const now = Math.floor(Date.now() / 1000);

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS account_mobile_lookup (
                mobile_hash TEXT PRIMARY KEY,
                reservation_id TEXT,
                firebase_uid TEXT UNIQUE,
                status TEXT NOT NULL CHECK(status IN (\x27pending\x27, \x27active\x27)),
                expires_at INTEGER,
                created_at INTEGER NOT NULL, email TEXT
            )
        `).run();

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS verified_sessions (
                token_hash TEXT PRIMARY KEY,
                email TEXT NOT NULL,
                expires_at INTEGER NOT NULL,
                status TEXT NOT NULL DEFAULT \x27verified\x27,
                created_at INTEGER NOT NULL,
                claimed_at INTEGER,
                completed_at INTEGER
            )
        `).run();

        const key = await crypto.subtle.importKey(
            "raw",
            new TextEncoder().encode(pepper),
            { name: "HMAC", hash: "SHA-256" },
            false,
            ["sign"]
        );

        const hash = async value => {
            const signature = await crypto.subtle.sign(
                "HMAC", key, new TextEncoder().encode(value)
            );
            return Array.from(new Uint8Array(signature))
                .map(byte => byte.toString(16).padStart(2, "0"))
                .join("");
        };

        const mobileHash = await hash(mobileNumber);
        const tokenHash = await hash(token);

        await db.prepare(`
            INSERT OR REPLACE INTO account_mobile_lookup
                (mobile_hash, reservation_id, firebase_uid, status, expires_at, created_at)
            VALUES (?, NULL, ?, \x27active\x27, NULL, ?)
        `).bind(mobileHash, "existing-mobile-test-user", now).run();

        await db.prepare(`
            INSERT OR REPLACE INTO verified_sessions
                (token_hash, email, expires_at, status, created_at)
            VALUES (?, ?, ?, \x27verified\x27, ?)
        `).bind(tokenHash, email, now + 600, now).run();

        const request = new Request("http://example.com/account/create", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email,
                displayName: "Test User",
                mobileNumber,
                password: "TestPass123",
                verificationToken: token
            }),
        });

        const response = await worker.fetch(request, {
            KIDZSHORTS_OTP_DB: db,
            OTP_PEPPER: pepper,
            FIREBASE_WEB_API_KEY: "local-test-key"
        }, createExecutionContext());

        expect(response.status).toBe(409);
        expect(await response.json()).toMatchObject({
            error: "This mobile number is already registered with us. Please use a different mobile number."
        });

        const session = await db.prepare(
            "SELECT status FROM verified_sessions WHERE token_hash = ?"
        ).bind(tokenHash).first();

        expect(session.status).toBe("verified");
    });    it("rejects an invalid Firebase Phone Auth token", async () => {
        vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({ error: { message: "INVALID_ID_TOKEN" } }), { status: 400 })));
        try {
            const request = new Request("http://example.com/account/forgot-email", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ idToken: "fake-invalid-phone-auth-token-".repeat(5) }) });
            const response = await worker.fetch(request, { KIDZSHORTS_OTP_DB: env.KIDZSHORTS_OTP_DB, OTP_PEPPER: "local-test-pepper-only", FIREBASE_WEB_API_KEY: "local-test-key" }, createExecutionContext());
            expect(response.status).toBe(400);
            expect(await response.json()).toMatchObject({ error: "Enter a valid mobile number." });
        } finally {
            vi.unstubAllGlobals();
        }
    });
    it("returns email for a Firebase-verified phone number", async () => {
        const db = env.KIDZSHORTS_OTP_DB;
        const mobile = "+919876543210";
        const email = "forgot-email-test@example.com";
        const pepper = "local-test-pepper-only";
        const idToken = "fake-phone-auth-token-".repeat(10);
        const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(pepper), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
        const signature = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(mobile));
        const mobileHash = Array.from(new Uint8Array(signature)).map(b => b.toString(16).padStart(2, "0")).join("");
        await db.prepare("CREATE TABLE IF NOT EXISTS account_mobile_lookup (mobile_hash TEXT PRIMARY KEY, reservation_id TEXT, firebase_uid TEXT UNIQUE, status TEXT NOT NULL CHECK(status IN ('pending', 'active')), expires_at INTEGER, created_at INTEGER NOT NULL, email TEXT)").run();
        await db.prepare("CREATE TABLE IF NOT EXISTS rate_limits (bucket_key TEXT PRIMARY KEY, window_started_at INTEGER NOT NULL, request_count INTEGER NOT NULL DEFAULT 0, expires_at INTEGER NOT NULL)").run();
        await db.prepare("INSERT OR REPLACE INTO account_mobile_lookup (mobile_hash, reservation_id, firebase_uid, status, expires_at, created_at, email) VALUES (?, NULL, ?, 'active', NULL, ?, ?)").bind(mobileHash, "forgot-email-test-user", Math.floor(Date.now() / 1000), email).run();
        vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({ users: [{ localId: "phone-auth-test-user", phoneNumber: mobile }] }), { status: 200 })));
        try {
            const request = new Request("http://example.com/account/forgot-email", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ idToken }) });
            const response = await worker.fetch(request, { KIDZSHORTS_OTP_DB: db, OTP_PEPPER: pepper, FIREBASE_WEB_API_KEY: "local-test-key" }, createExecutionContext());
            expect(response.status).toBe(200);
            expect(await response.json()).toMatchObject({ success: true, email, message: "Email retrieved successfully." });
        } finally {
            vi.unstubAllGlobals();
        }
    });



    it("rejects missing Firebase authentication for email sync", async () => {
        const request = new Request("http://example.com/account/sync-email", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({})
        });

        const response = await worker.fetch(request, {
            FIREBASE_WEB_API_KEY: "local-test-key",
            KIDZSHORTS_OTP_DB: env.KIDZSHORTS_OTP_DB
        }, createExecutionContext());

        expect(response.status).toBe(401);
        expect(await response.json()).toMatchObject({
            error: "Please log in again."
        });
    });

    it("syncs email only for the authenticated Firebase UID", async () => {
        const db = env.KIDZSHORTS_OTP_DB;
        const idToken = "fake-sync-email-token-".repeat(10);
        const uid = "sync-email-target-user";
        const otherUid = "sync-email-other-user";
        const email = "verified-sync@example.com";

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS account_mobile_lookup (
                mobile_hash TEXT PRIMARY KEY,
                reservation_id TEXT,
                firebase_uid TEXT UNIQUE,
                status TEXT NOT NULL CHECK(status IN ('pending', 'active')),
                expires_at INTEGER,
                created_at INTEGER NOT NULL,
                email TEXT
            )
        `).run();

        await db.prepare(`
            INSERT OR REPLACE INTO account_mobile_lookup
                (mobile_hash, reservation_id, firebase_uid, status, expires_at, created_at, email)
            VALUES (?, NULL, ?, 'active', NULL, ?, NULL)
        `).bind("sync-email-target-hash", uid, Math.floor(Date.now() / 1000)).run();

        await db.prepare(`
            INSERT OR REPLACE INTO account_mobile_lookup
                (mobile_hash, reservation_id, firebase_uid, status, expires_at, created_at, email)
            VALUES (?, NULL, ?, 'active', NULL, ?, ?)
        `).bind("sync-email-other-hash", otherUid, Math.floor(Date.now() / 1000), "other@example.com").run();

        vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({
            users: [{ localId: uid, email }]
        }), { status: 200 })));

        try {
            const request = new Request("http://example.com/account/sync-email", {
                method: "POST",
                headers: {
                    "Content-Type": "application/json",
                    "Authorization": `Bearer ${idToken}`
                },
                body: JSON.stringify({})
            });

            const response = await worker.fetch(request, {
                FIREBASE_WEB_API_KEY: "local-test-key",
                KIDZSHORTS_OTP_DB: db
            }, createExecutionContext());

            expect(response.status).toBe(200);
            expect(await response.json()).toMatchObject({
                success: true,
                message: "Account email synced successfully."
            });

            const target = await db.prepare(
                "SELECT email FROM account_mobile_lookup WHERE firebase_uid = ?"
            ).bind(uid).first();

            const other = await db.prepare(
                "SELECT email FROM account_mobile_lookup WHERE firebase_uid = ?"
            ).bind(otherUid).first();

            expect(target.email).toBe(email);
            expect(other.email).toBe("other@example.com");
        } finally {
            vi.unstubAllGlobals();
        }
    });

    it("rejects invalid email for Forgot Password", async () => {
        const response = await SELF.fetch("http://example.com/account/forgot-password", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email: "invalid-email",
                verificationToken: "a".repeat(64),
                password: "ValidPass123"
            })
        });

        expect(response.status).toBe(400);
        expect(await response.json()).toMatchObject({
            error: "Invalid password reset request."
        });
    });

    it("rejects malformed verification token for Forgot Password", async () => {
        const response = await SELF.fetch("http://example.com/account/forgot-password", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email: "test@example.com",
                verificationToken: "invalid-token",
                password: "ValidPass123"
            })
        });

        expect(response.status).toBe(400);
    });

    it("rejects short password for Forgot Password", async () => {
        const response = await SELF.fetch("http://example.com/account/forgot-password", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                email: "test@example.com",
                verificationToken: "a".repeat(64),
                password: "123"
            })
        });

        expect(response.status).toBe(400);
    });
    it("successfully resets password using verified email OTP", async () => {
        const db = env.KIDZSHORTS_OTP_DB;
        const email = "password-reset-integration@example.com";
        const password = "NewSecurePass123";
        const verificationToken = "c".repeat(64);
        const pepper = "local-test-pepper-only";
        const uid = "password-reset-test-firebase-uid";
        const now = Math.floor(Date.now() / 1000);

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS verified_sessions (
                token_hash TEXT PRIMARY KEY,
                email TEXT NOT NULL,
                expires_at INTEGER NOT NULL,
                status TEXT NOT NULL DEFAULT 'verified',
                created_at INTEGER NOT NULL,
                claimed_at INTEGER,
                completed_at INTEGER
            )
        `).run();

        await db.prepare(`
            CREATE TABLE IF NOT EXISTS rate_limits (
                bucket_key TEXT PRIMARY KEY,
                window_started_at INTEGER NOT NULL,
                request_count INTEGER NOT NULL DEFAULT 0,
                expires_at INTEGER NOT NULL
            )
        `).run();

        const hmacKey = await crypto.subtle.importKey(
            "raw",
            new TextEncoder().encode(pepper),
            { name: "HMAC", hash: "SHA-256" },
            false,
            ["sign"]
        );

        const signature = await crypto.subtle.sign(
            "HMAC",
            hmacKey,
            new TextEncoder().encode(verificationToken)
        );

        const tokenHash = Array.from(new Uint8Array(signature))
            .map(byte => byte.toString(16).padStart(2, "0"))
            .join("");

        await db.prepare(`
            INSERT OR REPLACE INTO verified_sessions
                (token_hash, email, expires_at, status, created_at)
            VALUES (?, ?, ?, 'verified', ?)
        `).bind(tokenHash, email, now + 600, now).run();

        const keyPair = await crypto.subtle.generateKey(
            {
                name: "RSASSA-PKCS1-v1_5",
                modulusLength: 2048,
                publicExponent: new Uint8Array([1, 0, 1]),
                hash: "SHA-256"
            },
            true,
            ["sign", "verify"]
        );

        const privateKeyBytes = new Uint8Array(
            await crypto.subtle.exportKey("pkcs8", keyPair.privateKey)
        );

        const privateKeyBase64 = btoa(
            Array.from(privateKeyBytes, byte => String.fromCharCode(byte)).join("")
        );

        const privateKeyPem =
            "-----BEGIN PRIVATE KEY-----\n" +
            privateKeyBase64.match(/.{1,64}/g).join("\n") +
            "\n-----END PRIVATE KEY-----";

        const serviceAccount = {
            project_id: "kidzshorts-test",
            client_email: "firebase-adminsdk-test@kidzshorts-test.iam.gserviceaccount.com",
            private_key: privateKeyPem,
            token_uri: "https://oauth2.googleapis.com/token"
        };

        let updatePayload = null;
        const requestedUrls = [];

        vi.stubGlobal("fetch", vi.fn(async (input, init = {}) => {
            const url = typeof input === "string" ? input : input.url;
            requestedUrls.push(url);

            if (url === "https://oauth2.googleapis.com/token") {
                return new Response(JSON.stringify({
                    access_token: "mock-admin-access-token",
                    token_type: "Bearer",
                    expires_in: 3600
                }), { status: 200 });
            }

            if (url.endsWith("/accounts:lookup")) {
                return new Response(JSON.stringify({
                    users: [{ localId: uid, email }]
                }), { status: 200 });
            }

            if (url.endsWith("/accounts:update")) {
                updatePayload = JSON.parse(init.body);
                return new Response(JSON.stringify({
                    localId: uid
                }), { status: 200 });
            }

            throw new Error(`Unexpected Firebase request: ${url}`);
        }));

        try {
            const request = new Request(
                "http://example.com/account/forgot-password",
                {
                    method: "POST",
                    headers: {
                        "Content-Type": "application/json",
                        "CF-Connecting-IP": "192.0.2.88"
                    },
                    body: JSON.stringify({
                        email,
                        verificationToken,
                        password
                    })
                }
            );

            const response = await worker.fetch(request, {
                KIDZSHORTS_OTP_DB: db,
                OTP_PEPPER: pepper,
                FIREBASE_SERVICE_ACCOUNT_JSON: JSON.stringify(serviceAccount)
            }, createExecutionContext());

            expect(response.status).toBe(200);
            expect(await response.json()).toMatchObject({
                success: true,
                message: "Password updated successfully. Please log in with your new password."
            });

            expect(requestedUrls).toEqual([
                "https://oauth2.googleapis.com/token",
                "https://identitytoolkit.googleapis.com/v1/projects/kidzshorts-test/accounts:lookup",
                "https://identitytoolkit.googleapis.com/v1/projects/kidzshorts-test/accounts:update"
            ]);

            expect(updatePayload).toEqual({
                localId: uid,
                password
            });

            const session = await db.prepare(
                "SELECT status FROM verified_sessions WHERE token_hash = ?"
            ).bind(tokenHash).first();

            expect(session.status).toBe("completed");
        } finally {
            vi.unstubAllGlobals();
        }
    });});
