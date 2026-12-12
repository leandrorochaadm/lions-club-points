-- ============================================================================
-- Demo account guards and nightly reset (migration 0074)
--
-- Runs after `seed.sql`, in one transaction rolled back at the end.
-- ============================================================================

begin;

do $$
declare
  v_club      uuid := (select id from club where slug = demo_club_slug());
  v_carlos    uuid := (select id from member where club_id = v_club and first_name = 'Carlos');
  v_maria     uuid := (select id from member where club_id = v_club and first_name = 'Maria');
  v_ana       uuid := (select id from member where club_id = v_club and first_name = 'Ana');
  v_demo      uuid := gen_random_uuid();
  v_president uuid := gen_random_uuid();
  v_visitor   uuid := gen_random_uuid();
  v_other     uuid := gen_random_uuid();
begin
  insert into auth.users (id, email, encrypted_password, raw_user_meta_data) values
    (v_demo, demo_login_email(), 'old', '{"senha_inicial": true, "aviso_dirigente_lido": true}'),
    (v_president, '69999990001@clube.invalid', 'old', '{}'),
    (v_visitor, '69988887777@clube.invalid', 'old', '{}'),
    (v_other, '69911112222@clube.invalid', 'old', '{}');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club, 'secretary', v_carlos, v_demo),
    (v_club, 'president', v_maria, v_president);
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club, v_ana, v_visitor, '69988887777');

  perform set_config('test.club', v_club::text, true);
  perform set_config('test.demo', v_demo::text, true);
  perform set_config('test.president', v_president::text, true);
  perform set_config('test.visitor', v_visitor::text, true);
  perform set_config('test.other', v_other::text, true);
end
$$;

-- ── Guards ──────────────────────────────────────────────────────────────────

do $$
declare
  v_demo      uuid := current_setting('test.demo')::uuid;
  v_president uuid := current_setting('test.president')::uuid;
  v_club      uuid := current_setting('test.club')::uuid;
begin
  begin
    update auth.users set encrypted_password = 'new' where id = v_demo;
    raise exception 'FALHOU: the demo account password was changed';
  exception when insufficient_privilege then null;
  end;

  begin
    update auth.users set email = 'x@clube.invalid' where id = v_president;
    raise exception 'FALHOU: the demo club president e-mail was changed';
  exception when insufficient_privilege then null;
  end;

  begin
    delete from auth.users where id = v_demo;
    raise exception 'FALHOU: the demo account was deleted';
  exception when insufficient_privilege then null;
  end;

  begin
    delete from club_access where club_id = v_club;
    raise exception 'FALHOU: the demo club access was deleted';
  exception when insufficient_privilege then null;
  end;

  -- Signing in (or the officer notice) still writes the account.
  update auth.users set raw_user_meta_data = '{"aviso_dirigente_lido": true}', last_sign_in_at = now()
   where id = v_demo;

  -- Accounts outside the demo club keep working.
  update auth.users set encrypted_password = 'new' where id = current_setting('test.other')::uuid;
end
$$;

do $$
begin
  if has_function_privilege('authenticated', 'reset_demo_club()', 'execute')
     or has_function_privilege('anon', 'reset_demo_club()', 'execute')
     or has_function_privilege('authenticated', 'seed_demo_club(uuid)', 'execute')
     or has_function_privilege('authenticated', 'restore_demo_account()', 'execute') then
    raise exception 'FALHOU: an app role may run the demo reset';
  end if;
end
$$;

-- ── Reset ───────────────────────────────────────────────────────────────────

do $$
declare
  v_club uuid := current_setting('test.club')::uuid;
begin
  -- What visitors do during the day.
  update club set name = 'Mudado' where id = v_club;
  insert into member (club_id, first_name, last_name) values (v_club, 'Visitante', 'Teste');

  perform reset_demo_club();
end
$$;

do $$
declare
  v_club      uuid := current_setting('test.club')::uuid;
  v_demo      uuid := current_setting('test.demo')::uuid;
  v_president uuid := current_setting('test.president')::uuid;
  v_year      int := lions_year(current_date);
  n           int;
begin
  if demo_reset_running() then
    raise exception 'FALHOU: the reset left the guards off';
  end if;

  if (select name from club where id = v_club and slug = demo_club_slug()) is distinct from 'Modelo' then
    raise exception 'FALHOU: the demo club was not seeded again with the same id';
  end if;

  select count(*) into n from member where club_id = v_club;
  if n <> 50 then
    raise exception 'FALHOU: the demo club has % members after the reset', n;
  end if;

  if not exists (
    select 1 from club_access ca join term t
        on t.club_id = ca.club_id and t.lions_year = v_year and t.role = ca.role and t.member_id = ca.member_id
     where ca.club_id = v_club and ca.auth_user_id = v_demo and ca.role = 'secretary'
  ) or not exists (
    select 1 from club_access ca
     where ca.club_id = v_club and ca.auth_user_id = v_president and ca.role = 'president'
  ) then
    raise exception 'FALHOU: the officers were not linked back to the demo club';
  end if;

  if exists (select 1 from auth.users where id = current_setting('test.visitor')::uuid) then
    raise exception 'FALHOU: the visitor member account survived the reset';
  end if;

  if not exists (
    select 1 from auth.users u
     where u.id = v_demo
       and u.encrypted_password = extensions.crypt('demonstracao', u.encrypted_password)
       and u.raw_user_meta_data ->> 'senha_inicial' = 'false'
       and not (u.raw_user_meta_data ? 'aviso_dirigente_lido')
  ) then
    raise exception 'FALHOU: the demo account was not restored';
  end if;

  if exists (select 1 from audit_log where club_id = v_club) then
    raise exception 'FALHOU: the reset left audit rows for the demo club';
  end if;

  -- Guards are back on.
  begin
    update auth.users set encrypted_password = 'new' where id = v_demo;
    raise exception 'FALHOU: the guard is off after the reset';
  exception when insufficient_privilege then null;
  end;

  -- The other club is untouched.
  if not exists (select 1 from club where slug = 'vizinho-3p9x') then
    raise exception 'FALHOU: the reset touched the other club';
  end if;
end
$$;

rollback;

\echo 'Demonstração: todos os casos passaram.'
