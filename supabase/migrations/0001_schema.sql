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
-- `do` com `exception`: não existe `create type if not exists`, e o erro
-- `duplicate_object` é o único que este bloco engole — qualquer outro sobe.
do $$ begin
  create type club_role as enum ('president', 'secretary');
exception when duplicate_object then null;
end $$;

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

create table if not exists club (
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

create table if not exists member (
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

create index if not exists member_club_idx on member (club_id) where active;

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
create table if not exists club_access (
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

create index if not exists club_access_user_idx on club_access (auth_user_id);

-- ── Mandato ─────────────────────────────────────────────────────────────────

-- Quem ocupou cada cargo em cada ano leonístico.
--
-- É o que exclui do ranking **daquele ano**, sem alterar anos passados. O
-- cargo é por ano, e não um campo do associado, justamente para que trocar a
-- diretoria em julho não altere o ranking de um ano já apurado e premiado.
create table if not exists term (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null references club(id) on delete cascade,
  lions_year  int not null,
  role        club_role not null,
  member_id   uuid not null references member(id) on delete restrict,
  created_at  timestamptz not null default now(),
  unique (club_id, lions_year, role)
);

create index if not exists term_lookup_idx on term (club_id, lions_year);

-- ── Causas globais do Lions ─────────────────────────────────────────────────

-- Tabela **global**: não tem `club_id`. As causas são do Lions Clubs
-- International, iguais para todo clube da plataforma — replicá-las por clube
-- faria cada um manter a sua cópia e divergir do que a organização publica.
--
-- Quem administra é o administrador da plataforma, direto no SQL Editor: a
-- lista muda de anos em anos, e uma tela de manutenção para oito linhas custa
-- mais do que economiza. Se o LCI publicar uma causa nova, é um `insert`.
--
-- `archived_at` em vez de exclusão: a participação que citou a causa continua
-- citando, e a causa apenas deixa de ser oferecida em lançamentos novos.
--
-- Sem coluna de ordenação: a lista é exibida em ordem alfabética, que se deriva
-- do próprio nome. Um `sort` seria um segundo lugar para a mesma informação, e o
-- primeiro a ficar errado quando o administrador inserir uma causa nova sem
-- lembrar de renumerar.
create table if not exists global_cause (
  id           uuid primary key default gen_random_uuid(),
  name         text not null unique check (length(btrim(name)) > 0),
  archived_at  timestamptz,
  created_at   timestamptz not null default now()
);

-- As causas já nascem cadastradas, **aqui na migration** e não em `seed.sql`:
-- elas não são massa de teste. `seed.sql` é apagado pelo `cleanup_seed.sql`
-- antes de o clube real entrar; as causas precisam existir em todo banco,
-- sempre, desde a primeira aplicação do schema.
--
-- Nomes em português conforme o Distrito Múltiplo Lions Brasil. `on conflict`
-- para que reaplicar o schema num banco que já as tem não falhe.
--
-- As oito causas de serviço do Lions, e só elas: dizem a quem o clube serve.
-- Iniciativas de crescimento do quadro, como a Missão 1.5, ficam de fora de
-- propósito — não são causa, e somá-las junto daria um número errado.
--
-- Inseridas em ordem alfabética, que é a ordem em que serão exibidas.
insert into global_cause (name) values
  ('Câncer Infantil'),
  ('Diabetes'),
  ('Esforços Humanitários'),
  ('Fome'),
  ('Juventude'),
  ('Meio Ambiente'),
  ('Socorro em Catástrofes'),
  ('Visão')
on conflict (name) do nothing;

-- ── Tipos de participação ───────────────────────────────────────────────────

-- `archived_at` em vez de exclusão: as participações passadas mantêm o tipo que
-- tinham; o item apenas deixa de ser oferecido em cadastros novos.
create table if not exists activity_type (
  id              uuid primary key default gen_random_uuid(),
  club_id         uuid not null references club(id) on delete cascade,
  name            text not null check (length(btrim(name)) > 0),
  -- Frase curta que explica o tipo a quem não o cadastrou. Aparece na tabela
  -- de pontos pública, então é texto para o associado, não nota interna.
  description     text check (description is null or length(btrim(description)) between 1 and 128),
  default_points  int not null check (default_points > 0),
  archived_at     timestamptz,
  created_at      timestamptz not null default now(),
  unique (club_id, name)
);

-- Teto de 20 tipos de participação por clube.
--
-- Conta só os **oferecidos**: tipo arquivado não aparece em cadastro novo, e
-- contá-lo faria o clube bater no teto por causa de história antiga. Como
-- `activity_type` não tem exclusão, contar arquivado seria um teto sem saída.
--
-- O guardião é aqui; a expressão em Dart está em `CreateActivityType`. A
-- duplicação é intencional: o banco garante mesmo que o app erre.
--
-- É `after`, para que a linha nova já esteja contada — daí `> 20`, e não
-- `>= 20`. Um `before` contaria 20 e deixaria entrar a 21ª.
--
-- Há uma corrida teórica, aceita de olhos abertos: dois `insert` concorrentes
-- podem ambos ler 20 e ambos passar. Fechá-la exigiria `lock table` em toda
-- escrita de catálogo, e num app em que o secretário cadastra tipos um a um o
-- custo não se paga.
create or replace function enforce_activity_type_limit()
returns trigger
language plpgsql
as $$
begin
  -- Só **consumir vaga** dispara: inserir oferecido, ou desarquivar. Renomear,
  -- mudar pontos ou arquivar não consomem vaga e não passam por aqui.
  --
  -- Sem esta guarda o gatilho vira armadilha se o clube chegar a 21 pela
  -- corrida acima: qualquer `update` numa linha oferecida — trocar o nome,
  -- corrigir os pontos — releria 21 e falharia, deixando o catálogo inteiro
  -- sem edição e sem caminho de volta.
  if new.archived_at is null
     and (tg_op = 'INSERT' or old.archived_at is not null)
     and (select count(*) from activity_type
           where club_id = new.club_id and archived_at is null) > 20 then
    raise exception 'O clube já tem 20 tipos de participação.' using errcode = 'P0008';
  end if;
  return null;
end;
$$;

create or replace trigger activity_type_limit
  after insert or update on activity_type
  for each row execute function enforce_activity_type_limit();

-- ── Participação e presença ─────────────────────────────────────────────────

create table if not exists activity (
  id                uuid primary key default gen_random_uuid(),
  club_id           uuid not null references club(id) on delete cascade,
  activity_type_id  uuid not null references activity_type(id) on delete restrict,
  name              text not null check (length(btrim(name)) > 0),
  -- Data livre, inclusive retroativa: as participações vêm das atas.
  date              date not null,
  -- Copiado do tipo no cadastro e editável na participação. Alterar o valor
  -- padrão do tipo não pode reescrever o passado.
  points            int not null check (points > 0),
  -- Observação opcional: é o que explica no extrato por que a participação
  -- existiu. Obrigatória em nada, mas é ela que transforma "50 pontos" em
  -- prestação de contas.
  --
  -- Fica na participação, não na presença: todos os participantes veem a mesma
  -- frase no extrato. É o que o lançamento avulso já fazia — gravava a mesma
  -- observação em cada um dos associados escolhidos.
  note              text check (note is null or length(btrim(note)) > 0),
  -- Causa global do Lions a que a participação se aplica, quando se aplica.
  -- `restrict` porque aposentar uma causa não pode apagar a participação.
  global_cause_id   uuid references global_cause(id) on delete restrict,
  -- Cancelamento preserva o registro; os pontos deixam de contar porque o
  -- cálculo do ranking ignora participação cancelada (ver 0004).
  canceled_at       timestamptz,
  canceled_by       uuid references auth.users(id),
  created_at        timestamptz not null default now(),
  created_by        uuid references auth.users(id),
  -- Derivado da data da participação, nunca do momento do lançamento.
  lions_year        int generated always as (
                      extract(year from date)::int
                      - case when extract(month from date) >= 7 then 0 else 1 end
                    ) stored
);

create index if not exists activity_year_idx on activity (club_id, lions_year);

create table if not exists attendance (
  id           uuid primary key default gen_random_uuid(),
  -- Redundante com activity.club_id de propósito: mantém a política de RLS
  -- uniforme em todas as tabelas.
  club_id      uuid not null references club(id) on delete cascade,
  activity_id  uuid not null references activity(id) on delete cascade,
  member_id    uuid not null references member(id) on delete cascade,
  created_at   timestamptz not null default now(),
  created_by   uuid references auth.users(id),
  -- Presença é tudo ou nada: uma linha por associado por participação.
  unique (activity_id, member_id)
);

create index if not exists attendance_member_idx on attendance (member_id);

-- ── Estado do ano leonístico ────────────────────────────────────────────────

-- O estado encerrado/aberto pertence ao par clube + ano, e trava a escrita.
create table if not exists lions_year_status (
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

create table if not exists platform_admin (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  created_at  timestamptz not null default now()
);

-- ── Histórico ───────────────────────────────────────────────────────────────

-- Alimentado por gatilho (ver 0003), nunca pelo app: um gatilho cobre inclusive
-- os caminhos que ainda não existem.
create table if not exists audit_log (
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

create index if not exists audit_log_entity_idx on audit_log (club_id, entity, entity_id);
