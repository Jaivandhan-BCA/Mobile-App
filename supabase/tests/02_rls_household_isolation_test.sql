-- pgTAP test suite 02: Household isolation and role-based RLS policies.
begin;
select plan(8);

-- Create two isolated households with separate users.
insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('10000000-0000-0000-0000-000000000001', 'alice@test.local', '{"full_name":"Alice"}'::jsonb, 'authenticated', 'authenticated'),
  ('10000000-0000-0000-0000-000000000002', 'bob@test.local', '{"full_name":"Bob"}'::jsonb, 'authenticated', 'authenticated'),
  ('10000000-0000-0000-0000-000000000003', 'viewer@test.local', '{"full_name":"Viewer"}'::jsonb, 'authenticated', 'authenticated');

insert into public.households (id, name, created_by) values
  ('20000000-0000-0000-0000-000000000001', 'Alice Household', '10000000-0000-0000-0000-000000000001'),
  ('20000000-0000-0000-0000-000000000002', 'Bob Household', '10000000-0000-0000-0000-000000000002');

insert into public.household_members (household_id, user_id, role, status) values
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', 'viewer', 'active');

insert into public.care_tasks (id, household_id, title, created_by) values
  ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'Alice Morning Meds', '10000000-0000-0000-0000-000000000001'),
  ('30000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'Bob Evening Walk', '10000000-0000-0000-0000-000000000002');

-- Act as Alice
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);

select is(
  (select count(*)::integer from public.households),
  1,
  'Alice sees only her own household'
);

select is(
  (select count(*)::integer from public.care_tasks),
  1,
  'Alice sees only tasks in her household'
);

select throws_ok(
  $$insert into public.care_tasks (household_id, title, created_by)
    values ('20000000-0000-0000-0000-000000000002', 'Cross-tenant write', '10000000-0000-0000-0000-000000000001')$$,
  '42501',
  null,
  'Alice cannot insert a task into Bob household'
);

-- Act as Viewer in Alice Household
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);

select is(
  (select count(*)::integer from public.care_tasks),
  1,
  'Viewer can read tasks in their household'
);

select throws_ok(
  $$insert into public.care_tasks (household_id, title, created_by)
    values ('20000000-0000-0000-0000-000000000001', 'Viewer write', '10000000-0000-0000-0000-000000000003')$$,
  '42501',
  null,
  'Viewer cannot insert care tasks'
);

select throws_ok(
  $$insert into public.medications (household_id, name, dosage, created_by)
    values ('20000000-0000-0000-0000-000000000001', 'Aspirin', '100', '10000000-0000-0000-0000-000000000003')$$,
  '42501',
  null,
  'Viewer cannot insert medications'
);

select is(
  (select count(*)::integer from public.audit_logs),
  0,
  'Viewer cannot read household audit logs'
);

-- Act as Bob
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);

select is(
  (select count(*)::integer from public.care_tasks where id = '30000000-0000-0000-0000-000000000001'),
  0,
  'Bob cannot see Alice task by ID'
);

select * from finish();
rollback;
