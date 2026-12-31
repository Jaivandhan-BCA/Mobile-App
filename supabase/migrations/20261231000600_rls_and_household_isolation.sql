-- 0006: Household isolation helper functions, RLS policies, and handover RPC.

-- Returns true if the authenticated user is an active member of p_household_id.
create or replace function public.is_household_member(p_household_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
      from public.household_members hm
     where hm.household_id = p_household_id
       and hm.user_id = auth.uid()
       and hm.status = 'active'
  );
$$;

-- Returns true if the authenticated user holds one of p_roles in p_household_id.
create or replace function public.has_household_role(
  p_household_id uuid,
  p_roles public.household_role[]
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
      from public.household_members hm
     where hm.household_id = p_household_id
       and hm.user_id = auth.uid()
       and hm.status = 'active'
       and hm.role = any (p_roles)
  );
$$;

-- Returns true if the authenticated user shares any active household with p_user_id.
create or replace function public.shares_household_with(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
      from public.household_members self_hm
      join public.household_members other_hm
        on other_hm.household_id = self_hm.household_id
     where self_hm.user_id = auth.uid()
       and self_hm.status = 'active'
       and other_hm.user_id = p_user_id
       and other_hm.status = 'active'
  );
$$;

-- Enable RLS on all public CareSync tables.
alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.care_recipients enable row level security;
alter table public.care_tasks enable row level security;
alter table public.observations enable row level security;
alter table public.medications enable row level security;
alter table public.medication_logs enable row level security;
alter table public.appointments enable row level security;
alter table public.handover_snapshots enable row level security;
alter table public.audit_logs enable row level security;

-- Profiles: self or co-member read; self-only update.
create policy profiles_select_self_or_comember
  on public.profiles for select
  to authenticated
  using (id = auth.uid() or public.shares_household_with(id));

create policy profiles_update_self
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Households: active members can read; authenticated users can create; owners/caregivers update; owners delete.
create policy households_select_member
  on public.households for select
  to authenticated
  using (public.is_household_member(id));

create policy households_insert_creator
  on public.households for insert
  to authenticated
  with check (created_by = auth.uid());

create policy households_update_owner_or_caregiver
  on public.households for update
  to authenticated
  using (public.has_household_role(id, array['owner', 'caregiver']::public.household_role[]))
  with check (public.has_household_role(id, array['owner', 'caregiver']::public.household_role[]));

create policy households_delete_owner
  on public.households for delete
  to authenticated
  using (public.has_household_role(id, array['owner']::public.household_role[]));

-- Household members: active members can view; owners manage membership.
create policy household_members_select_member
  on public.household_members for select
  to authenticated
  using (public.is_household_member(household_id));

create policy household_members_insert_owner
  on public.household_members for insert
  to authenticated
  with check (public.has_household_role(household_id, array['owner']::public.household_role[]));

create policy household_members_update_owner
  on public.household_members for update
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]))
  with check (public.has_household_role(household_id, array['owner']::public.household_role[]));

create policy household_members_delete_owner
  on public.household_members for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Care recipients: members read; owners/caregivers write; owners delete.
create policy care_recipients_select_member
  on public.care_recipients for select
  to authenticated
  using (public.is_household_member(household_id));

create policy care_recipients_insert_care_team
  on public.care_recipients for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy care_recipients_update_care_team
  on public.care_recipients for update
  to authenticated
  using (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  )
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy care_recipients_delete_owner
  on public.care_recipients for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Care tasks: members read; owners/caregivers/family_members write; owners delete.
create policy care_tasks_select_member
  on public.care_tasks for select
  to authenticated
  using (public.is_household_member(household_id));

create policy care_tasks_insert_contributors
  on public.care_tasks for insert
  to authenticated
  with check (
    public.has_household_role(
      household_id,
      array['owner', 'caregiver', 'family_member']::public.household_role[]
    )
  );

create policy care_tasks_update_contributors
  on public.care_tasks for update
  to authenticated
  using (
    public.has_household_role(
      household_id,
      array['owner', 'caregiver', 'family_member']::public.household_role[]
    )
  )
  with check (
    public.has_household_role(
      household_id,
      array['owner', 'caregiver', 'family_member']::public.household_role[]
    )
  );

create policy care_tasks_delete_owner
  on public.care_tasks for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Observations: members read; owners/caregivers/family_members write; owners delete.
create policy observations_select_member
  on public.observations for select
  to authenticated
  using (public.is_household_member(household_id));

create policy observations_insert_contributors
  on public.observations for insert
  to authenticated
  with check (
    public.has_household_role(
      household_id,
      array['owner', 'caregiver', 'family_member']::public.household_role[]
    )
  );

create policy observations_update_contributors
  on public.observations for update
  to authenticated
  using (
    public.has_household_role(
      household_id,
      array['owner', 'caregiver', 'family_member']::public.household_role[]
    )
  )
  with check (
    public.has_household_role(
      household_id,
      array['owner', 'caregiver', 'family_member']::public.household_role[]
    )
  );

create policy observations_delete_owner
  on public.observations for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Medications: members read; owners/caregivers write; owners delete.
create policy medications_select_member
  on public.medications for select
  to authenticated
  using (public.is_household_member(household_id));

create policy medications_insert_care_team
  on public.medications for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy medications_update_care_team
  on public.medications for update
  to authenticated
  using (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  )
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy medications_delete_owner
  on public.medications for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Medication logs: members read; owners/caregivers write; owners delete.
create policy medication_logs_select_member
  on public.medication_logs for select
  to authenticated
  using (public.is_household_member(household_id));

create policy medication_logs_insert_care_team
  on public.medication_logs for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy medication_logs_update_care_team
  on public.medication_logs for update
  to authenticated
  using (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  )
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy medication_logs_delete_owner
  on public.medication_logs for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Appointments: members read; owners/caregivers write; owners delete.
create policy appointments_select_member
  on public.appointments for select
  to authenticated
  using (public.is_household_member(household_id));

create policy appointments_insert_care_team
  on public.appointments for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy appointments_update_care_team
  on public.appointments for update
  to authenticated
  using (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  )
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

create policy appointments_delete_owner
  on public.appointments for delete
  to authenticated
  using (public.has_household_role(household_id, array['owner']::public.household_role[]));

-- Handover snapshots: members read; owners/caregivers insert; no update/delete.
create policy handover_snapshots_select_member
  on public.handover_snapshots for select
  to authenticated
  using (public.is_household_member(household_id));

create policy handover_snapshots_insert_care_team
  on public.handover_snapshots for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
    and created_by = auth.uid()
  );

-- Audit logs: read-only for household owners and caregivers; no client writes.
create policy audit_logs_select_care_team
  on public.audit_logs for select
  to authenticated
  using (
    household_id is not null
    and public.has_household_role(household_id, array['owner', 'caregiver']::public.household_role[])
  );

-- Atomic helper RPC to capture an immutable shift handover snapshot.
create or replace function public.create_handover_snapshot(
  p_household_id uuid,
  p_care_recipient_id uuid,
  p_shift_start timestamptz,
  p_shift_end timestamptz,
  p_summary text
)
returns public.handover_snapshots
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tasks jsonb;
  v_observations jsonb;
  v_medications jsonb;
  v_appointments jsonb;
  v_snapshot public.handover_snapshots;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  if not public.has_household_role(
    p_household_id,
    array['owner', 'caregiver']::public.household_role[]
  ) then
    raise exception 'insufficient household permissions' using errcode = '42501';
  end if;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.due_at nulls last), '[]'::jsonb)
    into v_tasks
    from public.care_tasks t
   where t.household_id = p_household_id
     and t.deleted_at is null
     and (p_care_recipient_id is null or t.care_recipient_id = p_care_recipient_id);

  select coalesce(jsonb_agg(to_jsonb(o) order by o.observed_at desc), '[]'::jsonb)
    into v_observations
    from public.observations o
   where o.household_id = p_household_id
     and o.deleted_at is null
     and o.observed_at between p_shift_start and p_shift_end
     and (p_care_recipient_id is null or o.care_recipient_id = p_care_recipient_id);

  select coalesce(jsonb_agg(to_jsonb(m) order by m.name), '[]'::jsonb)
    into v_medications
    from public.medications m
   where m.household_id = p_household_id
     and m.deleted_at is null
     and m.status = 'active'
     and (p_care_recipient_id is null or m.care_recipient_id = p_care_recipient_id);

  select coalesce(jsonb_agg(to_jsonb(a) order by a.starts_at), '[]'::jsonb)
    into v_appointments
    from public.appointments a
   where a.household_id = p_household_id
     and a.deleted_at is null
     and a.starts_at >= p_shift_start
     and (p_care_recipient_id is null or a.care_recipient_id = p_care_recipient_id);

  insert into public.handover_snapshots (
    household_id,
    care_recipient_id,
    snapshot_number,
    shift_start,
    shift_end,
    summary,
    tasks_snapshot,
    observations_snapshot,
    medications_snapshot,
    appointments_snapshot,
    checksum_sha256,
    created_by
  )
  values (
    p_household_id,
    p_care_recipient_id,
    1,
    p_shift_start,
    p_shift_end,
    p_summary,
    v_tasks,
    v_observations,
    v_medications,
    v_appointments,
    '',
    auth.uid()
  )
  returning * into v_snapshot;

  return v_snapshot;
end;
$$;
