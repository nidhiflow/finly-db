-- Add support, access and login audit metadata; no financial data migration.
BEGIN;
CREATE TABLE IF NOT EXISTS coupon_redemptions (
 id TEXT PRIMARY KEY,user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 code TEXT NOT NULL,redeemed_at TIMESTAMP DEFAULT NOW(),UNIQUE(user_id,code)
);
-- Subscription and support metadata, authentication audit, recoverable deletion.
ALTER TABLE users ADD COLUMN IF NOT EXISTS subscription_source TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ;
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login_method TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_active_at TIMESTAMPTZ;
ALTER TABLE users ADD COLUMN IF NOT EXISTS auth_version INTEGER NOT NULL DEFAULT 0;
ALTER TABLE coupon_redemptions ADD COLUMN IF NOT EXISTS expires_at TIMESTAMPTZ;
CREATE TABLE IF NOT EXISTS login_events (
 id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 method TEXT NOT NULL, occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_login_events_user_at ON login_events(user_id,occurred_at DESC);
CREATE TABLE IF NOT EXISTS support_tickets (
 id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 category TEXT NOT NULL, message TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'open',
 reply TEXT, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_support_user_at ON support_tickets(user_id,created_at DESC);
CREATE TABLE IF NOT EXISTS admin_audit_log (
 id TEXT PRIMARY KEY, admin_id TEXT REFERENCES users(id) ON DELETE SET NULL,
 target_user_id TEXT REFERENCES users(id) ON DELETE SET NULL, action TEXT NOT NULL,
 details TEXT, occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_admin_audit_target ON admin_audit_log(target_user_id,occurred_at DESC);
CREATE TABLE IF NOT EXISTS deleted_transactions (
 id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 record JSONB NOT NULL, expires_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_deleted_transactions_expiry ON deleted_transactions(expires_at);
COMMIT;
