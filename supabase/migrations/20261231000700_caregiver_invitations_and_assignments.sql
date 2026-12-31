-- 0007: Caregiver invitations, recipient assignments, and permissioned RPCs.

create type public.invitation_status as enum (
  'pending',
  'accepted',
  'revoked',
  'expired'
);

create table public.household_invitations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  email text not null check (position('@' in trim(email)) > 1),
  role public.household_role not null default 'caregiver',
  assigned_recipient_ids uuid[] not null default '{}'::uuid[],
  token_hash text not null unique,
  status public.invitation_status not null default 'pending',
  invited_by uuid not null references public.profiles(id) on delete restrict,
  accepted_by uuid references public.profiles(id) on delete set null,
  expires_at timestamptz not null default (timezone('utc', now()) + interval '7 days'),
  accepted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index idx_household_invitations_household_status
  on public.household_invitations (household_id, status);
create index idx_household_invitations_email
  on public.household_invitations (lower(email));

create trigger trg_household_invitations_set_updated_at
  before update on public.household_invitations
  for each row execute function public.set_updated_at();

create trigger trg_household_invitations_bump_version
  before update on public.household_invitations
  for each row execute function public.bump_row_version();

create trigger trg_audit_household_invitations
  after insert or update or delete on public.household_invitations
  for each row execute function public.record_audit_log();

create table public.recipient_assignments (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  care_recipient_id uuid not null references public.care_recipients(id) on delete cascade,
  member_id uuid not null references public.household_members(id) on delete cascade,
  assigned_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default timezone('utc', now()),
  unique (care_recipient_id, member_id)
);

create index idx_recipient_assignments_household_member
  on public.recipient_assignments (household_id, member_id);

create trigger trg_audit_recipient_assignments
  after insert or update or delete on public.recipient_assignments
  for each row execute function public.record_audit_log();

alter table public.household_invitations enable row level security;
alter table public.recipient_assignments enable row level security;

-- Invitations: household owners manage; invitees can view pending invites for their email.
create policy household_invitations_select_owner_or_invitee
  on public.household_invitations for select
  to authenticated
  using (
    public.has_household_role(household_id, array['owner']::public.household_role[])
    or lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );

create policy household_invitations_insert_owner
  on public.household_invitations for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner']::public.household_role[])
  );

create policy household_invitations_update_owner
  on public.household_invitations for update
  to authenticated
  using (
    public.has_household_role(household_id, array['owner']::public.household_role[])
  )
  with check (
    public.has_household_role(household_id, array['owner']::public.household_role[])
  );

create policy household_invitations_delete_owner
  on public.household_invitations for delete
  to authenticated
  using (
    public.has_household_role(household_id, array['owner']::public.household_role[])
  );

-- Recipient assignments: household members read; owners manage.
create policy recipient_assignments_select_member
  on public.recipient_assignments for select
  to authenticated
  using (public.is_household_member(household_id));

create policy recipient_assignments_insert_owner
  on public.recipient_assignments for insert
  to authenticated
  with check (
    public.has_household_role(household_id, array['owner']::public.household_role[])
  );

create policy recipient_assignments_delete_owner
  on public.recipient_assignments for delete
  to authenticated
  using (
    public.has_household_role(household_id, array['owner']::public.household_role[])
  );

-- Creates a secure, single-use invitation and returns the raw token once.
create or replace function public.create_household_invitation(
  p_household_id uuid,
  p_email text,
  p_role public.household_role default 'caregiver',
  p_recipient_ids uuid[] default '{}'::uuid[]
)
returns table (
  invitation_id uuid,
  raw_token text,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_raw_token text;
  v_token_hash text;
  v_invitation public.household_invitations;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  if not public.has_household_role(
    p_household_id,
    array['owner']::public.household_role[]
  ) then
    raise exception 'only household admins can send invitations'
      using errcode = '42501';
  end if;

  v_raw_token := replace(
    replace(
      encode(extensions.gen_random_bytes(32), 'base64'),
      '+',
      '-'
    ),
    '/',
    '_'
  );
  v_raw_token := rtrim(v_raw_token, '=');
  v_token_hash := encode(extensions.digest(v_raw_token, 'sha256'), 'hex');

  insert into public.household_invitations (
    household_id,
    email,
    role,
    assigned_recipient_ids,
    token_hash,
    invited_by
  )
  values (
    p_household_id,
    lower(trim(p_email)),
    p_role,
    coalesce(p_recipient_ids, '{}'::uuid[]),
    v_token_hash,
    auth.uid()
  )
  returning * into v_invitation;

  return query select v_invitation.id, v_raw_token, v_invitation.expires_at;
end;
$$;

-- Validates and accepts a secure invitation token for the authenticated user.
create or replace function public.accept_household_invitation(
  p_raw_token text
)
returns public.household_members
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_token_hash text;
  v_invite public.household_invitations;
  v_member public.household_members;
  v_user_email text;
  v_recipient_id uuid;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  select email into v_user_email
    from public.profiles
   where id = auth.uid();

  v_token_hash := encode(extensions.digest(trim(p_raw_token), 'sha256'), 'hex');

  select * into v_invite
    from public.household_invitations
   where token_hash = v_token_hash
   for update;

  if not found then
    raise exception 'invitation not found' using errcode = 'P0002';
  end if;

  if v_invite.status <> 'pending' then
    raise exception 'invitation is no longer pending' using errcode = '22023';
  end if;

  if v_invite.expires_at <= timezone('utc', now()) then
    update public.household_invitations
       set status = 'expired'
     where id = v_invite.id;
    raise exception 'invitation has expired' using errcode = '22023';
  end if;

  if lower(coalesce(v_user_email, '')) <> lower(v_invite.email) then
    raise exception 'invitation email does not match signed-in account'
      using errcode = '42501';
  end if;

  insert into public.household_members (
    household_id,
    user_id,
    role,
    status,
    invited_by
  )
  values (
    v_invite.household_id,
    auth.uid(),
    v_invite.role,
    'active',
    v_invite.invited_by
  )
  on conflict (household_id, user_id) do update
    set role = excluded.role,
        status = 'active',
        invited_by = excluded.invited_by
  returning * into v_member;

  foreach v_recipient_id in array v_invite.assigned_recipient_ids
  loop
    insert into public.recipient_assignments (
      household_id,
      care_recipient_id,
      member_id,
      assigned_by
    )
    values (
      v_invite.household_id,
      v_recipient_id,
      v_member.id,
      v_invite.invited_by
    )
    on conflict (care_recipient_id, member_id) do nothing;
  end loop;

  update public.household_invitations
     set status = 'accepted',
         accepted_by = auth.uid(),
         accepted_at = timezone('utc', now())
   where id = v_invite.id;

  return v_member;
end;
$$;

-- Revokes a member's access and clears their recipient assignments.
create or replace function public.revoke_caregiver_access(
  p_household_id uuid,
  p_member_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_target public.household_members;
  v_active_owners integer;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;

  if not public.has_household_role(
    p_household_id,
    array['owner']::public.household_role[]
  ) then
    raise exception 'only household admins can revoke access'
      using errcode = '42501';
  end if;

  select * into v_target
    from public.household_members
   where id = p_member_id
     and household_id = p_household_id
   for update;

  if not found then
    raise exception 'household member not found' using errcode = 'P0002';
  end if;

  if v_target.role = 'owner' and v_target.status = 'active' then
    select count(*)::integer into v_active_owners
      from public.household_members
     where household_id = p_household_id
       and role = 'owner'
       and status = 'active';

    if v_active_owners <= 1 then
      raise exception 'cannot remove the last active household admin'
        using errcode = '22023';
    end if;
  end if;

  delete from public.recipient_assignments
   where household_id = p_household_id
     and member_id = p_member_id;

  update public.household_members
     set status = 'removed'
   where id = p_member_id;
end;
$$;
