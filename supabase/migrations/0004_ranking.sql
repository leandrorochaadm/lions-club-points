-- ============================================================================
-- 0004 — Ranking e extrato
--
-- O cálculo mora no banco para não se espalhar pelo app, e é a mesma fonte
-- para o ranking logado, o ranking público, o extrato e a exportação.
-- ============================================================================

-- ── Ranking do clube num ano leonístico ─────────────────────────────────────
--
-- Regras aplicadas aqui, todas exigidas pelos requisitos:
--   · soma presenças em atividades **não canceladas** e lançamentos avulsos;
--   · participação = cada presença **ou** lançamento avulso (é o desempate);
--   · mostra todas as posições, inclusive quem tem zero, sem corte;
--   · exclui quem saiu do clube (`active = false`);
--   · exclui quem ocupa presidência ou secretaria **no ano consultado** — pelo
--     acesso vivo, no ano em andamento; pelo mandato congelado, nos anteriores
--     (ver o CTE `directors` abaixo, que é onde essa distinção mora);
--   · empate compartilha posição (1º, 1º, 3º): `rank()`, nunca `row_number()`.
--
-- O empate é em pontos **e** participações; o nome só ordena a exibição, e
-- existe para a listagem ser idêntica entre carregamentos.
create or replace function club_ranking(p_club_id uuid, p_year int)
returns table (
  member_id       uuid,
  full_name       text,
  points          int,
  participations  int,
  -- `rank_position`, e não `position`: `position` é palavra reservada no
  -- Postgres (a função `position(x in y)`), e usá-la exigiria aspas duplas em
  -- todo lugar que tocasse a coluna.
  rank_position   int
)
language sql
stable
as $$
  with directors as (
    -- **Ano em andamento: quem tem acesso agora.** Ler só `term` era um
    -- defeito, e ele acordava todo 1º de julho: a linha de `term` nasce apenas
    -- quando `club_access` muda (`register_term_for_access`, em `0002`), e na
    -- virada do ano leonístico nada muda — diretoria que continua a mesma não
    -- gera escrita nenhuma. Sem linha para o ano novo, o `not exists` não
    -- excluía ninguém, e presidente e secretário entravam no ranking. Pior: o
    -- extrato público é portoado pela presença no ranking (`public_statement`,
    -- mais abaixo), então o extrato do presidente ficava **legível por qualquer
    -- visitante anônimo** com o link. Ler o acesso vivo fecha os dois sem
    -- depender de um gatilho de calendário, que o Postgres não tem.
    select ca.member_id
      from club_access ca
     where ca.club_id = p_club_id
       and p_year = lions_year(current_date)
    union
    -- **Anos anteriores: o mandato congelado daquele ano.** Trocar a diretoria
    -- hoje não pode mexer num ranking já apurado e premiado — é a razão de
    -- `term` guardar o cargo por ano, em vez de ser um campo do associado. Para
    -- `p_year` passado a condição do ramo de cima é falsa, ele devolve zero
    -- linhas, e o ranking antigo sai exclusivamente de `term`.
    select t.member_id
      from term t
     where t.club_id = p_club_id
       and t.lions_year = p_year
  ),
  eligible as (
    select m.id, member_full_name(m) as full_name
      from member m
     where m.club_id = p_club_id
       and m.active
       and not exists (select 1 from directors d where d.member_id = m.id)
  ),
  from_attendance as (
    select at.member_id,
           count(*)::int      as n,
           sum(a.points)::int as pts
      from attendance at
      join activity a on a.id = at.activity_id
     where a.club_id = p_club_id
       and a.lions_year = p_year
       -- Cancelar a atividade cancela os pontos junto: o registro continua no
       -- histórico, mas não entra em soma nenhuma.
       and a.canceled_at is null
     group by at.member_id
  ),
  from_bonus as (
    select b.member_id,
           count(*)::int      as n,
           sum(b.points)::int as pts
      from bonus_entry b
     where b.club_id = p_club_id
       and b.lions_year = p_year
     group by b.member_id
  ),
  totals as (
    select e.id,
           e.full_name,
           coalesce(a.pts, 0) + coalesce(b.pts, 0) as points,
           coalesce(a.n, 0)   + coalesce(b.n, 0)   as participations
      from eligible e
      left join from_attendance a on a.member_id = e.id
      left join from_bonus b      on b.member_id = e.id
  )
  select t.id,
         t.full_name,
         t.points,
         t.participations,
         rank() over (order by t.points desc, t.participations desc)::int
    from totals t
   order by t.points desc, t.participations desc, t.full_name;
$$;

-- ── Extrato do associado ────────────────────────────────────────────────────
--
-- Presenças e lançamentos avulsos na mesma lista, por data. A observação só
-- existe no avulso.
create or replace function member_statement(p_member_id uuid, p_year int)
returns table (
  entry_date  date,
  kind        text,
  label       text,
  note        text,
  points      int
)
language sql
stable
as $$
  select a.date, 'attendance', a.name, null::text, a.points
    from attendance at
    join activity a on a.id = at.activity_id
   where at.member_id = p_member_id
     and a.lions_year = p_year
     and a.canceled_at is null
  union all
  select b.date, 'bonus', r.name, b.note, b.points
    from bonus_entry b
    join bonus_reason r on r.id = b.bonus_reason_id
   where b.member_id = p_member_id
     and b.lions_year = p_year
   order by 1, 3;
$$;

-- ── Anos com atividade lançada ──────────────────────────────────────────────
--
-- O filtro do ranking oferece só estes: ano vazio não aparece na lista.
create or replace function club_years(p_club_id uuid)
returns table (lions_year int)
language sql
stable
as $$
  select y from (
    select a.lions_year as y from activity a where a.club_id = p_club_id
    union
    select b.lions_year from bonus_entry b where b.club_id = p_club_id
  ) t
  order by y desc;
$$;

-- ============================================================================
-- Leitura pública
--
-- O ranking é aberto a quem tem o link, mas o slug precisa continuar
-- **não-enumerável**. Por isso nenhuma tabela é exposta ao visitante anônimo
-- (ver 0005): a leitura pública sai por estas funções, que exigem o slug.
-- Quem não conhece o slug não obtém nada, e não há como varrer clubes.
-- ============================================================================

-- Resolve o slug, recusando clube bloqueado.
--
-- Clube bloqueado responde como inexistente: o ranking sai do ar sem revelar
-- que o endereço existe.
create or replace function resolve_public_club(p_slug text)
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select c.id from club c
   where c.slug = p_slug
     and c.blocked_at is null;
$$;

create or replace function public_club(p_slug text)
returns table (id uuid, name text, slug text)
language sql
stable
security definer
set search_path = public
as $$
  select c.id, c.name, c.slug
    from club c
   where c.id = resolve_public_club(p_slug);
$$;

create or replace function public_ranking(p_slug text, p_year int default null)
returns table (
  member_id       uuid,
  full_name       text,
  points          int,
  participations  int,
  rank_position   int
)
language sql
stable
security definer
set search_path = public
as $$
  select r.*
    from club_ranking(
           resolve_public_club(p_slug),
           coalesce(p_year, lions_year(current_date))
         ) r
   where resolve_public_club(p_slug) is not null;
$$;

create or replace function public_years(p_slug text)
returns table (lions_year int)
language sql
stable
security definer
set search_path = public
as $$
  select y.lions_year
    from club_years(resolve_public_club(p_slug)) y;
$$;

-- Tabela de pontos: tipos de atividade e motivos ainda oferecidos, em ordem
-- alfabética dentro de cada grupo.
create or replace function public_points_table(p_slug text)
returns table (kind text, name text, points int)
language sql
stable
security definer
set search_path = public
as $$
  select 'activity_type', t.name, t.default_points
    from activity_type t
   where t.club_id = resolve_public_club(p_slug)
     and t.archived_at is null
  union all
  select 'bonus_reason', r.name, r.default_points
    from bonus_reason r
   where r.club_id = resolve_public_club(p_slug)
     and r.archived_at is null
   order by 1, 2;
$$;

create or replace function public_year_status(p_slug text, p_year int)
returns table (closed_at timestamptz, reopened_at timestamptz)
language sql
stable
security definer
set search_path = public
as $$
  select s.closed_at, s.reopened_at
    from lions_year_status s
   where s.club_id = resolve_public_club(p_slug)
     and s.lions_year = p_year;
$$;

-- Extrato público: **só de quem aparece no ranking daquele ano**.
--
-- Dirigente do ano e quem saiu do clube não têm extrato público — a função
-- devolve vazio, e o app traduz isso em "não encontrado". O extrato deles
-- continua acessível a presidente e secretário, pela lista de associados.
create or replace function public_statement(
  p_slug text,
  p_year int,
  p_member_id uuid
)
returns table (
  entry_date  date,
  kind        text,
  label       text,
  note        text,
  points      int
)
language sql
stable
security definer
set search_path = public
as $$
  select s.*
    from member_statement(p_member_id, p_year) s
   where exists (
     select 1
       from club_ranking(resolve_public_club(p_slug), p_year) r
      where r.member_id = p_member_id
   );
$$;

-- Cabeçalho do extrato público (nome, total e posição), sujeito à mesma regra.
create or replace function public_statement_header(
  p_slug text,
  p_year int,
  p_member_id uuid
)
returns table (
  member_id       uuid,
  full_name       text,
  points          int,
  participations  int,
  rank_position   int
)
language sql
stable
security definer
set search_path = public
as $$
  select r.*
    from club_ranking(resolve_public_club(p_slug), p_year) r
   where r.member_id = p_member_id;
$$;
