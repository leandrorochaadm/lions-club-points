-- ============================================================================
-- 0074 — Demo account on the Modelo club
--
-- **What this migration is for.** The sign-in screen has a "Entrar na
-- demonstração" button that signs in, with a public login and password, as the
-- secretary of the fictitious Modelo club (`modelo-7k2m`, from `seed.sql`).
--
-- Since the password is public, the server protects two things:
--
-- 1. **The accounts of the demo club officers** (the club where the demo
--    account is an officer). Nobody changes their password
--    or e-mail, nor deletes them or their club access — not the visitor through
--    the app, nor through the API. Otherwise one visitor locks the others out,
--    or uses `reset_club_access` to take over the president account.
-- 2. **The data.** `reset_demo_club()` deletes the club and seeds it again,
--    every night (schedule in `supabase/schedules/demo_reset.sql`, applied by
--    hand, because it needs `pg_cron`). The officer accounts are linked back to
--    the new club; the member accounts created by visitors are deleted.
--
-- The guards step aside only while the reset runs, marked by the transaction
-- setting `app.demo_reset`.
--
-- Public on purpose, and duplicated in `lib/features/auth/data/demo_account.dart`:
-- the login `69900000000` and the password `demonstracao`.
-- ============================================================================

-- ── Constants ───────────────────────────────────────────────────────────────

create or replace function demo_club_slug()
returns text
language sql
immutable
as $$ select 'modelo-7k2m' $$;

create or replace function demo_login_email()
returns text
language sql
immutable
as $$ select '69900000000@clube.invalid' $$;

create or replace function demo_reset_running()
returns boolean
language sql
stable
as $$ select coalesce(current_setting('app.demo_reset', true), '') = 'on' $$;

-- The club where the demo account is an officer, or null. The guards follow
-- the account, not the slug: without it (as in the test database, where the
-- Modelo club is the RLS test club) nothing is guarded.
--
-- `security definer`: called from the `auth.users` trigger, which runs as the
-- auth service, and `club_access` is under RLS.
create or replace function demo_club_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select ca.club_id
    from club_access ca
    join auth.users u on u.id = ca.auth_user_id
   where u.email = demo_login_email();
$$;

create or replace function is_demo_officer(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from club_access ca where ca.auth_user_id = p_user and ca.club_id = demo_club_id()
  );
$$;

-- ── Guards ──────────────────────────────────────────────────────────────────

create or replace function guard_demo_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if demo_reset_running() or not is_demo_officer(old.id) then
    return case when tg_op = 'DELETE' then old else new end;
  end if;

  if tg_op = 'DELETE'
     or new.encrypted_password is distinct from old.encrypted_password
     or new.email is distinct from old.email then
    raise exception 'Na demonstração não dá para mudar este acesso.'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

create or replace trigger auth_users_demo_guard
  before update or delete on auth.users
  for each row execute function guard_demo_auth_user();

create or replace function guard_demo_club_access()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not demo_reset_running() and old.club_id = demo_club_id() then
    raise exception 'Na demonstração não dá para mudar este acesso.'
      using errcode = '42501';
  end if;

  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create or replace trigger club_access_demo_guard
  before update or delete on club_access
  for each row execute function guard_demo_club_access();

-- ── No audit trail for the reset ────────────────────────────────────────────
--
-- The reset deletes and seeds thousands of rows of a fictitious club every
-- night. Same body as in `0003`, plus the early return.

create or replace function write_audit_log()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_before jsonb := case when tg_op = 'INSERT' then null else to_jsonb(old) end;
  v_after  jsonb := case when tg_op = 'DELETE' then null else to_jsonb(new) end;
  v_row    jsonb := coalesce(v_after, v_before);
begin
  if demo_reset_running() then
    return null;
  end if;

  insert into audit_log (club_id, entity, entity_id, action, before, after, actor)
  values (
    -- A tabela `club` é o próprio clube; as demais carregam `club_id`.
    case when tg_table_name = 'club'
         then (v_row ->> 'id')::uuid
         else (v_row ->> 'club_id')::uuid end,
    tg_table_name,
    (v_row ->> 'id')::uuid,
    lower(tg_op),
    v_before,
    v_after,
    auth.uid()
  );
  return null;
end;
$$;

create or replace function write_year_status_audit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row jsonb := coalesce(to_jsonb(new), to_jsonb(old));
begin
  if demo_reset_running() then
    return null;
  end if;

  insert into audit_log (club_id, entity, entity_id, action, before, after, actor)
  values (
    (v_row ->> 'club_id')::uuid,
    'lions_year_status',
    null,
    lower(tg_op),
    case when tg_op = 'INSERT' then null else to_jsonb(old) end,
    case when tg_op = 'DELETE' then null else to_jsonb(new) end,
    auth.uid()
  );
  return null;
end;
$$;

-- ── The demo club data ──────────────────────────────────────────────────────
--
-- Moved from `seed.sql` without changes, so the seed and the nightly reset
-- create the same club. `p_club_id` keeps the id across resets.

create or replace function seed_demo_club(p_club_id uuid default gen_random_uuid())
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_club_a   uuid;
  v_year     int := lions_year(current_date);
  v_start    date;
  v_type_id  uuid;
  v_activity uuid;
  v_member   uuid;
  v_solo     uuid;
  v_cause    uuid;
  v_pass     int;
  v_date     date;
  v_name     text;
  v_names    text[] := array[
    'Ana Costa', 'Carlos Souza', 'João Pereira', 'Maria Silva', 'Pedro Lima',
    'Beatriz Almeida', 'Rafael Moreira', 'Luciana Barros', 'Marcos Antunes',
    'Fernanda Rocha', 'Paulo Cardoso', 'Juliana Ferraz', 'Antônio Nogueira',
    'Cláudia Menezes', 'Roberto Dias', 'Sandra Bittencourt', 'Eduardo Ramos',
    'Patrícia Xavier', 'Gilberto Fontes', 'Vera Lúcia Prado', 'Sérgio Camargo',
    'Helena Tavares', 'Ricardo Peixoto', 'Mônica Vasconcelos', 'André Bulhões',
    'Cristina Amaral', 'Fábio Queiroz', 'Regina Sampaio', 'Otávio Bandeira',
    'Simone Rezende', 'Leonardo Pacheco', 'Tereza Galvão', 'Nelson Bastos',
    'Adriana Coutinho', 'Wilson Marques', 'Elaine Cavalcanti', 'Murilo Serpa',
    'Rosângela Pinto', 'Jorge Bezerra', 'Lúcia Helena Braga', 'Alberto Siqueira',
    'Denise Falcão', 'Renato Aguiar', 'Isabel Monteiro', 'Vicente Duarte',
    'Marta Guimarães', 'Osvaldo Teixeira', 'Silvia Andrade', 'Hélio Rabelo',
    'Zuleica Andrade'
  ];
  v_activity_names text[] := array[
    'Reunião ordinária', 'Reunião ordinária', 'Campanha do agasalho',
    'Jantar beneficente', 'Reunião ordinária', 'Campanha do brinquedo',
    'Reunião ordinária', 'Visita do governador', 'Reunião ordinária',
    'Mutirão de doação de sangue'
  ];
  v_full text;
begin
  -- Nome, cidade e CNPJ fictícios: nada aqui colide com o cadastro real.
  insert into club (
    id, name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    p_club_id, 'Modelo', 'Cidade Exemplo', 'RO', 'A', 'LD-4',
    '11222333000181', 'Rua das Acácias, 100, Centro',
    'Maria Silva', '69999990001', 'Carlos Souza', '69999990002',
    demo_club_slug()
  ) returning id into v_club_a;

  -- ── Associados ───────────────────────────────────────────────────────────
  foreach v_full in array v_names loop
    insert into member (club_id, first_name, last_name)
    values (
      v_club_a,
      split_part(v_full, ' ', 1),
      substr(v_full, length(split_part(v_full, ' ', 1)) + 2)
    );
  end loop;

  -- Um associado que saiu do clube: continua com histórico e extrato, fora do
  -- ranking.
  update member set active = false
   where club_id = v_club_a and first_name = 'Pedro' and last_name = 'Lima';

  -- ── Mais tipos de participação ───────────────────────────────────────────
  -- Os dez primeiros já vêm com o clube, por gatilho. Nenhum destes repete nome
  -- do padrão: `activity_type` tem `unique (club_id, name)`.
  insert into activity_type (club_id, name, description, default_points) values
    (v_club_a, 'Participar de comissão',
     'Integrar comissão de trabalho do clube durante o ano.', 15),
    (v_club_a, 'Doação', 'Doação de bem ou valor a uma campanha do clube.', 10);

  -- ── Dois anos leonísticos ────────────────────────────────────────────────
  -- O ano anterior entra completo **e encerrado**: é o que permite ver o filtro
  -- de anos com duas opções, a faixa de resultado oficial e a escrita travada.
  foreach v_pass in array array[v_year - 1, v_year] loop
    v_start := make_date(v_pass, 7, 1);

    -- Diretoria do ano. O par muda de um ano para o outro.
    insert into term (club_id, lions_year, role, member_id)
    select v_club_a, v_pass, 'president', id
      from member
     where club_id = v_club_a
       and first_name = case when v_pass = v_year then 'Maria' else 'Paulo' end;
    insert into term (club_id, lions_year, role, member_id)
    select v_club_a, v_pass, 'secretary', id
      from member
     where club_id = v_club_a
       and first_name = case when v_pass = v_year then 'Carlos' else 'Helena' end;

    -- Uma participação a cada duas semanas, até o fim do ano ou até hoje.
    for i in 0..25 loop
      v_date := v_start + (i * 14);
      exit when v_date > current_date or v_date > make_date(v_pass + 1, 6, 30);

      v_name := v_activity_names[(i % array_length(v_activity_names, 1)) + 1];

      -- Os nomes aqui têm de existir no catálogo padrão: `activity_type_id` é
      -- `not null`.
      select id into v_type_id
        from activity_type
       where club_id = v_club_a
         and name = case
               when v_name = 'Reunião ordinária' then 'Reunião ordinária'
               when v_name like 'Campanha%' then 'Campanha comunitária'
               else 'Evento do clube'
             end;

      insert into activity (club_id, activity_type_id, name, date, points)
      values (
        v_club_a, v_type_id, v_name, v_date,
        (select default_points from activity_type where id = v_type_id)
      )
      returning id into v_activity;

      -- Presença variando de associado para associado, para o ranking ter
      -- empates, zerados e uma cauda longa — como no clube real.
      insert into attendance (club_id, activity_id, member_id)
      select v_club_a, v_activity, m.id
        from (
          select id, row_number() over (order by first_name, last_name) as n
            from member where club_id = v_club_a and active
        ) m
       where (m.n + i) % 4 <> 0        -- a maioria presente
         and m.n <= 42;                -- os últimos oito nunca participam
    end loop;

    -- ── Participações de um só associado ───────────────────────────────────
    select id into v_solo
      from activity_type
     where club_id = v_club_a and name = 'Trazer associado novo';
    select id into v_member
      from member where club_id = v_club_a and first_name = 'Ana';

    -- `least(..., current_date)`: participação com data futura não é estado que
    -- o clube produza.
    insert into activity (club_id, activity_type_id, name, date, points, note)
    values (v_club_a, v_solo, 'Trazer associado novo',
            least(v_start + 60, current_date), 20,
            'trouxe o João Pereira')
    returning id into v_activity;

    insert into attendance (club_id, activity_id, member_id)
    values (v_club_a, v_activity, v_member);

    -- Participação de grupo pequeno, **com causa global**: cinco associados na
    -- mesma comissão.
    select id into v_solo
      from activity_type
     where club_id = v_club_a and name = 'Participar de comissão';
    select id into v_cause from global_cause where name = 'Fome';

    insert into activity (
      club_id, activity_type_id, name, date, points, note, global_cause_id
    ) values (
      v_club_a, v_solo, 'Comissão da campanha do agasalho',
      least(v_start + 20, current_date), 15, 'comissão da campanha', v_cause
    )
    returning id into v_activity;

    insert into attendance (club_id, activity_id, member_id)
    select v_club_a, v_activity, m.id
      from (
        select id from member
         where club_id = v_club_a and active
         order by first_name limit 5
      ) m;
  end loop;

  -- ── Causa global nas campanhas ───────────────────────────────────────────
  -- Nem toda participação tem causa: a tela tem de ficar boa com e sem ela.
  select id into v_cause from global_cause where name = 'Socorro em Catástrofes';
  update activity set global_cause_id = v_cause
   where club_id = v_club_a and name = 'Campanha do agasalho';

  select id into v_cause from global_cause where name = 'Juventude';
  update activity set global_cause_id = v_cause
   where club_id = v_club_a and name = 'Campanha do brinquedo';

  select id into v_cause from global_cause where name = 'Esforços Humanitários';
  update activity set global_cause_id = v_cause
   where club_id = v_club_a and name = 'Mutirão de doação de sangue';

  -- Uma participação cancelada: continua no histórico, não conta para ninguém.
  update activity
     set canceled_at = now()
   where id = (
     select id from activity
      where club_id = v_club_a and name = 'Jantar beneficente'
      order by date desc limit 1
   );

  -- ── O ano anterior fica encerrado ────────────────────────────────────────
  -- Precisa vir **depois** das participações: o gatilho que trava a escrita em
  -- ano encerrado recusaria tudo o que veio acima.
  insert into lions_year_status (club_id, lions_year, closed_at)
  values (v_club_a, v_year - 1, make_date(v_year, 6, 30) + interval '20 hours');

  return v_club_a;
end;
$$;

-- ── The demo account ────────────────────────────────────────────────────────
--
-- Public password, the one the app sends. Clears the initial password mark, so
-- the visitor is not sent to the change password screen, and the officer notice
-- mark, so each visitor sees the notice. Assumes `app.demo_reset` is on.

create or replace function restore_demo_account()
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  c_demo_password constant text := 'demonstracao';
begin
  update auth.users u
     set encrypted_password = extensions.crypt(c_demo_password, extensions.gen_salt('bf', 10)),
         raw_user_meta_data = (coalesce(u.raw_user_meta_data, '{}'::jsonb) - 'aviso_dirigente_lido')
                              || '{"senha_inicial": false}'::jsonb,
         updated_at = now()
   where u.email = demo_login_email();
end;
$$;

-- ── Nightly reset ───────────────────────────────────────────────────────────

create or replace function reset_demo_club()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_club     uuid;
  v_year     int := lions_year(current_date);
  v_officers jsonb;
  v_members  uuid[];
begin
  perform set_config('app.demo_reset', 'on', true);

  select c.id into v_club from club c where c.slug = demo_club_slug() for update;
  if not found then
    perform set_config('app.demo_reset', 'off', true);
    return;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('role', ca.role, 'user_id', ca.auth_user_id)), '[]'::jsonb)
    into v_officers
    from club_access ca where ca.club_id = v_club;
  select coalesce(array_agg(ma.auth_user_id), '{}')
    into v_members
    from member_access ma where ma.club_id = v_club;

  -- The closed year first: `assert_year_open` would refuse the cascade delete
  -- (same order as `cleanup_seed.sql`). The access goes before the members,
  -- which it references with `on delete restrict`.
  delete from lions_year_status s where s.club_id = v_club;
  delete from club_access ca where ca.club_id = v_club;
  delete from club c where c.id = v_club;
  -- Member accounts created by visitors, after the club: attendances keep
  -- `created_by` without cascade.
  delete from auth.users u where u.id = any (v_members);
  -- Fictitious club: its history is only what visitors did during the day.
  delete from audit_log a where a.club_id = v_club;

  perform seed_demo_club(v_club);

  insert into club_access (club_id, role, member_id, auth_user_id)
  select v_club, o.role, t.member_id, o.user_id
    from jsonb_to_recordset(v_officers) as o(role club_role, user_id uuid)
    join term t on t.club_id = v_club and t.lions_year = v_year and t.role = o.role;

  perform restore_demo_account();

  perform set_config('app.demo_reset', 'off', true);
end;
$$;

-- Only the database owner (and `pg_cron`, which runs as it) calls these.
revoke execute on function seed_demo_club(uuid) from public, anon, authenticated;
revoke execute on function restore_demo_account() from public, anon, authenticated;
revoke execute on function reset_demo_club() from public, anon, authenticated;
revoke execute on function is_demo_officer(uuid) from public, anon, authenticated;
revoke execute on function demo_club_id() from public, anon, authenticated;
revoke execute on function guard_demo_auth_user() from public, anon, authenticated;
revoke execute on function guard_demo_club_access() from public, anon, authenticated;

-- Sets the public password on the demo account, when it exists (in the hosted
-- project, the Modelo secretary).
do $$
begin
  perform set_config('app.demo_reset', 'on', true);
  perform restore_demo_account();
  perform set_config('app.demo_reset', 'off', true);
end;
$$;

notify pgrst, 'reload schema';
