-- 0004: Optimistic row versioning and immutable handover snapshots.

-- Enforces optimistic concurrency on mutable tables and bumps version on update.
-- Callers may leave version unchanged (auto-incremented) or pass old.version + 1.
-- Passing any stale or out-of-sequence version raises SQLSTATE 40001.
create or replace function public.bump_row_version()
returns trigger
language plpgsql
as $$
begin
  if new.version is distinct from old.version then
    if new.version <> old.version + 1 then
      raise exception 'version_conflict: expected version %, got %',
        old.version + 1,
        new.version
        using errcode = '40001';
    end if;
  else
    new.version := old.version + 1;
  end if;
  return new;
end;
$$;

create trigger trg_profiles_bump_version
  before update on public.profiles
  for each row execute function public.bump_row_version();

create trigger trg_households_bump_version
  before update on public.households
  for each row execute function public.bump_row_version();

create trigger trg_household_members_bump_version
  before update on public.household_members
  for each row execute function public.bump_row_version();

create trigger trg_care_recipients_bump_version
  before update on public.care_recipients
  for each row execute function public.bump_row_version();

create trigger trg_care_tasks_bump_version
  before update on public.care_tasks
  for each row execute function public.bump_row_version();

create trigger trg_observations_bump_version
  before update on public.observations
  for each row execute function public.bump_row_version();

create trigger trg_medications_bump_version
  before update on public.medications
  for each row execute function public.bump_row_version();

create trigger trg_medication_logs_bump_version
  before update on public.medication_logs
  for each row execute function public.bump_row_version();

create trigger trg_appointments_bump_version
  before update on public.appointments
  for each row execute function public.bump_row_version();

-- Immutable shift handover snapshots with sequential numbering and SHA-256 chain.
create table public.handover_snapshots (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  care_recipient_id uuid references public.care_recipients(id) on delete set null,
  snapshot_number integer not null check (snapshot_number >= 1),
  shift_start timestamptz not null,
  shift_end timestamptz not null,
  summary text not null check (char_length(trim(summary)) >= 1),
  tasks_snapshot jsonb not null default '[]'::jsonb,
  observations_snapshot jsonb not null default '[]'::jsonb,
  medications_snapshot jsonb not null default '[]'::jsonb,
  appointments_snapshot jsonb not null default '[]'::jsonb,
  checksum_sha256 text not null,
  previous_snapshot_id uuid references public.handover_snapshots(id) on delete restrict,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default timezone('utc', now()),
  unique (household_id, snapshot_number),
  check (shift_end >= shift_start)
);

create index idx_handover_snapshots_household_created
  on public.handover_snapshots (household_id, snapshot_number desc);

-- Assigns monotonic snapshot_number, links previous snapshot, and seals SHA-256 checksum.
create or replace function public.finalize_handover_snapshot()
returns trigger
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_prev_id uuid;
  v_prev_number integer;
  v_payload text;
begin
  -- Serialize snapshot numbering per household to prevent race conditions.
  perform pg_advisory_xact_lock(hashtext(new.household_id::text));

  select id, snapshot_number
    into v_prev_id, v_prev_number
    from public.handover_snapshots
   where household_id = new.household_id
   order by snapshot_number desc
   limit 1;

  new.snapshot_number := coalesce(v_prev_number, 0) + 1;
  new.previous_snapshot_id := v_prev_id;
  new.created_at := timezone('utc', now());

  v_payload := concat_ws(
    '|',
    new.household_id::text,
    coalesce(new.care_recipient_id::text, ''),
    new.snapshot_number::text,
    coalesce(new.previous_snapshot_id::text, ''),
    new.shift_start::text,
    new.shift_end::text,
    new.summary,
    new.tasks_snapshot::text,
    new.observations_snapshot::text,
    new.medications_snapshot::text,
    new.appointments_snapshot::text,
    new.created_by::text
  );

  new.checksum_sha256 := encode(extensions.digest(v_payload, 'sha256'), 'hex');
  return new;
end;
$$;

create trigger trg_handover_snapshots_finalize
  before insert on public.handover_snapshots
  for each row execute function public.finalize_handover_snapshot();

-- Hard immutability guard: handover snapshots can never be updated or deleted.
create or replace function public.prevent_handover_snapshot_mutation()
returns trigger
language plpgsql
as $$
begin
  raise exception 'handover_snapshots are immutable and cannot be %', tg_op
    using errcode = '42501';
end;
$$;

create trigger trg_handover_snapshots_immutable
  before update or delete on public.handover_snapshots
  for each row execute function public.prevent_handover_snapshot_mutation();
