# Finly database

PostgreSQL 16 schema, migrations and seed definitions for [Finly](https://nidhiflow.in).
The production database is hosted on Neon. Source is versioned separately from runtime data.

## Repositories and contracts

- [Frontend — Finlyfd](https://github.com/nidhiflow/Finlyfd)
- [Backend — Finlyfe-Backend](https://github.com/nidhiflow/Finlyfe-Backend)
- [Database — finly-db](https://github.com/nidhiflow/finly-db)
- [Architecture and cross-repository dependency map](https://github.com/nidhiflow/Finlyfe-Backend/blob/main/docs/ARCHITECTURE.md)
- [Generated API inventory](https://github.com/nidhiflow/Finlyfe-Backend/blob/main/docs/openapi.json)

## Schema and migration sequence

`schema/001_initial_schema.sql` bootstraps the database. Apply every SQL migration in order.
Do not assume the bootstrap file alone represents the current schema.

| Migration | Purpose |
|---|---|
| 001 | Recurring transaction columns |
| 002 | Parent accounts |
| 003 | Goal/account/category relationships |
| 004 | Schema optimization and synchronization |
| 005 | Repeat frequency |
| 006 | Detailed recurrence |
| 007 | Transaction title |
| 008 | Page analytics |
| 009 | Recurring-due indexes |
| 010 | Goal contributions, passkeys and OAuth state |
| 011 | Account payment modes and transaction method |
| 012 | Entitlements, login events, support, audit and transaction recovery |
| 013 | Runtime/SQL schema alignment: payments, user and goal fields, indexes and ownership |

## Current table groups (after all migrations)

| Domain | Tables |
|---|---|
| Identity/security | users, otp_codes, login_devices, login_events, passkey_credentials, passkey_challenges, drive_oauth_states |
| Ledger | accounts, categories, transactions, deleted_transactions, bookmarks (legacy) |
| Planning | budgets, savings_goals, goal_contributions, settings |
| Subscription | payments, coupon_redemptions |
| Support/operations | support_tickets, admin_audit_log, page_analytics |
| AI | ai_chat_messages |

All customer-facing reads/writes must enforce user ownership in the API. Built-in categories are shared identifiers, not necessarily rows in categories. The runtime schema previously removed category-related foreign keys for compatibility; ownership keys must remain. Migration 013 restores the budget user ownership FK without deleting legacy rows; if orphans exist it remains NOT VALID until they are reviewed.

## Local development (disposable database only)

```bash
psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f schema/001_initial_schema.sql
for file in migrations/*.sql; do
  psql "$TEST_DATABASE_URL" -v ON_ERROR_STOP=1 -f "$file" || exit 1
done
```

Set TEST_DATABASE_URL to a fresh local test PostgreSQL database, never the production URL.
Backend CI compares columns, types, nullability, defaults, constraints and indexes of independently installed runtime and SQL schemas in two isolated PGlite databases, then checks replay. GitHub Actions also validates SQL on PostgreSQL 16. Keep backend db/schema.js and incremental SQL migrations compatible in the same release; never expose Neon credentials or customer records to Graphify.

## Release order

For compatible schema additions, merge and verify the database migration first, then backend, then frontend. Review the migration and back up the database before destructive or incompatible changes. Prefer expand/contract migrations. The production migration pipeline retains its existing Neon secret; cross-repository checks use disposable databases and no production credentials.
