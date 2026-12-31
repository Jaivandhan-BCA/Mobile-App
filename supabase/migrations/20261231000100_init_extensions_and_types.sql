-- 0001: Extensions, domain enums, and shared timestamp trigger helper.

create extension if not exists pgcrypto with schema extensions;

-- Membership & access roles within a CareSync household.
create type public.household_role as enum (
  'owner',
  'caregiver',
  'family_member',
  'viewer'
);

create type public.membership_status as enum (
  'active',
  'invited',
  'suspended',
  'removed'
);

-- Care task workflow states and priorities.
create type public.task_status as enum (
  'pending',
  'in_progress',
  'completed',
  'skipped',
  'overdue'
);

create type public.task_priority as enum (
  'low',
  'medium',
  'high',
  'urgent'
);

-- Clinical / daily care observation classifications.
create type public.observation_category as enum (
  'vitals',
  'mood',
  'nutrition',
  'sleep',
  'mobility',
  'symptom',
  'medication_effect',
  'note'
);

create type public.observation_severity as enum (
  'normal',
  'attention',
  'urgent'
);

-- Medication & administration log states.
create type public.medication_status as enum (
  'active',
  'paused',
  'completed',
  'discontinued'
);

create type public.medication_log_status as enum (
  'taken',
  'missed',
  'skipped',
  'late'
);

-- Appointment lifecycle states.
create type public.appointment_status as enum (
  'scheduled',
  'completed',
  'cancelled',
  'rescheduled'
);

-- Audit log operation types.
create type public.audit_action as enum (
  'INSERT',
  'UPDATE',
  'DELETE'
);

-- Shared trigger function to maintain updated_at timestamps in UTC.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := timezone('utc', now());
  return new;
end;
$$;
