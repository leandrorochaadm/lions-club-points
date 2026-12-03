-- ============================================================================
-- 0024 — Membership decision
--
-- **What this migration is for.** The board of a club (president or secretary,
-- through `club_access`) lists the pending membership requests, approves or
-- rejects them. Approving creates the member, the login account and the access
-- of the member (`member_access`).
--
-- No function here is open to `anon`: there is no public exception.
-- `member_access` is read by the board of the club and by its owner, and is
-- written only by `security definer` functions.
-- ============================================================================

-- Target of the composite foreign key below.
alter table member add constraint member_id_club_id_key unique (id, club_id);

create table if not exists member_access (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid not null references club(id) on delete cascade,
  member_id    uuid not null unique,
  auth_user_id uuid not null unique references auth.users(id) on delete cascade,
  whatsapp     text not null check (whatsapp ~ '^[0-9]{10,11}$'),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  -- The member belongs to the same club.
  foreign key (member_id, club_id) references member(id, club_id) on delete cascade
);

alter table member_access enable row level security;

revoke all on member_access from public, anon;
revoke insert, update, delete on member_access from authenticated;

drop policy if exists member_access_read on member_access;
create policy member_access_read on member_access for select to authenticated
  using (club_id = current_club_id() or auth_user_id = auth.uid());

-- ── Login account of a member ───────────────────────────────────────────────
--
-- Same rows as `create_login` (0013), but the password hash is the one stored in
-- the request and there is no initial password mark. The token columns need an
-- empty string, not `null`.
create or replace function create_member_login(p_email text, p_password_hash text)
returns uuid
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  if exists (select 1 from auth.users where email = p_email) then
    raise exception 'Este acesso já existe.' using errcode = 'P0005';
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at,
    confirmation_token, recovery_token,
    email_change, email_change_token_new
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id,
    'authenticated', 'authenticated', p_email,
    p_password_hash,
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{}'::jsonb,
    now(), now(),
    '', '', '', ''
  );

  insert into auth.identities (
    provider_id, user_id, identity_data, provider,
    last_sign_in_at, created_at, updated_at
  ) values (
    v_id::text, v_id,
    jsonb_build_object('sub', v_id::text, 'email', p_email, 'email_verified', true),
    'email', now(), now(), now()
  );

  return v_id;
end;
$$;

-- Only `approve_membership_request` calls it.
revoke execute on function create_member_login(text, text) from public, anon, authenticated;

-- ── Board list ──────────────────────────────────────────────────────────────

-- REQ-037
create or replace function club_membership_requests()
returns table (
  id         uuid,
  club_id    uuid,
  club_name  text,
  full_name  text,
  whatsapp   text,
  status     membership_request_status,
  created_at timestamptz,
  decided_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select r.id, r.club_id, c.name, r.full_name, r.whatsapp, r.status, r.created_at, r.decided_at
    from membership_request r
    join club c on c.id = r.club_id
   where r.club_id = current_club_id()
     and r.status = 'pending'
   order by r.created_at, r.id;
$$;

-- ── Decision ────────────────────────────────────────────────────────────────

-- REQ-037
create or replace function approve_membership_request(p_request_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
declare
  c_decided         constant text := 'decided';
  c_already_decided constant text := 'already_decided';
  -- Mirror of `AuthRepository.emailFor`.
  c_username_domain constant text := 'clube.invalid';
  v_req    membership_request%rowtype;
  v_member uuid;
  v_user   uuid;
begin
  -- The lock keeps two simultaneous decisions from both going through.
  select * into v_req from membership_request where id = p_request_id for update;

  -- Does not reveal whether the request exists.
  if not found or v_req.club_id is distinct from current_club_id() then
    raise exception 'Este pedido não é do seu clube.' using errcode = '42501';
  end if;

  if v_req.status <> 'pending' then
    return c_already_decided;
  end if;

  -- REQ-037: first word is the first name, the rest is the last name.
  insert into member (club_id, first_name, last_name)
  values (
    v_req.club_id,
    split_part(v_req.full_name, ' ', 1),
    substr(v_req.full_name, position(' ' in v_req.full_name) + 1)
  )
  returning id into v_member;

  v_user := create_member_login(v_req.whatsapp || '@' || c_username_domain, v_req.password_hash);

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_req.club_id, v_member, v_user, v_req.whatsapp);

  update membership_request set status = 'approved', decided_at = now() where id = p_request_id;

  return c_decided;
end;
$$;

-- REQ-037
create or replace function reject_membership_request(p_request_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
declare
  c_decided         constant text := 'decided';
  c_already_decided constant text := 'already_decided';
  v_req membership_request%rowtype;
begin
  select * into v_req from membership_request where id = p_request_id for update;

  if not found or v_req.club_id is distinct from current_club_id() then
    raise exception 'Este pedido não é do seu clube.' using errcode = '42501';
  end if;

  if v_req.status <> 'pending' then
    return c_already_decided;
  end if;

  update membership_request set status = 'rejected', decided_at = now() where id = p_request_id;

  return c_decided;
end;
$$;

-- Supabase grants `execute` to `anon` by name: revoking from `public` is not enough.
revoke execute on function club_membership_requests() from public, anon, authenticated;
revoke execute on function approve_membership_request(uuid) from public, anon, authenticated;
revoke execute on function reject_membership_request(uuid) from public, anon, authenticated;
grant execute on function club_membership_requests() to authenticated;
grant execute on function approve_membership_request(uuid) to authenticated;
grant execute on function reject_membership_request(uuid) to authenticated;

notify pgrst, 'reload schema';
