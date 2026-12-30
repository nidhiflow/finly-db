-- Additive and replay-safe. Existing loan accounts and ledger entries are unchanged.
ALTER TABLE accounts ADD COLUMN IF NOT EXISTS loan_details JSONB;
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS loan_account_id TEXT;
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS loan_event TEXT;
CREATE INDEX IF NOT EXISTS idx_transactions_loan ON transactions(user_id,loan_account_id);
