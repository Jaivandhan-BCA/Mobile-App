-- pgTAP test suite 04: Caregiver invitations, recipient assignments, and access removal.
begin;
select plan(6);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('70000000-0000-0000-0000-000000000001', 'admin@care.local', '{"full_name":"Admin"}'::jsonb, 'authenticated', 'authenticated'),
  ('70000000-0000-0000-0000-000000000002', 'nurse@care.local', '{"full_name":"Nurse"}'::jsonb, 'authenticated', 'authenticated');

insert into public.households (id, name, created_by) values
  ('80000000-0000-0000-0000-000000000001', 'Vance Care Team', '70000000-0000-0000-0000-000000000001');

insert into public.care_recipients (id, household_id, full_name, created_by) values
  ('90000000-0000-0000-0000-000000000001', '80000000-0000-0000-0000-000000000001', 'Eleanor Vance', '70000000-0000-0000-0000-000000000001');

-- Admin creates a secure invitation with pre-assigned recipient
set local role authenticated;
select set_config('request.jwt.claim.sub', '70000000-0000-0000-0000-000000000001', true);

create temporary table _invite_result as
  select * from public.create_household_invitation(
    '80000000-0000-0000-0000-000000000001',
    'nurse@care.local',
    'caregiver',
    array['90000000-0000-0000-0000-000000000001']::uuid[]
  );

select ok(
  (select length(raw_token) > 20 from _invite_result),
  'create_household_invitation returns a secure non-empty token'
);

-- Nurse accepts the invitation
select set_config('request.jwt.claim.sub', '70000000-0000-0000-0000-000000000002', true);

select is(
  (select role::text from public.accept_household_invitation((select raw_token from _invite_result))),
  'caregiver',
  'Invited user becomes an active caregiver upon accepting token'
);

select is(
  (select count(*)::integer from public.recipient_assignments where household_id = '80000000-0000-0000-0000-000000000001'),
  1,
  'Recipient assignment is provisioned on invitation acceptance'
);

-- Non-admin caregiver cannot create invitations or revoke access
select throws_ok(
  $$select * from public.create_household_invitation(
      '80000000-0000-0000-0000-000000000001',
      'other@care.local',
      'caregiver'
    )$$,
  '42501',
  null,
  'Caregiver cannot send household invitations'
);

-- Admin revokes caregiver access and clears assignments
select set_config('request.jwt.claim.sub', '70000000-0000-0000-0000-000000000001', true);
select public.revoke_caregiver_access(
  '80000000-0000-0000-0000-000000000001',
  (select id from public.household_members where user_id = '70000000-0000-0000-0000-000000000002')
);

select is(
  (select status::text from public.household_members where user_id = '70000000-0000-0000-0000-000000000002'),
  'removed',
  'Admin can revoke caregiver access'
);

select is(
  (select count(*)::integer from public.recipient_assignments where household_id = '80000000-0000-0000-0000-000000000001'),
  0,
  'Revoking caregiver access clears their recipient assignments'
);

select * from finish();
rollback;
