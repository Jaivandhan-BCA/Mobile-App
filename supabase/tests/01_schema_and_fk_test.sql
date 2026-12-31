-- pgTAP test suite 01: Schema, enums, primary/foreign keys, and RLS flags.
begin;
select plan(17);

-- Core tables exist
select has_table('public', 'profiles', 'profiles table exists');
select has_table('public', 'households', 'households table exists');
select has_table('public', 'household_members', 'household_members table exists');
select has_table('public', 'care_recipients', 'care_recipients table exists');
select has_table('public', 'care_tasks', 'care_tasks table exists');
select has_table('public', 'observations', 'observations table exists');
select has_table('public', 'medications', 'medications table exists');
select has_table('public', 'medication_logs', 'medication_logs table exists');
select has_table('public', 'appointments', 'appointments table exists');
select has_table('public', 'handover_snapshots', 'handover_snapshots table exists');
select has_table('public', 'audit_logs', 'audit_logs table exists');

-- Foreign key integrity checks
select fk_ok('public', 'households', 'created_by', 'public', 'profiles', 'id');
select fk_ok('public', 'household_members', 'household_id', 'public', 'households', 'id');
select fk_ok('public', 'care_tasks', 'household_id', 'public', 'households', 'id');
select fk_ok('public', 'medication_logs', 'medication_id', 'public', 'medications', 'id');
select fk_ok('public', 'handover_snapshots', 'previous_snapshot_id', 'public', 'handover_snapshots', 'id');

-- RLS enabled on all public tables
select is(
  (
    select count(*)::integer
      from pg_class c
      join pg_namespace n on n.oid = c.relnamespace
     where n.nspname = 'public'
       and c.relkind = 'r'
       and c.relrowsecurity = false
  ),
  0,
  'All public tables have Row Level Security enabled'
);

select * from finish();
rollback;
