# Banco — Supabase

O esquema é versionado aqui e **não** aplicado só pelo painel: é o que permite
recriar o ambiente e revisar mudança de esquema no diff.

## Ordem das migrations

| Arquivo | O que traz |
|---|---|
| `0001_schema.sql` | Tabelas, tipos e a função `lions_year(date)` |
| `0002_rules.sql` | Gatilhos de regra: ano encerrado, clube bloqueado, slug imutável, tipos padrão, mandato |
| `0003_audit.sql` | Histórico por gatilho (`audit_log`) |
| `0004_ranking.sql` | Cálculo do ranking e do extrato; funções de leitura pública |
| `0005_rls.sql` | Row Level Security e permissões de execução |
| `0010_revoke_execute.sql` | fecha o `execute` que o Postgres reabre a cada função nova |

`seed.sql` popula dois clubes com massa realista — 50 associados e um ano de
participações. O segundo clube existe para o teste de isolamento ter contra o que
rodar.

## Fora das migrations

| Caminho | O que é |
|---|---|
| `functions/approval-reminders/` | Edge Function que entrega o Aviso de pendências (REQ-039) |
| `schedules/approval_reminders.sql` | `pg_cron` que chama a função a cada minuto, aplicado à mão |

A publicação dos dois é manual: ver `SETUP.md`, "Aviso de pendências no celular".

## Aplicar

```bash
# uma vez, na máquina
npm install -g supabase

supabase init            # se ainda não houver supabase/config.toml
supabase start           # Postgres local em Docker
supabase db reset        # aplica migrations + seed

# no projeto hospedado
supabase link --project-ref <ref>
supabase db push
```

## Códigos de erro próprios

Levantados pelos gatilhos e traduzidos em `lib/core/error/error_mapper.dart`:

| Código | Significado | Vira |
|---|---|---|
| `P0002` | Escrita em ano leonístico encerrado | `YearClosed` |
| `P0003` | Clube bloqueado pelo administrador | `ClubBlocked` |
| `23505` | Violação de unicidade (CNPJ, nome de associado) | `Duplicate` |
| `PGRST116` | Nenhuma linha onde uma era esperada | `NotFound` |
| `42501` | Recusado pela RLS | `PermissionDenied` |

## Decisões que não são óbvias no código

**O visitante anônimo não enxerga tabela alguma.** A leitura pública sai pelas
funções `public_*`, que exigem o slug. Se o `select` anônimo fosse liberado na
tabela `club`, qualquer pessoa listaria todos os clubes da plataforma e o
sufixo aleatório do slug perderia a função — ele é a única barreira contra
varredura.

**`club_id` aparece em todas as tabelas filhas**, mesmo quando é dedutível pelo
pai. É o que torna a política de RLS uniforme; gatilhos garantem que a
redundância não fique inconsistente.

**A posição do ranking usa `rank()`, nunca `row_number()`** — empate compartilha
posição (1º, 1º, 3º). O empate é em pontos *e* participações; o nome só ordena a
exibição, para a listagem ser idêntica entre carregamentos.

**Cancelar participação não apaga nada.** Os pontos somem porque o cálculo do
ranking ignora participação com `canceled_at`; o registro continua no histórico.

**O mandato é por ano leonístico**, não um campo do associado. Trocar a
diretoria em julho não pode alterar o ranking de um ano já apurado e premiado.

## Teste de isolamento entre clubes

O critério de aceitação "um clube não vê dados de outro" é verificado
automaticamente, contra um banco de verdade:

```bash
./tool/db_test.sh    # banco descartável em 127.0.0.1:5432
```

O script apaga o schema, aplica ambiente + migrations + massa e roda
`supabase/test/rls_test.sql`. No CI é o job **Isolamento entre clubes (RLS)**,
sobre um `postgres:17` comum.

| Arquivo | Papel |
|---|---|
| `test/0000_shim.sql` | o que o Supabase dá de graça e as migrations pressupõem: papéis `anon`/`authenticated`/`service_role`, `auth.users`, `auth.uid()` e o privilégio amplo de tabela |
| `test/rls_test.sql` | os casos, em quatro grupos: isolamento entre clubes, visitante anônimo, funções alcançáveis por `anon`, e o administrador da plataforma |

Não passa pelo Flutter nem por HTTP: a transação **é** a sessão.
`set local request.jwt.claims` faz `auth.uid()` responder o que o caso precisa e
`set local role` troca de papel sem trocar de conexão. Termina em `rollback` —
nada da massa do teste sobrevive.

**Duas armadilhas que o arquivo evita de propósito.** Sem `grant` de tabela para
os papéis, toda leitura falharia por privilégio ausente e o teste passaria sem
exercitar política alguma — por isso o shim concede privilégio amplo, como o
Supabase, e cada bloco de recusa tem um controle positivo ao lado. E recusar é
fácil; recusar *por RLS* é o que se quer — os blocos que esperam erro capturam o
`errcode` específico e deixam qualquer outro subir.

`tool/db_test.sh` recusa rodar contra host de projeto Supabase hospedado: ele
começa apagando o schema, e `DATABASE_URL` do projeto real costuma estar
exportada no shell por causa do `tool/db.sh`.

## Ainda por fazer

- [ ] Cadastrar o administrador da plataforma em `platform_admin`, com o
      `user_id` da conta correspondente.
