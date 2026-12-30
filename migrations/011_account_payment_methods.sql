-- Additive metadata only: preserves all balances, legacy accounts and history.
BEGIN;
ALTER TABLE accounts ADD COLUMN IF NOT EXISTS bank_name TEXT;
ALTER TABLE accounts ADD COLUMN IF NOT EXISTS payment_modes TEXT[];
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS payment_method TEXT;
COMMIT;
