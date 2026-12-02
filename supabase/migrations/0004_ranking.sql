-- ============================================================================
-- 0004 — Ranking e extrato
--
-- O cálculo mora no banco para não se espalhar pelo app, e é a mesma fonte
-- para o ranking logado, o ranking público, o extrato e a exportação.
-- ============================================================================

-- ── Três funções mudam as colunas que devolvem ──────────────────────────────
--
-- `create or replace function` **não** troca o tipo de retorno de uma função
-- que já existe: o Postgres recusa com `cannot change return type of existing
-- function`. Num banco criado do zero isso não morde; num banco que já tem a
-- versão antiga — o `db_test.sh` reaplicando, o banco local de um colega — a
-- migration falha inteira. O `drop` resolve, e precisa vir antes de tudo.
--
-- **O `drop` leva os `grant execute` junto.** Eles são refeitos na `0005`; se
-- alguém aplicar só esta migration, a tabela de pontos pública responde
-- `permission denied` ao visitante anônimo — falha que aparece só na rota
-- `/c/<slug>`, fora do alcance de qualquer teste de widget.
drop function if exists member_statement(uuid, int);
drop function if exists public_points_table(text);
drop function if exists public_statement(text, int, uuid);

-- ── Ranking do clube num ano leonístico ─────────────────────────────────────
--
-- Regras aplicadas aqui, todas exigidas pelos requisitos:
--   · soma as presenças em participações **não canceladas** — uma única
--     origem de pontos, desde que o lançamento avulso passou a ser uma
--     participação como qualquer outra;
--   · participação (contagem) = cada presença, e é o critério de desempate;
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
       -- Cancelar a participação cancela os pontos junto: o registro continua
       -- no histórico, mas não entra em soma nenhuma.
       and a.canceled_at is null
     group by at.member_id
  ),
  totals as (
    select e.id,
           e.full_name,
           coalesce(a.pts, 0) as points,
           coalesce(a.n, 0)   as participations
      from eligible e
      left join from_attendance a on a.member_id = e.id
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
-- Uma lista, por data. **A coluna `kind` deixou de existir** e não foi
-- substituída: ela distinguia presença de avulso, e essa distinção era o que a
-- unificação apagou. Toda linha do extrato é hoje a presença do associado numa
-- participação — a observação e a causa são da participação, e por isso valem
-- para qualquer linha, não só para as que antes eram avulsas.
create or replace function member_statement(p_member_id uuid, p_year int)
returns table (
  entry_date  date,
  label       text,
  note        text,
  cause       text,
  points      int
)
language sql
stable
as $$
  select a.date, a.name, a.note, c.name, a.points
    from attendance at
    join activity a on a.id = at.activity_id
    -- `left join`: a causa global é opcional. Um `join` comum sumiria com as
    -- participações sem causa — que são a maioria — e o extrato ficaria vazio.
    left join global_cause c on c.id = a.global_cause_id
   where at.member_id = p_member_id
     and a.lions_year = p_year
     and a.canceled_at is null
   order by a.date, a.name;
$$;

-- ── Anos com participação lançada ───────────────────────────────────────────
--
-- O filtro do ranking oferece só estes: ano vazio não aparece na lista.
create or replace function club_years(p_club_id uuid)
returns table (lions_year int)
language sql
stable
as $$
  select distinct a.lions_year
    from activity a
   where a.club_id = p_club_id
   order by 1 desc;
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

-- Tabela de pontos: os tipos de participação ainda oferecidos, em ordem
-- alfabética. **Um catálogo só** — antes eram dois (tipos e motivos), exibidos
-- em grupos separados, e a coluna `kind` existia para separá-los. Com um
-- catálogo não há grupo, e a descrição do tipo entra no lugar dela: é o que
-- explica ao visitante o que aquele nome significa.
create or replace function public_points_table(p_slug text)
returns table (name text, description text, points int)
language sql
stable
security definer
set search_path = public
as $$
  select t.name, t.description, t.default_points
    from activity_type t
   where t.club_id = resolve_public_club(p_slug)
     and t.archived_at is null
   order by t.name;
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
  label       text,
  note        text,
  cause       text,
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
