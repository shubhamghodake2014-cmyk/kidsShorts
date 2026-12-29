import {
    env,
    createExecutionContext,
    waitOnExecutionContext,
    SELF,
} from "cloudflare:test";
import { describe, it, expect } from "vitest";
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
                created_at INTEGER NOT NULL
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
});
