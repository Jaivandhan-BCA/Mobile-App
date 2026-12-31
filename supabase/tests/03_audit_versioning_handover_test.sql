-- pgTAP test suite 03: Versioning, audit logs, and immutable handover snapshots.
begin;
select plan(10);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('40000000-0000-0000-0000-000000000001', 'carer@test.local', '{"full_name":"Carer"}'::jsonb, 'authenticated', 'authenticated');

insert into public.households (id, name, created_by) values
  ('50000000-0000-0000-0000-000000000001', 'Test Care Home', '40000000-0000-0000-0000-000000000001');

set local role authenticated;
select set_config('request.jwt.claim.sub', '40000000-0000-0000-0000-000000000001', true);

insert into public.care_tasks (id, household_id, title, created_by) values
  ('60000000-0000-0000-0000-000000000001', '50000000-0000-0000-0000-000000000001', 'Check blood pressure', '40000000-0000-0000-0000-000000000001');

-- 1. Row version auto-bumps on update
update public.care_tasks
   set status = 'completed',
       completed_at = timezone('utc', now()),
       completed_by = '40000000-0000-0000-0000-000000000001'
 where id = '60000000-0000-0000-0000-000000000001';

select is(
  (select version from public.care_tasks where id = '60000000-0000-0000-0000-000000000001'),
  2,
  'care_tasks.version increments from 1 to 2 on update'
);

-- 2. Stale/out-of-sequence version update is rejected with SQLSTATE 40001
select throws_ok(
  $$update public.care_tasks
       set title = 'Stale write', version = 1
     where id = '60000000-0000-0000-0000-000000000001'$$,
  '40001',
  null,
  'Stale version update raises 40001 version_conflict'
);

-- 3. Audit logs recorded INSERT and UPDATE
select is(
  (select count(*)::integer from public.audit_logs where table_name = 'care_tasks' and record_id = '60000000-0000-0000-0000-000000000001'),
  2,
  'Audit logs capture both INSERT and UPDATE for care_tasks'
);

-- 4. Audit logs are immutable
reset role;
select throws_ok(
  $$delete from public.audit_logs$$,
  '42501',
  null,
  'audit_logs cannot be deleted'
);

select throws_ok(
  $$update public.audit_logs set table_name = 'tampered'$$,
  '42501',
  null,
  'audit_logs cannot be updated'
);

-- 5. Handover snapshots via RPC: monotonic numbering, previous link, checksum, immutability
set local role authenticated;
select set_config('request.jwt.claim.sub', '40000000-0000-0000-0000-000000000001', true);

select is(
  (select snapshot_number from public.create_handover_snapshot(
    '50000000-0000-0000-0000-000000000001',
    null,
    timezone('utc', now()) - interval '8 hours',
    timezone('utc', now()),
    'Morning shift completed cleanly.'
  )),
  1,
  'First handover snapshot receives snapshot_number = 1'
);

select is(
  (select snapshot_number from public.create_handover_snapshot(
    '50000000-0000-0000-0000-000000000001',
    null,
    timezone('utc', now()),
    timezone('utc', now()) + interval '8 hours',
    'Evening shift handover.'
  )),
  2,
  'Second handover snapshot receives snapshot_number = 2'
);

select ok(
  (select previous_snapshot_id is not null and length(checksum_sha256) = 64
     from public.handover_snapshots
    where household_id = '50000000-0000-0000-0000-000000000001'
      and snapshot_number = 2),
  'Second snapshot links previous_snapshot_id and computes 64-char SHA-256 checksum'
);

reset role;
select throws_ok(
  $$update public.handover_snapshots set summary = 'Tampered summary'$$,
  '42501',
  null,
  'handover_snapshots cannot be updated'
);

select throws_ok(
  $$delete from public.handover_snapshots$$,
  '42501',
  null,
  'handover_snapshots cannot be deleted'
);

select * from finish();
rollback;
