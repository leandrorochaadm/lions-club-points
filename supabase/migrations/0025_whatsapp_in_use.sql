-- ============================================================================
-- 0025 — WhatsApp in use
--
-- **What this migration is for.** One access per WhatsApp: a membership request
-- is refused when its number already belongs to a login account (member or
-- board) or to another waiting request, in any club.
--
-- ── Public exception ────────────────────────────────────────────────────────
--
-- `anon` still executes `submit_membership_request` (see 0022). The refusal only
-- answers that the number is in use: no name, club or owner of the number goes
-- out. `whatsapp_in_use` itself is closed to every app role.
-- ============================================================================

-- REQ-012. `p_except_member` is the member whose own access does not count.
create or replace function whatsapp_in_use(p_whatsapp text, p_except_member uuid default null)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  with number as (
    select regexp_replace(p_whatsapp, '\D', '', 'g') as digits
  )
  select exists (
    select 1
      from auth.users u, number n
     -- 'clube.invalid' is the username domain: mirror of `AuthRepository.emailFor`.
     where u.email = n.digits || '@' || 'clube.invalid'
       and not exists (
         select 1 from member_access a
          where a.auth_user_id = u.id and a.member_id = p_except_member
       )
       and not exists (
         select 1 from club_access c
          where c.auth_user_id = u.id and c.member_id = p_except_member
       )
  ) or exists (
    select 1
      from membership_request r, number n
     where r.whatsapp = n.digits
       and r.status = 'pending'
  );
$$;

revoke execute on function whatsapp_in_use(text, uuid) from public, anon, authenticated;

create or replace function submit_membership_request(
  p_club_id   uuid,
  p_full_name text,
  p_whatsapp  text,
  p_password  text
)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
declare
  -- REQ-010. Duplicated on purpose in `PasswordPolicy.memberMinLength` (Dart):
  -- the database is the guard. Both count characters, not bytes.
  c_min_password_length constant int := 8;
  c_submitted           constant text := 'submitted';
  c_duplicate_name      constant text := 'duplicate_name';
  c_whatsapp_in_use     constant text := 'whatsapp_in_use';
  v_name     text;
  v_whatsapp text;
begin
  -- REQ-010
  if p_club_id is null or p_full_name is null or p_whatsapp is null or p_password is null then
    raise exception 'Preencha todos os dados do cadastro.' using errcode = '23514';
  end if;

  -- REQ-010: name and surname.
  v_name := regexp_replace(btrim(p_full_name), '\s+', ' ', 'g');
  if position(' ' in v_name) = 0 then
    raise exception 'Informe o nome e o sobrenome.' using errcode = '23514';
  end if;

  -- REQ-010: minimum password length, any character.
  if char_length(p_password) < c_min_password_length then
    raise exception 'A senha precisa ter pelo menos % caracteres.', c_min_password_length using errcode = '23514';
  end if;

  -- REQ-011: two simultaneous requests of the same name in the same club do not
  -- both pass.
  perform pg_advisory_xact_lock(hashtext('membership_request:' || p_club_id::text));

  -- REQ-011: members, active or not, and waiting requests of the chosen club.
  if exists (
    select 1 from member
     where club_id = p_club_id
       and comparable_name(first_name || ' ' || last_name) = comparable_name(v_name)
  ) or exists (
    select 1 from membership_request
     where club_id = p_club_id
       and status = 'pending'
       and comparable_name(full_name) = comparable_name(v_name)
  ) then
    return c_duplicate_name;
  end if;

  -- REQ-012: two simultaneous requests of the same number, even in different
  -- clubs, do not both pass. Fixed lock order: club first, then number.
  v_whatsapp := regexp_replace(p_whatsapp, '\D', '', 'g');
  perform pg_advisory_xact_lock(hashtext('whatsapp:' || v_whatsapp));

  -- REQ-012
  if whatsapp_in_use(v_whatsapp) then
    return c_whatsapp_in_use;
  end if;

  -- REQ-010: an unknown club fails on the foreign key.
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status)
  values (
    p_club_id,
    v_name,
    v_whatsapp,
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    'pending'
  );

  return c_submitted;
end;
$$;

revoke execute on function submit_membership_request(uuid, text, text, text) from public;
grant execute on function submit_membership_request(uuid, text, text, text) to anon, authenticated;

notify pgrst, 'reload schema';
