-- ============================================================================
-- 0019 — O controle de migrations
--
-- **O que esta migration conserta.** Até aqui nada registrava o que já tinha
-- sido aplicado. A consequência apareceu em 2026-08-02: as migrations `0014` a
-- `0017` foram rodadas com `tool/db_test.sh` — que aponta para um Postgres
-- descartável —, o Supabase real ficou quatro atrás, e ninguém soube. O painel
-- do administrador respondeu `404` em `list_founder_invites` até alguém abrir o
-- `pg_proc` e conferir função por função.
--
-- O `404` ao menos grita. O caso irmão é pior: a `0018` faltando não daria erro
-- nenhum — a contagem de associados voltaria zero, e "0 associados" é uma tela
-- plausível. Um schema atrasado mente calado, e é isso que esta tabela encerra.
--
-- ── O que ela é, e o que deliberadamente não é ──────────────────────────────
--
-- Uma linha por arquivo aplicado, com a data. Nada mais: sem soma de
-- verificação do conteúdo, sem ordem de dependência, sem desfazer.
--
-- **Sem `checksum` de propósito.** Ele responderia "o arquivo mudou depois de
-- aplicado?", e a resposta seria sim com frequência — os arquivos aqui levam
-- comentário longo, revisado depois. O alarme dispararia por causa de um
-- parágrafo reescrito, e alarme que dispara à toa é desligado. A pergunta que
-- custou caro é outra e mais simples: **o que ainda não rodou?**
--
-- **Sem `down`.** Desfazer migration em banco com dado de clube de verdade não
-- é operação de rotina; oferecer o botão convida a usá-lo.
--
-- ── O marco inicial ─────────────────────────────────────────────────────────
--
-- As dezoito anteriores são inseridas como já aplicadas. Não é suposição: num
-- banco onde esta migration roda, elas rodaram antes — `db.sh migrate` e
-- `db_test.sh` percorrem o diretório em ordem, e a aplicação manual seguiu a
-- mesma ordem. A lista é literal, e não gerada por `pg_ls_dir`: o Supabase
-- hospedado não dá acesso ao sistema de arquivos, e uma lista escrita aqui é
-- auditável na revisão.
--
-- **Ordem importa na primeira aplicação:** a `0018` precisa ter sido aplicada
-- antes desta, senão ficará registrada como aplicada sem ter sido. É a única
-- vez que a ordem exige atenção — daí em diante `tool/db.sh` registra sozinho.
--
-- ── Por que RLS ligada e nenhuma política ───────────────────────────────────
--
-- Mesma escolha da `0014` para `club_invite`: a tabela não é do aplicativo, é
-- da manutenção. Quem a lê é o `psql` do desenvolvedor, com a conexão de dono,
-- que não passa por RLS. Nenhuma tela precisa dela, e a versão do schema é
-- informação de infraestrutura — não se publica num endpoint aberto.
-- ============================================================================

create table if not exists schema_migration (
  filename   text primary key,
  applied_at timestamptz not null default now()
);

comment on table schema_migration is
  'Uma linha por arquivo de supabase/migrations/ aplicado. Escrita por '
  'tool/db.sh; consultada por tool/db.sh status.';

alter table schema_migration enable row level security;

revoke all on schema_migration from anon, authenticated;

-- O marco: tudo que veio antes já está no banco onde esta linha roda.
insert into schema_migration (filename) values
  ('0001_schema.sql'),
  ('0002_rules.sql'),
  ('0003_audit.sql'),
  ('0004_ranking.sql'),
  ('0005_rls.sql'),
  ('0006_register_club.sql'),
  ('0007_register_club_with_secretary.sql'),
  ('0008_reset_access.sql'),
  ('0009_delete_orphan_account.sql'),
  ('0010_revoke_execute.sql'),
  ('0011_register_club_error_code.sql'),
  ('0012_register_club_returns_access.sql'),
  ('0013_secretary_account_in_transaction.sql'),
  ('0014_club_invite.sql'),
  ('0015_drop_google_sso.sql'),
  ('0016_founder_invite_lookup.sql'),
  ('0017_admin_panel.sql'),
  ('0018_admin_reads_member.sql'),
  -- Ela mesma. `tool/db.sh` registraria isto ao terminar, mas `db_test.sh`
  -- aplica com `psql` direto e não registra nada — sem esta linha, a `0019`
  -- apareceria como pendente no banco onde ela acabou de rodar.
  ('0019_schema_migration.sql')
on conflict (filename) do nothing;
