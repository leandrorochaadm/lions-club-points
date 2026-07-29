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

`seed.sql` popula dois clubes com massa realista — 50 associados e um ano de
atividades. O segundo clube existe para o teste de isolamento ter contra o que
rodar.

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

**Cancelar atividade não apaga nada.** Os pontos somem porque o cálculo do
ranking ignora atividade com `canceled_at`; o registro continua no histórico.

**O mandato é por ano leonístico**, não um campo do associado. Trocar a
diretoria em julho não pode alterar o ranking de um ano já apurado e premiado.

## Ainda por fazer

- [ ] Criar o projeto no Supabase e aplicar estas migrations (não há projeto
      ainda).
- [ ] Cadastrar o administrador da plataforma em `platform_admin`, com o
      `user_id` da conta correspondente.
- [ ] Rodar o teste de isolamento entre clubes contra o banco, no CI.
