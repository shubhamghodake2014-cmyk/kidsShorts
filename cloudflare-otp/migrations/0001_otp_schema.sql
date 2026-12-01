CREATE TABLE IF NOT EXISTS otp_challenges (
    id TEXT PRIMARY KEY,
    email TEXT NOT NULL,
    otp_hash TEXT NOT NULL,
    expires_at INTEGER NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0,
    consumed_at INTEGER,
    created_at INTEGER NOT NULL,
    ip_hash TEXT
);

CREATE INDEX IF NOT EXISTS idx_otp_email_created
ON otp_challenges(email, created_at);

CREATE TABLE IF NOT EXISTS verified_sessions (
    token_hash TEXT PRIMARY KEY,
    email TEXT NOT NULL,
    expires_at INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'verified'
        CHECK(status IN ('verified', 'claimed', 'completed')),
    created_at INTEGER NOT NULL,
    claimed_at INTEGER,
    completed_at INTEGER
);

CREATE INDEX IF NOT EXISTS idx_verified_email
ON verified_sessions(email);

CREATE TABLE IF NOT EXISTS rate_limits (
    bucket_key TEXT PRIMARY KEY,
    window_started_at INTEGER NOT NULL,
    request_count INTEGER NOT NULL DEFAULT 0,
    expires_at INTEGER NOT NULL
);

