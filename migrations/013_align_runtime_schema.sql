-- Bring SQL-only installs up to the same contract as backend db/schema.js.
-- Additive/idempotent, with the same nullable fields and category-reference
-- compatibility already established by the backend. No records are deleted.
BEGIN;
ALTER TABLE users ADD COLUMN IF NOT EXISTS photo TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS subscription_tier TEXT DEFAULT 'Free';
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_admin BOOLEAN DEFAULT false;
ALTER TABLE users ADD COLUMN IF NOT EXISTS google_id TEXT UNIQUE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS google_drive_refresh_token TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS subscription_expires_at TIMESTAMP;
ALTER TABLE users ALTER COLUMN password DROP NOT NULL;
ALTER TABLE otp_codes ADD COLUMN IF NOT EXISTS phone TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS target_date TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS emoji TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS color TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS start_date TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS tracking_mode TEXT DEFAULT 'Manual';
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS type TEXT DEFAULT 'one-time';
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS linked_account TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS carry_forward BOOLEAN DEFAULT false;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS notes TEXT;
ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'active';
ALTER TABLE budgets ADD COLUMN IF NOT EXISTS created_at TIMESTAMP DEFAULT NOW();
ALTER TABLE budgets ALTER COLUMN amount SET DEFAULT 0;
-- Built-in category IDs are validated by the API and are not always SQL category rows.
-- Match runtime schema without altering ownership constraints.
ALTER TABLE budgets ALTER COLUMN category_id DROP NOT NULL;
ALTER TABLE budgets DROP CONSTRAINT IF EXISTS budgets_category_id_fkey;
ALTER TABLE budgets DROP CONSTRAINT IF EXISTS budgets_user_id_category_id_month_key;
-- Older runtime sync inadvertently dropped all budget foreign keys. Restore
-- ownership without deleting legacy orphans or blocking the migration.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conrelid='budgets'::regclass
      AND contype='f' AND pg_get_constraintdef(oid) LIKE 'FOREIGN KEY (user_id) REFERENCES users(id)%'
  ) THEN
    ALTER TABLE budgets ADD CONSTRAINT budgets_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_constraint WHERE conrelid='budgets'::regclass
      AND conname='budgets_user_id_fkey' AND NOT convalidated
  ) AND NOT EXISTS (
    SELECT 1 FROM budgets b WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.id=b.user_id)
  ) THEN
    ALTER TABLE budgets VALIDATE CONSTRAINT budgets_user_id_fkey;
  END IF;
END $$;
ALTER TABLE transactions ALTER COLUMN account_id DROP NOT NULL;
ALTER TABLE transactions DROP CONSTRAINT IF EXISTS transactions_account_id_fkey;
ALTER TABLE transactions DROP CONSTRAINT IF EXISTS transactions_category_id_fkey;
ALTER TABLE transactions DROP CONSTRAINT IF EXISTS transactions_to_account_id_fkey;

CREATE TABLE IF NOT EXISTS payments (
    id TEXT PRIMARY KEY,
    order_id TEXT UNIQUE,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    plan TEXT NOT NULL,
    billing_cycle TEXT NOT NULL DEFAULT 'monthly',
    amount INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'created',
    method TEXT NOT NULL DEFAULT 'checkout',
    razorpay_payment_id TEXT,
    qr_code_id TEXT UNIQUE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_payments_user_id ON payments(user_id);
CREATE INDEX IF NOT EXISTS idx_payments_qr_code_id ON payments(qr_code_id);
CREATE INDEX IF NOT EXISTS idx_transactions_user_date ON transactions(user_id,date DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_user_category ON transactions(user_id,category_id);
CREATE INDEX IF NOT EXISTS idx_transactions_user_type_date ON transactions(user_id,type,date);
CREATE INDEX IF NOT EXISTS idx_transactions_account_id ON transactions(account_id);
CREATE INDEX IF NOT EXISTS idx_transactions_to_account_id ON transactions(to_account_id);
COMMIT;
