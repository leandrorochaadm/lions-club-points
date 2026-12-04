-- ============================================================================
-- 0033 — Access link replaces access
--
-- **What this migration is for.** A member who forgot the password or changed
-- the number redeems a new access link: `redeem_access_link` changes the number
-- and the password of the account the member already has, instead of trying to
-- create a second one.
--
-- Public exception: unchanged from 0029 (same function, same grants)
-- ============================================================================

-- REQ-015, REQ-016, REQ-048
create or replace function redeem_access_link(p_token text, p_whatsapp text, p_password text)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
declare
  c_redeemed        constant text := 'redeemed';
  c_link_not_valid  constant text := 'link_not_valid';
  c_whatsapp_in_use constant text := 'whatsapp_in_use';
  -- REQ-010. Mirror of `PasswordPolicy.memberMinLength` (Dart): the database is
  -- the guard.
  c_min_password_length constant int := 8;
  -- Mirror of `AuthRepository.emailFor`.
  c_username_domain constant text := 'clube.invalid';
  c_hash_algorithm  constant text := 'sha256';
  -- REQ-048. Mirror of `AccessLink.validity` (Dart): the database is the guard.
  c_link_validity   constant interval := interval '24 hours';
  v_whatsapp text;
  v_link     access_link%rowtype;
  v_access   member_access%rowtype;
  v_email    text;
  v_user     uuid;
begin
  -- REQ-010
  if p_token is null or p_whatsapp is null or p_password is null then
    raise exception 'Preencha todos os dados.' using errcode = '23514';
  end if;

  -- REQ-010: minimum password length, any character.
  if char_length(p_password) < c_min_password_length then
    raise exception 'A senha precisa ter pelo menos % caracteres.', c_min_password_length using errcode = '23514';
  end if;

  -- REQ-010: area code and number.
  v_whatsapp := regexp_replace(p_whatsapp, '\D', '', 'g');
  if v_whatsapp !~ '^[0-9]{10,11}$' then
    raise exception 'Confira o WhatsApp.' using errcode = '23514';
  end if;

  -- The row lock makes a simultaneous redemption of the same token wait and
  -- then see the link as used.
  select * into v_link
    from access_link l
   where l.token_hash = encode(extensions.digest(p_token, c_hash_algorithm), 'hex')
     for update;

  -- REQ-015, REQ-048: does not tell apart unknown, used, canceled and expired
  -- links.
  if not found or v_link.used_at is not null or v_link.revoked_at is not null
     or now() >= v_link.created_at + c_link_validity then
    return c_link_not_valid;
  end if;

  -- REQ-012: same lock as the membership request.
  perform pg_advisory_xact_lock(hashtext('whatsapp:' || v_whatsapp));

  -- REQ-012: the member's own access does not count.
  if whatsapp_in_use(v_whatsapp, v_link.member_id) then
    return c_whatsapp_in_use;
  end if;

  v_email := v_whatsapp || '@' || c_username_domain;

  select * into v_access
    from member_access a
   where a.member_id = v_link.member_id
     for update;

  if found then
    -- REQ-016: same account and same row, so the old number and password stop
    -- working and the member keeps the points.
    update auth.users
       set email = v_email,
           encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')),
           updated_at = now()
     where id = v_access.auth_user_id;

    -- REQ-016: Supabase Auth keeps a copy of the address in the identity.
    update auth.identities
       set identity_data = identity_data || jsonb_build_object('email', v_email),
           updated_at = now()
     where user_id = v_access.auth_user_id
       and provider = 'email';

    update member_access
       set whatsapp = v_whatsapp, updated_at = now()
     where id = v_access.id;
  else
    -- REQ-015, REQ-016: first access to the member of the link, so the points
    -- stay.
    v_user := create_member_login(v_email, extensions.crypt(p_password, extensions.gen_salt('bf')));

    insert into member_access (club_id, member_id, auth_user_id, whatsapp)
    values (v_link.club_id, v_link.member_id, v_user, v_whatsapp);
  end if;

  update access_link
     set used_at = now(), used_whatsapp = v_whatsapp
   where id = v_link.id;

  return c_redeemed;
end;
$$;

revoke execute on function redeem_access_link(text, text, text) from public;
grant execute on function redeem_access_link(text, text, text) to anon, authenticated;

notify pgrst, 'reload schema';
