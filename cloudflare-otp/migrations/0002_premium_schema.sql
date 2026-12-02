CREATE TABLE IF NOT EXISTS premium_subscriptions (
    razorpay_subscription_id TEXT PRIMARY KEY,
    firebase_uid TEXT NOT NULL,
    plan_id TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'created',
    entitlement_active INTEGER NOT NULL DEFAULT 0,
    current_start INTEGER,
    current_end INTEGER,
    charge_at INTEGER,
    paid_count INTEGER NOT NULL DEFAULT 0,
    total_count INTEGER NOT NULL,
    last_payment_id TEXT,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    cancelled_at INTEGER
);

CREATE INDEX IF NOT EXISTS idx_premium_subscriptions_uid
ON premium_subscriptions(firebase_uid, created_at);

CREATE TABLE IF NOT EXISTS razorpay_payments (
    payment_id TEXT PRIMARY KEY,
    razorpay_subscription_id TEXT NOT NULL,
    firebase_uid TEXT NOT NULL,
    status TEXT NOT NULL,
    amount INTEGER,
    currency TEXT,
    created_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_razorpay_payments_uid
ON razorpay_payments(firebase_uid, created_at);

CREATE TABLE IF NOT EXISTS razorpay_webhook_events (
    event_id TEXT PRIMARY KEY,
    event_type TEXT NOT NULL,
    received_at INTEGER NOT NULL,
    processed_at INTEGER
);
