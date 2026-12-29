-- Efficient, non-destructive lookups for the recurring transaction worker.
-- Keep this synchronized with finly backend db/schema.js.
CREATE INDEX IF NOT EXISTS idx_transactions_recurring_due
  ON transactions(next_due_date) WHERE is_recurring = true AND status = 'active';
CREATE INDEX IF NOT EXISTS idx_transactions_occurrence
  ON transactions(user_id, repeat_group_id, date) WHERE repeat_group_id IS NOT NULL;
