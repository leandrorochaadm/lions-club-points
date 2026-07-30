-- ============================================================================
-- Ambiente de teste — o que o Supabase fornece e as migrations pressupõem
--
-- As migrations não rodam num Postgres comum: elas referenciam `auth.users`,
-- `auth.uid()` e os papéis `anon` / `authenticated` / `service_role`, que no
-- Supabase já existem antes da primeira migration. Este arquivo cria esse
-- mínimo para que o esquema possa ser aplicado num banco descartável — é o que
-- permite testar a RLS no CI sem projeto hospedado e sem Docker.
--
-- **Roda antes de tudo.** O `alter default privileges` do fim só alcança
-- tabelas criadas depois dele; aplicado fora de ordem, os papéis ficariam sem
-- privilégio de tabela e *todo* teste de RLS passaria por falta de permissão,
-- não por causa da política. Falso verde é o risco central deste arquivo.
--
-- **Não é ambiente de produção.** Nada aqui é aplicado ao projeto hospedado:
-- vive em `supabase/test/`, fora de `supabase/migrations/`, e `tool/db.sh`
-- nunca o alcança.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ── Papéis ──────────────────────────────────────────────────────────────────
--
-- Os mesmos três nomes do Supabase, porque as políticas de 0005 concedem a
-- `authenticated` e a 0005 revoga de `anon` — os nomes são parte do contrato.
--
-- `nologin` porque o teste alcança os papéis por `set local role`, e não por
-- conexão: quem conecta é o dono do banco, que aplica as migrations.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then
    create role service_role nologin noinherit bypassrls;
  end if;
end;
$$;

-- ── Esquema de autenticação ─────────────────────────────────────────────────

create schema if not exists auth;

-- Só as colunas que o esquema do projeto realmente referencia. `club_access`
-- tem chave estrangeira para cá, e `delete_orphan_account()` apaga daqui.
create table if not exists auth.users (
  id     uuid primary key default gen_random_uuid(),
  email  text unique
);

-- Identidade da sessão.
--
-- No Supabase, o PostgREST põe as reivindicações do JWT em
-- `request.jwt.claims` a cada requisição, e `auth.uid()` lê o `sub` de lá. O
-- teste faz o mesmo por `set local request.jwt.claims`, e é assim que uma
-- transação passa a "ser" o presidente de um clube.
--
-- **Sem sessão devolve nulo, nunca erro.** Duas formas de "sem sessão" chegam
-- aqui, e as duas precisam do mesmo cuidado:
--
-- - a variável **nunca definida** — daí o `missing_ok` de `current_setting`,
--   que é o segundo argumento;
-- - a variável **definida como vazia**, que é o que sobra ao encerrar uma
--   sessão (`set_config(..., null, ...)` grava string vazia, não nulo). Sem o
--   `nullif` **antes** do cast, `''::jsonb` levanta "invalid input syntax for
--   type json".
--
-- Não é detalhe de teste: o gatilho de auditoria grava `auth.uid()` em toda
-- escrita, inclusive nas que o dono do banco faz sem sessão. Um erro aqui
-- derruba a escrita, não só a leitura do identificador.
create or replace function auth.uid()
returns uuid
language sql
stable
as $$
  select nullif(
           nullif(current_setting('request.jwt.claims', true), '')::jsonb
             ->> 'sub',
           ''
         )::uuid;
$$;

-- ── Privilégios ─────────────────────────────────────────────────────────────
--
-- No Supabase os três papéis recebem privilégio **amplo** de tabela, e quem
-- restringe é a RLS. Reproduzir isso é o que torna o teste honesto: sem
-- `grant`, a leitura do clube vizinho falharia por privilégio ausente e o
-- teste passaria sem nunca exercitar uma política.

grant usage on schema public to anon, authenticated, service_role;
grant usage on schema auth   to anon, authenticated, service_role;

-- `auth.uid()` recebe `grant` **explícito**, e não pelo padrão da linguagem.
--
-- No Supabase ela é concedida explicitamente, então isto é o fiel. E é o que
-- torna o teste independente da ordem: a 0010 revoga o `execute` padrão de
-- `PUBLIC` **no nível do papel**, e padrão de papel não pertence a schema
-- nenhum — `drop schema` não o apaga. Num banco onde a 0010 já rodou uma vez,
-- este arquivo cria `auth.uid()` já sem o `PUBLIC`, e todo caso autenticado
-- morre com "permission denied for function uid" — erro que não tem nada a ver
-- com a regra sob teste.
grant execute on function auth.uid() to anon, authenticated, service_role;

alter default privileges in schema public
  grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public
  grant all on sequences to anon, authenticated, service_role;

-- **Isto não é redundante com o padrão do Postgres.** O Postgres já concede
-- `EXECUTE` a `PUBLIC` em toda função nova; o Supabase concede, **além disso**,
-- `EXECUTE` aos três papéis **nominalmente** — verificado em `pg_default_acl` do
-- projeto hospedado, onde as linhas de função trazem `anon=X/postgres`.
--
-- A diferença decide se uma correção funciona: `revoke execute ... from public`
-- fecha uma via e deixa a outra aberta. Sem esta linha, o shim esconderia
-- justamente esse caso, e a 0010 pareceria resolver o problema no teste enquanto
-- em produção não resolveria nada.
alter default privileges in schema public
  grant execute on functions to anon, authenticated, service_role;
