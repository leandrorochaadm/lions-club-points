-- ============================================================================
-- 0023 — Duplicate member name
--
-- **What this migration is for.** A membership request is refused when its name
-- is already used in the chosen club.
--
-- ── Public exception ────────────────────────────────────────────────────────
--
-- `anon` still executes `submit_membership_request` (see 0022). The refusal only
-- answers that the name is repeated: nobody's name, WhatsApp or club goes out.
-- ============================================================================

-- REQ-011. Duplicated on purpose in Member.comparableNameOf (Dart): keep both letter tables equal.
-- `translate` comes before `lower`, which keeps accented capitals with ctype C.
create or replace function comparable_name(p_name text)
returns text
language sql
immutable
set search_path = public
as $$
  select btrim(regexp_replace(
    lower(translate(
      p_name,
      'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑáàâãäéèêëíìîïóòôõöúùûüçñ',
      'AAAAAEEEEIIIIOOOOOUUUUCNaaaaaeeeeiiiiooooouuuucn'
    )),
    '\s+', ' ', 'g'
  ));
$$;

revoke execute on function comparable_name(text) from public, anon, authenticated;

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
  v_name text;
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

  -- REQ-010: an unknown club fails on the foreign key.
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status)
  values (
    p_club_id,
    v_name,
    regexp_replace(p_whatsapp, '\D', '', 'g'),
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    'pending'
  );

  return c_submitted;
end;
$$;

revoke execute on function submit_membership_request(uuid, text, text, text) from public;
grant execute on function submit_membership_request(uuid, text, text, text) to anon, authenticated;
