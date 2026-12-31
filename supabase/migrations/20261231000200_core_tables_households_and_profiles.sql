-- 0002: Profiles, households, household memberships, and care recipients.

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null default '',
  phone text,
  avatar_url text,
  timezone text not null default 'UTC',
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz
);

create index idx_profiles_email on public.profiles (lower(email));

create trigger trg_profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Automatically provision a profile row when a new Supabase Auth user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Households represent the tenant boundary for care coordination.
create table public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 1 and 120),
  timezone text not null default 'UTC',
  created_by uuid not null references public.profiles(id) on delete restrict,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz
);

create index idx_households_created_by on public.households (created_by);

create trigger trg_households_set_updated_at
  before update on public.households
  for each row execute function public.set_updated_at();

-- Household memberships link users to households with explicit roles.
create table public.household_members (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.household_role not null default 'caregiver',
  status public.membership_status not null default 'active',
  invited_by uuid references public.profiles(id) on delete set null,
  joined_at timestamptz not null default timezone('utc', now()),
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (household_id, user_id)
);

create index idx_household_members_household_id
  on public.household_members (household_id);
create index idx_household_members_user_id
  on public.household_members (user_id);

create trigger trg_household_members_set_updated_at
  before update on public.household_members
  for each row execute function public.set_updated_at();

-- Automatically add the household creator as an active owner on insert.
create or replace function public.add_household_creator_as_owner()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.household_members (
    household_id,
    user_id,
    role,
    status,
    invited_by
  )
  values (
    new.id,
    new.created_by,
    'owner',
    'active',
    new.created_by
  )
  on conflict (household_id, user_id) do nothing;
  return new;
end;
$$;

create trigger trg_households_add_owner
  after insert on public.households
  for each row execute function public.add_household_creator_as_owner();

-- Care recipients belong to a single household.
create table public.care_recipients (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) between 1 and 120),
  date_of_birth date,
  blood_type text,
  allergies jsonb not null default '[]'::jsonb,
  emergency_contacts jsonb not null default '[]'::jsonb,
  medical_notes text,
  created_by uuid not null references public.profiles(id) on delete restrict,
  updated_by uuid references public.profiles(id) on delete set null,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz
);

create index idx_care_recipients_household_id
  on public.care_recipients (household_id)
  where deleted_at is null;

create trigger trg_care_recipients_set_updated_at
  before update on public.care_recipients
  for each row execute function public.set_updated_at();
