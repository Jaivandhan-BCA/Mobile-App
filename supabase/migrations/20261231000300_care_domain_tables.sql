-- 0003: Care domain tables (tasks, observations, medications, logs, appointments).

create table public.care_tasks (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  care_recipient_id uuid references public.care_recipients(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 200),
  description text,
  category text not null default 'general',
  status public.task_status not null default 'pending',
  priority public.task_priority not null default 'medium',
  due_at timestamptz,
  completed_at timestamptz,
  completed_by uuid references public.profiles(id) on delete set null,
  assigned_to uuid references public.profiles(id) on delete set null,
  recurrence_rule text,
  created_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid references public.profiles(id) on delete set null,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz
);

create index idx_care_tasks_household_status_due
  on public.care_tasks (household_id, status, due_at)
  where deleted_at is null;
create index idx_care_tasks_assigned_to
  on public.care_tasks (assigned_to)
  where deleted_at is null;

create trigger trg_care_tasks_set_updated_at
  before update on public.care_tasks
  for each row execute function public.set_updated_at();

create table public.observations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  care_recipient_id uuid references public.care_recipients(id) on delete set null,
  category public.observation_category not null default 'note',
  severity public.observation_severity not null default 'normal',
  title text not null check (char_length(trim(title)) between 1 and 200),
  notes text,
  metrics jsonb not null default '{}'::jsonb,
  observed_at timestamptz not null default timezone('utc', now()),
  recorded_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid references public.profiles(id) on delete set null,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz
);

create index idx_observations_household_observed_at
  on public.observations (household_id, observed_at desc)
  where deleted_at is null;
create index idx_observations_severity
  on public.observations (household_id, severity)
  where deleted_at is null;

create trigger trg_observations_set_updated_at
  before update on public.observations
  for each row execute function public.set_updated_at();

create table public.medications (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  care_recipient_id uuid references public.care_recipients(id) on delete set null,
  name text not null check (char_length(trim(name)) between 1 and 200),
  dosage text not null check (char_length(trim(dosage)) >= 1),
  unit text not null default 'mg',
  schedule_instructions text,
  prescriber_name text,
  status public.medication_status not null default 'active',
  start_date date,
  end_date date,
  created_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid references public.profiles(id) on delete set null,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  check (end_date is null or start_date is null or end_date >= start_date)
);

create index idx_medications_household_status
  on public.medications (household_id, status)
  where deleted_at is null;

create trigger trg_medications_set_updated_at
  before update on public.medications
  for each row execute function public.set_updated_at();

create table public.medication_logs (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  medication_id uuid not null references public.medications(id) on delete cascade,
  status public.medication_log_status not null default 'taken',
  scheduled_for timestamptz,
  administered_at timestamptz not null default timezone('utc', now()),
  administered_by uuid not null references public.profiles(id) on delete restrict,
  notes text,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index idx_medication_logs_household_administered
  on public.medication_logs (household_id, administered_at desc);
create index idx_medication_logs_medication_id
  on public.medication_logs (medication_id);

create trigger trg_medication_logs_set_updated_at
  before update on public.medication_logs
  for each row execute function public.set_updated_at();

create table public.appointments (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  care_recipient_id uuid references public.care_recipients(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 200),
  provider_name text,
  location text,
  starts_at timestamptz not null,
  ends_at timestamptz,
  status public.appointment_status not null default 'scheduled',
  notes text,
  created_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid references public.profiles(id) on delete set null,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  check (ends_at is null or ends_at >= starts_at)
);

create index idx_appointments_household_starts_at
  on public.appointments (household_id, starts_at)
  where deleted_at is null;

create trigger trg_appointments_set_updated_at
  before update on public.appointments
  for each row execute function public.set_updated_at();
