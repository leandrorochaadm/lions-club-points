-- ============================================================================
-- 0005 — Row Level Security
--
-- **O isolamento entre clubes é isto aqui, não o filtro do app.** O `where
-- club_id = ...` no Dart é conveniência de consulta; a garantia é esta
-- política. Colocar a segurança só na camada do app deixaria a porta aberta ao
-- acesso direto à API.
--
-- Visitante anônimo **não enxerga tabela alguma**. A leitura pública do ranking
-- sai pelas funções `public_*` de 0004, que exigem o slug — é o que mantém o
-- slug não-enumerável.
-- ============================================================================

-- ── Quem é quem ─────────────────────────────────────────────────────────────

-- Clube da sessão, resolvido pelo vínculo do usuário.
--
-- `security definer` porque a própria consulta a `club_access` está sob RLS —
-- sem isso, a política se consultaria em recursão.
create or replace function current_club_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select ca.club_id from club_access ca where ca.auth_user_id = auth.uid();
$$;

-- Existe para a política de bootstrap de `club_access` poder consultar
-- `club_access` sem se chamar de volta: uma subconsulta à própria tabela dentro
-- da política dela entra em recursão de RLS.
create or replace function club_has_any_access(p_club_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from club_access ca where ca.club_id = p_club_id);
$$;

create or replace function is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from platform_admin p where p.user_id = auth.uid());
$$;

-- ── Habilitar RLS em tudo ───────────────────────────────────────────────────

alter table club              enable row level security;
alter table member            enable row level security;
alter table club_access       enable row level security;
alter table term              enable row level security;
alter table activity_type     enable row level security;
alter table activity          enable row level security;
alter table attendance        enable row level security;
alter table global_cause      enable row level security;
alter table lions_year_status enable row level security;
alter table platform_admin    enable row level security;
alter table audit_log         enable row level security;

-- ── Clube ───────────────────────────────────────────────────────────────────

drop policy if exists club_read on club;
create policy club_read on club
  for select to authenticated
  using (id = current_club_id() or is_platform_admin());

-- Cadastro sem aprovação: qualquer conta autenticada cria o seu clube. O
-- vínculo de acesso é criado logo em seguida, na mesma transação do app.
drop policy if exists club_create on club;
create policy club_create on club
  for insert to authenticated
  with check (true);

drop policy if exists club_update on club;
create policy club_update on club
  for update to authenticated
  using (id = current_club_id() or is_platform_admin())
  with check (id = current_club_id() or is_platform_admin());

-- ── Tabelas do clube ────────────────────────────────────────────────────────
--
-- Mesma política para todas: a sessão só alcança o próprio clube. É o `club_id`
-- presente em toda tabela filha que permite escrevê-la de forma uniforme.

drop policy if exists member_all on member;
create policy member_all on member
  for all to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id());

drop policy if exists activity_type_all on activity_type;
create policy activity_type_all on activity_type
  for all to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id());

drop policy if exists activity_all on activity;
create policy activity_all on activity
  for all to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id());

drop policy if exists attendance_all on attendance;
create policy attendance_all on attendance
  for all to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id());

drop policy if exists term_all on term;
create policy term_all on term
  for all to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id());

-- ── Causas globais do Lions ─────────────────────────────────────────────────
--
-- A única tabela do schema **sem `club_id`**, e por isso a única cujas
-- políticas não seguem o molde de cima. A lista é do Lions Internacional, não
-- de um clube: nenhum clube acrescenta, renomeia ou arquiva causa.
--
-- Leitura para todos, **inclusive anônimo**: a tabela de pontos pública e o
-- extrato público citam a causa, e são alcançados sem login.
drop policy if exists global_cause_read on global_cause;
create policy global_cause_read on global_cause
  for select to anon, authenticated using (true);

-- Escrita só do administrador da plataforma, direto no banco — não há tela.
drop policy if exists global_cause_write on global_cause;
create policy global_cause_write on global_cause
  for all to authenticated
  using (is_platform_admin()) with check (is_platform_admin());

-- ── Estado do ano ───────────────────────────────────────────────────────────

-- O clube encerra o ano; **só o administrador reabre**. A cláusula de update
-- do clube exige que o ano continue encerrado — reabrir daqui é impossível.
drop policy if exists year_status_read on lions_year_status;
create policy year_status_read on lions_year_status
  for select to authenticated
  using (club_id = current_club_id() or is_platform_admin());

drop policy if exists year_status_close on lions_year_status;
create policy year_status_close on lions_year_status
  for insert to authenticated
  with check (club_id = current_club_id() and closed_at is not null);

drop policy if exists year_status_club_update on lions_year_status;
create policy year_status_club_update on lions_year_status
  for update to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id() and closed_at is not null);

drop policy if exists year_status_admin on lions_year_status;
create policy year_status_admin on lions_year_status
  for all to authenticated
  using (is_platform_admin())
  with check (is_platform_admin());

-- ── Acesso ──────────────────────────────────────────────────────────────────

-- As duas pessoas do clube administram o acesso uma da outra: consequência
-- aceita da autonomia do clube, controlada pelo histórico e não pelo bloqueio.
-- O administrador da plataforma entra aqui para devolver o acesso quando as
-- duas o perdem.
drop policy if exists club_access_read on club_access;
create policy club_access_read on club_access
  for select to authenticated
  using (club_id = current_club_id() or is_platform_admin());

drop policy if exists club_access_write on club_access;
create policy club_access_write on club_access
  for all to authenticated
  using (club_id = current_club_id() or is_platform_admin())
  with check (club_id = current_club_id() or is_platform_admin());

-- Primeiro acesso do clube recém-criado: ainda não existe vínculo, então
-- `current_club_id()` é nulo. A concessão é permitida quando quem cria é o
-- próprio dono da conta e o clube ainda não tem ninguém.
drop policy if exists club_access_bootstrap on club_access;
create policy club_access_bootstrap on club_access
  for insert to authenticated
  with check (
    auth_user_id = auth.uid()
    and not club_has_any_access(club_id)
  );

-- ── Administração da plataforma ─────────────────────────────────────────────

drop policy if exists platform_admin_read on platform_admin;
create policy platform_admin_read on platform_admin
  for select to authenticated
  using (is_platform_admin());

-- ── Histórico ───────────────────────────────────────────────────────────────

-- Leitura pelo clube e pelo administrador. Ninguém escreve: o histórico é
-- alimentado só pelos gatilhos, que rodam como dono da tabela.
drop policy if exists audit_log_read on audit_log;
create policy audit_log_read on audit_log
  for select to authenticated
  using (club_id = current_club_id() or is_platform_admin());

-- ── Execução de funções ─────────────────────────────────────────────────────
--
-- Por padrão o Postgres concede EXECUTE a PUBLIC. Sem revogar, o visitante
-- anônimo poderia chamar `club_ranking(club_id, ano)` direto, contornando a
-- exigência do slug.

revoke execute on all functions in schema public from public, anon, authenticated;

-- Leitura pública: exige o slug, recusa clube bloqueado.
grant execute on function public_club(text)                       to anon, authenticated;
grant execute on function public_ranking(text, int)               to anon, authenticated;
grant execute on function public_years(text)                      to anon, authenticated;
grant execute on function public_points_table(text)               to anon, authenticated;
grant execute on function public_year_status(text, int)           to anon, authenticated;
grant execute on function public_statement(text, int, uuid)       to anon, authenticated;
grant execute on function public_statement_header(text, int, uuid) to anon, authenticated;

-- Cálculo interno: só para quem tem sessão, e ainda sujeito à RLS das tabelas.
grant execute on function club_ranking(uuid, int)     to authenticated;
grant execute on function member_statement(uuid, int) to authenticated;
grant execute on function club_years(uuid)            to authenticated;
grant execute on function member_full_name(member)    to authenticated;
grant execute on function lions_year(date)            to anon, authenticated;
grant execute on function current_club_id()           to authenticated;
grant execute on function club_has_any_access(uuid)   to authenticated;
grant execute on function is_platform_admin()         to authenticated;
