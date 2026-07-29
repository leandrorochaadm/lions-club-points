-- ============================================================================
-- 0001 — Esquema do domínio
--
-- Plataforma multi-clube de pontos de participação. Todo dado pertence a um
-- clube, e `club_id` aparece em todas as tabelas do domínio, inclusive nas
-- filhas — é o que torna a política de RLS simples e uniforme (ver 0002).
-- ============================================================================

create extension if not exists "pgcrypto";

-- ── Tipos ───────────────────────────────────────────────────────────────────

-- Exatamente dois cargos por clube. O enum, somado ao índice único
-- (club_id, role), é o que garante o limite de duas pessoas com acesso.
create type club_role as enum ('president', 'secretary');

-- ── Funções de domínio ──────────────────────────────────────────────────────

-- Ano leonístico de uma data: de 1º de julho a 30 de junho, identificado pelo
-- ano de início (2026 = ano "2026-2027").
--
-- Espelha `LionsYear.fromDate()` no Dart. A duplicação é intencional: o banco
-- é o guardião, o domínio em Dart é a expressão da regra para a interface.
create or replace function lions_year(d date)
returns int
language sql
immutable
parallel safe
as $$
  select extract(year from d)::int
       - case when extract(month from d) >= 7 then 0 else 1 end;
$$;

-- ── Clube ───────────────────────────────────────────────────────────────────

create table club (
  id                  uuid primary key default gen_random_uuid(),
  name                text not null check (length(btrim(name)) > 0),
  city                text not null,
  state               char(2) not null,
  division            text not null,
  district            text not null,
  -- Só dígitos, para que a máscara da interface não crie duplicata.
  cnpj                char(14) not null unique check (cnpj ~ '^[0-9]{14}$'),
  address             text not null,
  president_name      text not null,
  president_whatsapp  text not null,
  secretary_name      text not null,
  secretary_whatsapp  text not null,
  -- Legível e não-enumerável: nome normalizado + sufixo curto aleatório.
  -- Imutável depois de criado — o link divulgado nunca muda.
  slug                text not null unique
                        check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  -- Bloqueio pelo administrador da plataforma: nada é apagado, o ranking sai
  -- do ar e ninguém lança.
  blocked_at          timestamptz,
  created_at          timestamptz not null default now()
);

comment on column club.slug is
  'Imutável após a criação: o link do ranking é divulgado no WhatsApp e nunca muda.';

-- ── Associado ───────────────────────────────────────────────────────────────

create table member (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null references club(id) on delete cascade,
  first_name  text not null check (length(btrim(first_name)) > 0),
  last_name   text not null check (length(btrim(last_name)) > 0),
  -- Saída do clube preserva o histórico: `active = false`, nunca exclusão.
  -- O retorno reativa com os pontos que já existiam.
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  unique (club_id, first_name, last_name)
);

create index member_club_idx on member (club_id) where active;

-- Nome completo, para ordenar e exibir sem concatenar no app.
create or replace function member_full_name(m member)
returns text
language sql
immutable
as $$
  select m.first_name || ' ' || m.last_name;
$$;

-- ── Acesso ao sistema ───────────────────────────────────────────────────────

-- O associado não é usuário do sistema: não se cadastra, não tem senha e nunca
-- autentica. Só existem contas para as duas pessoas do clube e para o
-- administrador da plataforma.
create table club_access (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid not null references club(id) on delete cascade,
  role          club_role not null,
  -- Obrigatório: a concessão sempre indica qual associado da lista do clube
  -- corresponde àquela pessoa.
  member_id     uuid not null references member(id) on delete restrict,
  auth_user_id  uuid not null references auth.users(id) on delete cascade,
  created_at    timestamptz not null default now(),
  created_by    uuid references auth.users(id),
  -- No máximo duas pessoas por clube: uma por cargo.
  unique (club_id, role),
  -- Uma conta pertence a um único clube.
  unique (auth_user_id)
);

create index club_access_user_idx on club_access (auth_user_id);

-- ── Mandato ─────────────────────────────────────────────────────────────────

-- Quem ocupou cada cargo em cada ano leonístico.
--
-- É o que exclui do ranking **daquele ano**, sem alterar anos passados. O
-- cargo é por ano, e não um campo do associado, justamente para que trocar a
-- diretoria em julho não altere o ranking de um ano já apurado e premiado.
create table term (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null references club(id) on delete cascade,
  lions_year  int not null,
  role        club_role not null,
  member_id   uuid not null references member(id) on delete restrict,
  created_at  timestamptz not null default now(),
  unique (club_id, lions_year, role)
);

create index term_lookup_idx on term (club_id, lions_year);

-- ── Tipos e motivos ─────────────────────────────────────────────────────────

-- `archived_at` em vez de exclusão: atividades e lançamentos passados mantêm o
-- tipo/motivo que tinham; o item apenas deixa de ser oferecido em cadastros
-- novos.
create table activity_type (
  id              uuid primary key default gen_random_uuid(),
  club_id         uuid not null references club(id) on delete cascade,
  name            text not null check (length(btrim(name)) > 0),
  default_points  int not null check (default_points > 0),
  archived_at     timestamptz,
  created_at      timestamptz not null default now(),
  unique (club_id, name)
);

create table bonus_reason (
  id              uuid primary key default gen_random_uuid(),
  club_id         uuid not null references club(id) on delete cascade,
  name            text not null check (length(btrim(name)) > 0),
  default_points  int not null check (default_points > 0),
  archived_at     timestamptz,
  created_at      timestamptz not null default now(),
  unique (club_id, name)
);

-- ── Atividade e presença ────────────────────────────────────────────────────

create table activity (
  id                uuid primary key default gen_random_uuid(),
  club_id           uuid not null references club(id) on delete cascade,
  activity_type_id  uuid not null references activity_type(id) on delete restrict,
  name              text not null check (length(btrim(name)) > 0),
  -- Data livre, inclusive retroativa: as atividades entram a partir das atas.
  date              date not null,
  -- Copiado do tipo no cadastro e editável na atividade. Alterar o valor
  -- padrão do tipo não pode reescrever o passado.
  points            int not null check (points > 0),
  -- Cancelamento preserva o registro; os pontos deixam de contar porque o
  -- cálculo do ranking ignora atividade cancelada (ver 0004).
  canceled_at       timestamptz,
  canceled_by       uuid references auth.users(id),
  created_at        timestamptz not null default now(),
  created_by        uuid references auth.users(id),
  -- Derivado da data da atividade, nunca do momento do lançamento.
  lions_year        int generated always as (
                      extract(year from date)::int
                      - case when extract(month from date) >= 7 then 0 else 1 end
                    ) stored
);

create index activity_year_idx on activity (club_id, lions_year);

create table attendance (
  id           uuid primary key default gen_random_uuid(),
  -- Redundante com activity.club_id de propósito: mantém a política de RLS
  -- uniforme em todas as tabelas.
  club_id      uuid not null references club(id) on delete cascade,
  activity_id  uuid not null references activity(id) on delete cascade,
  member_id    uuid not null references member(id) on delete cascade,
  created_at   timestamptz not null default now(),
  created_by   uuid references auth.users(id),
  -- Presença é tudo ou nada: uma linha por associado por atividade.
  unique (activity_id, member_id)
);

create index attendance_member_idx on attendance (member_id);

-- ── Lançamento avulso ───────────────────────────────────────────────────────

create table bonus_entry (
  id               uuid primary key default gen_random_uuid(),
  club_id          uuid not null references club(id) on delete cascade,
  bonus_reason_id  uuid not null references bonus_reason(id) on delete restrict,
  member_id        uuid not null references member(id) on delete cascade,
  date             date not null,
  -- Copiado do motivo no momento do lançamento e não editável na tela: a
  -- pontuação segue a regra do clube, não a decisão de quem lança.
  points           int not null check (points > 0),
  -- Observação obrigatória: é o que explica o lançamento no extrato.
  note             text not null check (length(btrim(note)) > 0),
  created_at       timestamptz not null default now(),
  created_by       uuid references auth.users(id),
  lions_year       int generated always as (
                     extract(year from date)::int
                     - case when extract(month from date) >= 7 then 0 else 1 end
                   ) stored
);

create index bonus_entry_year_idx on bonus_entry (club_id, lions_year);
create index bonus_entry_member_idx on bonus_entry (member_id);

-- ── Estado do ano leonístico ────────────────────────────────────────────────

-- O estado encerrado/aberto pertence ao par clube + ano, e trava a escrita.
create table lions_year_status (
  club_id      uuid not null references club(id) on delete cascade,
  lions_year   int not null,
  closed_at    timestamptz,
  closed_by    uuid references auth.users(id),
  -- A reabertura nunca some: aparece na faixa do ranking, não só no log.
  reopened_at  timestamptz,
  reopened_by  uuid references auth.users(id),
  primary key (club_id, lions_year)
);

-- ── Administração da plataforma ─────────────────────────────────────────────

create table platform_admin (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  created_at  timestamptz not null default now()
);

-- ── Histórico ───────────────────────────────────────────────────────────────

-- Alimentado por gatilho (ver 0003), nunca pelo app: um gatilho cobre inclusive
-- os caminhos que ainda não existem.
create table audit_log (
  id           bigserial primary key,
  club_id      uuid,
  entity       text not null,
  entity_id    uuid,
  action       text not null check (action in ('insert', 'update', 'delete')),
  before       jsonb,
  after        jsonb,
  actor        uuid,
  occurred_at  timestamptz not null default now()
);

create index audit_log_entity_idx on audit_log (club_id, entity, entity_id);
