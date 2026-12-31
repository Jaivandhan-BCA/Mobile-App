-- Local development seed data for CareSync (not executed in production).
-- Safe to run repeatedly during `supabase db reset`.

do $$
declare
  v_owner_id uuid := '11111111-1111-1111-1111-111111111111';
  v_caregiver_id uuid := '22222222-2222-2222-2222-222222222222';
  v_household_id uuid := 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
  v_recipient_id uuid := 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
begin
  insert into auth.users (id, email, raw_user_meta_data, aud, role)
  values
    (v_owner_id, 'owner@caresync.local', '{"full_name":"Demo Owner"}'::jsonb, 'authenticated', 'authenticated'),
    (v_caregiver_id, 'caregiver@caresync.local', '{"full_name":"Demo Caregiver"}'::jsonb, 'authenticated', 'authenticated')
  on conflict (id) do nothing;

  insert into public.households (id, name, timezone, created_by)
  values (v_household_id, 'Demo Care Household', 'UTC', v_owner_id)
  on conflict (id) do nothing;

  insert into public.household_members (household_id, user_id, role, status, invited_by)
  values (v_household_id, v_caregiver_id, 'caregiver', 'active', v_owner_id)
  on conflict (household_id, user_id) do nothing;

  insert into public.care_recipients (id, household_id, full_name, created_by)
  values (v_recipient_id, v_household_id, 'Eleanor Vance', v_owner_id)
  on conflict (id) do nothing;
end;
$$;
