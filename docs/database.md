# CareSync Supabase PostgreSQL Schema & Security

This document describes the Supabase PostgreSQL schema in `supabase/migrations/` and the pgTAP test suite in `supabase/tests/`.

---

## 1. Migrations Overview

| Migration | Purpose |
|---|---|
| `20261231000100_init_extensions_and_types.sql` | `pgcrypto` extension, domain enums, `set_updated_at()` trigger helper |
| `20261231000200_core_tables_households_and_profiles.sql` | `profiles`, `households`, `household_members`, `care_recipients`, auth signup & owner triggers |
| `20261231000300_care_domain_tables.sql` | `care_tasks`, `observations`, `medications`, `medication_logs`, `appointments`, partial indexes |
| `20261231000400_versioning_and_immutable_handovers.sql` | `bump_row_version()` optimistic locking, `handover_snapshots`, SHA-256 chaining, immutability triggers |
| `20261231000500_audit_logs.sql` | `audit_logs`, `record_audit_log()` triggers across all domain tables, immutability guard |
| `20261231000600_rls_and_household_isolation.sql` | `is_household_member`, `has_household_role`, `shares_household_with`, RLS policies, `create_handover_snapshot` RPC |

---

## 2. Household Isolation & RLS Matrix

Every domain table is scoped by `household_id` with Row Level Security enabled:

| Table | `SELECT` | `INSERT` / `UPDATE` | `DELETE` |
|---|---|---|---|
| `profiles` | Self or active co-member | Self only | Cascade from `auth.users` |
| `households` | Active members | Insert: creator (`auth.uid()`); Update: `owner`, `caregiver` | `owner` |
| `household_members` | Active members | `owner` | `owner` |
| `care_recipients` | Active members | `owner`, `caregiver` | `owner` |
| `care_tasks` | Active members | `owner`, `caregiver`, `family_member` | `owner` |
| `observations` | Active members | `owner`, `caregiver`, `family_member` | `owner` |
| `medications` | Active members | `owner`, `caregiver` | `owner` |
| `medication_logs` | Active members | `owner`, `caregiver` | `owner` |
| `appointments` | Active members | `owner`, `caregiver` | `owner` |
| `handover_snapshots` | Active members | `owner`, `caregiver` | **Forbidden (immutable)** |
| `audit_logs` | `owner`, `caregiver` | **System triggers only** | **Forbidden (immutable)** |

---

## 3. Versioning, Audit Logs & Immutable Handovers

- **Optimistic Versioning:** All mutable tables carry `version integer NOT NULL DEFAULT 1`. `bump_row_version()` auto-increments `version` when unchanged or validates `NEW.version = OLD.version + 1`, raising `SQLSTATE 40001` (`version_conflict`) on stale writes.
- **Audit Logs:** `record_audit_log()` captures `INSERT`, `UPDATE`, and `DELETE` with `old_data`, `new_data`, `changed_fields`, `actor_id`, and `row_version`. `trg_audit_logs_immutable` blocks `UPDATE` and `DELETE`.
- **Immutable Handover Snapshots:** `finalize_handover_snapshot()` serializes per-household numbering (`pg_advisory_xact_lock`), links `previous_snapshot_id`, and computes a 64-char `checksum_sha256`. `trg_handover_snapshots_immutable` blocks all `UPDATE` and `DELETE` operations.

---

## 4. Running Database Tests Locally & in CI

Requires the Supabase CLI and Docker:

```powershell
# Reset local database and apply all migrations + seed.sql
supabase db reset

# Run pgTAP database tests
supabase test db
```

In GitHub Actions, `.github/workflows/ci.yml` includes a `database_tests` job that starts Supabase, applies all migrations, and runs `supabase test db`.
