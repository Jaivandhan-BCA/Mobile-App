-- 0005: Immutable audit log table and automatic change-capture triggers.

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  household_id uuid references public.households(id) on delete set null,
  table_name text not null,
  record_id uuid not null,
  action public.audit_action not null,
  actor_id uuid references public.profiles(id) on delete set null,
  old_data jsonb,
  new_data jsonb,
  changed_fields text[] not null default '{}'::text[],
  row_version integer,
  created_at timestamptz not null default timezone('utc', now())
);

create index idx_audit_logs_household_created
  on public.audit_logs (household_id, created_at desc);
create index idx_audit_logs_table_record
  on public.audit_logs (table_name, record_id, created_at desc);

create or replace function public.prevent_audit_log_mutation()
returns trigger
language plpgsql
as $$
begin
  raise exception 'audit_logs are immutable and cannot be %', tg_op
    using errcode = '42501';
end;
$$;

create trigger trg_audit_logs_immutable
  before update or delete on public.audit_logs
  for each row execute function public.prevent_audit_log_mutation();

create or replace function public.record_audit_log()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old jsonb;
  v_new jsonb;
  v_household_id uuid;
  v_record_id uuid;
  v_row_version integer;
  v_actor_id uuid;
  v_changed text[] := '{}'::text[];
  v_key text;
begin
  v_old := case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) else null end;
  v_new := case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) else null end;

  if tg_table_name = 'households' then
    v_household_id := coalesce((v_new ->> 'id')::uuid, (v_old ->> 'id')::uuid);
  else
    v_household_id := coalesce(
      (v_new ->> 'household_id')::uuid,
      (v_old ->> 'household_id')::uuid
    );
  end if;

  v_record_id := coalesce((v_new ->> 'id')::uuid, (v_old ->> 'id')::uuid);
  v_row_version := coalesce(
    (v_new ->> 'version')::integer,
    (v_new ->> 'snapshot_number')::integer,
    (v_old ->> 'version')::integer
  );

  v_actor_id := coalesce(
    auth.uid(),
    (v_new ->> 'updated_by')::uuid,
    (v_new ->> 'created_by')::uuid,
    (v_new ->> 'recorded_by')::uuid,
    (v_new ->> 'administered_by')::uuid,
    (v_old ->> 'updated_by')::uuid
  );

  if tg_op = 'UPDATE' then
    for v_key in select jsonb_object_keys(v_new)
    loop
      if (v_old -> v_key) is distinct from (v_new -> v_key) then
        v_changed := array_append(v_changed, v_key);
      end if;
    end loop;
  end if;

  insert into public.audit_logs (
    household_id,
    table_name,
    record_id,
    action,
    actor_id,
    old_data,
    new_data,
    changed_fields,
    row_version
  )
  values (
    v_household_id,
    tg_table_name,
    v_record_id,
    tg_op::public.audit_action,
    v_actor_id,
    v_old,
    v_new,
    v_changed,
    v_row_version
  );

  return coalesce(new, old);
end;
$$;

create trigger trg_audit_households
  after insert or update or delete on public.households
  for each row execute function public.record_audit_log();

create trigger trg_audit_household_members
  after insert or update or delete on public.household_members
  for each row execute function public.record_audit_log();

create trigger trg_audit_care_recipients
  after insert or update or delete on public.care_recipients
  for each row execute function public.record_audit_log();

create trigger trg_audit_care_tasks
  after insert or update or delete on public.care_tasks
  for each row execute function public.record_audit_log();

create trigger trg_audit_observations
  after insert or update or delete on public.observations
  for each row execute function public.record_audit_log();

create trigger trg_audit_medications
  after insert or update or delete on public.medications
  for each row execute function public.record_audit_log();

create trigger trg_audit_medication_logs
  after insert or update or delete on public.medication_logs
  for each row execute function public.record_audit_log();

create trigger trg_audit_appointments
  after insert or update or delete on public.appointments
  for each row execute function public.record_audit_log();

create trigger trg_audit_handover_snapshots
  after insert or update or delete on public.handover_snapshots
  for each row execute function public.record_audit_log();
