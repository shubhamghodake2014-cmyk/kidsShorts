CREATE TABLE IF NOT EXISTS account_mobile_lookup (
    mobile_hash TEXT PRIMARY KEY,
    reservation_id TEXT,
    firebase_uid TEXT UNIQUE,
    status TEXT NOT NULL CHECK(status IN ('pending', 'active')),
    expires_at INTEGER,
    created_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_account_mobile_lookup_status
ON account_mobile_lookup(status, expires_at);
