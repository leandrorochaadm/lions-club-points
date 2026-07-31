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

-- **No schema `extensions`, como no Supabase.** Instalada em `public`, o
-- `extensions.crypt(...)` de `reset_club_access` e de `create_login` falha
-- aqui e funciona lá — a pior espécie de diferença entre teste e produção. O
-- projeto hospedado põe a `pgcrypto` em `extensions`, e é por isso que as duas
-- funções trazem esse schema no `search_path`.
create schema if not exists extensions;
create extension if not exists "pgcrypto" schema extensions;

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

-- As colunas que o esquema do projeto referencia — e agora também as que ele
-- **escreve**: a partir da `0013` a conta do secretário nasce aqui dentro, na
-- transação do cadastro, e a `0008` já escrevia `encrypted_password`.
--
-- Copiadas do projeto hospedado (`information_schema.columns`), com os mesmos
-- padrões. As quatro colunas de token não têm padrão lá e precisam de string
-- vazia: é o que `create_login` preenche, e é justamente o que este shim tem
-- de reproduzir para o teste valer alguma coisa.
create table if not exists auth.users (
  instance_id                 uuid,
  id                          uuid primary key default gen_random_uuid(),
  aud                         varchar,
  role                        varchar,
  email                       varchar unique,
  encrypted_password          varchar,
  email_confirmed_at          timestamptz,
  invited_at                  timestamptz,
  confirmation_token          varchar,
  confirmation_sent_at        timestamptz,
  recovery_token              varchar,
  recovery_sent_at            timestamptz,
  email_change_token_new      varchar,
  email_change                varchar,
  email_change_sent_at        timestamptz,
  last_sign_in_at             timestamptz,
  raw_app_meta_data           jsonb,
  raw_user_meta_data          jsonb,
  is_super_admin              boolean,
  created_at                  timestamptz,
  updated_at                  timestamptz,
  phone                       text default null,
  phone_confirmed_at          timestamptz,
  phone_change                text default '',
  phone_change_token          varchar default '',
  phone_change_sent_at        timestamptz,
  confirmed_at                timestamptz,
  email_change_token_current  varchar default '',
  email_change_confirm_status smallint default 0,
  banned_until                timestamptz,
  reauthentication_token      varchar default '',
  reauthentication_sent_at    timestamptz,
  is_sso_user                 boolean not null default false,
  deleted_at                  timestamptz,
  is_anonymous                boolean not null default false
);

-- Acompanha `auth.users`: as versões recentes do GoTrue esperam uma identidade
-- para a entrada por senha, e `create_login` cria as duas juntas.
--
-- `email` é **coluna gerada** no projeto hospedado — um `insert` que a
-- preencha é recusado. Reproduzida aqui como gerada pelo mesmo motivo: é o
-- tipo de diferença que faria o teste passar e a produção falhar.
create table if not exists auth.identities (
  provider_id     text not null,
  user_id         uuid not null references auth.users(id) on delete cascade,
  identity_data   jsonb not null,
  provider        text not null,
  last_sign_in_at timestamptz,
  created_at      timestamptz,
  updated_at      timestamptz,
  email           text generated always as (lower(identity_data ->> 'email')) stored,
  id              uuid primary key default gen_random_uuid(),
  unique (provider_id, provider)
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
