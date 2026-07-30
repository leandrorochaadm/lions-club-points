-- ============================================================================
-- 0010 — Fechar o `execute` que o Postgres reabre sozinho
--
-- **O problema.** O Postgres concede `EXECUTE` a `PUBLIC` em **toda** função
-- criada — é o padrão da linguagem, não configuração do Supabase. A `0005`
-- revoga isso, mas só alcança o que existia quando ela rodou. Cada migration
-- posterior que cria função reabre a porta, em silêncio: `0006`/`0007`
-- (`register_club`), `0008` (`reset_club_access`) e `0009`
-- (`delete_orphan_account`) ficaram executáveis pelo visitante anônimo.
--
-- **A gravidade.** As três são `security definer` e recusam quem não tem
-- sessão — `register_club` e `delete_orphan_account` por `auth.uid()` nulo,
-- `reset_club_access` por `current_club_id()` nulo. Nenhuma é explorável hoje.
-- Mas duas delas escrevem em `auth.users` (uma troca senha, a outra apaga
-- conta) rodando como dono do banco, e a única barreira entre o visitante
-- anônimo e essas escritas passa a ser um `if` dentro da função. A margem que a
-- `0005` dava — a chamada nem chegar à função — havia desaparecido.
--
-- Descoberto por `supabase/test/rls_test.sql`, no caso que varre o catálogo em
-- vez de testar uma chamada. Teste de comportamento não pega isto: a função
-- recusa, o caso passa, e o privilégio segue aberto.
-- ============================================================================

-- ── O que já está criado ────────────────────────────────────────────────────
--
-- Revoga de `public`, e também de `anon` e `authenticated` nominalmente: a
-- concessão pode ter vindo por qualquer um dos três caminhos, e revogar de
-- `public` não remove um `grant` nominal.
--
-- O `grant` explícito a `authenticated` de cada migration é reaplicado no fim —
-- é ele que mantém o aplicativo funcionando.

revoke execute on function register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, uuid
) from public, anon, authenticated;

revoke execute on function reset_club_access(club_role)
  from public, anon, authenticated;

revoke execute on function delete_orphan_account()
  from public, anon, authenticated;

-- ── O que ainda vai ser criado ──────────────────────────────────────────────
--
-- A parte que impede o problema de voltar. Sem isto, a próxima migration que
-- criar função repete exatamente esta falha, e só o teste de RLS avisaria —
-- depois de o código já estar no ar.
--
-- **São duas vias, e fechar uma só não resolve.** O `EXECUTE` chega a `anon` por
-- dois caminhos independentes:
--
-- 1. o Postgres concede a `PUBLIC` em toda função nova — padrão da linguagem;
-- 2. o Supabase concede aos três papéis **nominalmente**, por
--    `alter default privileges` — visível em `pg_default_acl`, onde as linhas de
--    função do projeto hospedado trazem `anon=X/postgres`.
--
-- A primeira versão desta migration revogava só de `PUBLIC`. Passava no teste
-- local — porque o shim ainda não reproduzia a concessão nominal — e não
-- resolvia nada em produção. O caso `canario_do_teste` em
-- `supabase/test/rls_test.sql` existe por causa disso: ele cria uma função
-- **depois** das migrations e exige que ela nasça fechada.
--
-- `authenticated` mantém o padrão de propósito. Ele já está atrás da
-- autenticação e da RLS, e tirar o padrão dele faria toda função futura exigir
-- um `grant` explícito — disciplina defensável, mas que quebraria migrations
-- novas com um erro difícil de ligar à causa. O que precisa falhar fechado é o
-- visitante anônimo.
--
-- **Repare que as duas linhas abaixo não têm a mesma forma, e a diferença é o
-- que faz a correção funcionar.**
--
-- `alter default privileges IN SCHEMA` grava um padrão **específico do schema**,
-- que é *combinado* com o padrão global do papel. O `EXECUTE` de `PUBLIC` vem do
-- global — então revogá-lo `in schema public` não tem efeito nenhum: o
-- `pg_default_acl` do schema passa a não listar `PUBLIC`, a função nova continua
-- nascendo com `=X/postgres`, e a leitura do catálogo parece correta enquanto o
-- privilégio segue aberto. Foi assim que a segunda versão desta migration
-- também falhou.
--
-- Já a concessão nominal a `anon` foi feita pelo Supabase **com** `in schema
-- public`, e é lá que ela precisa ser revogada.
--
-- Alcance da linha global: objetos criados pelo papel `postgres` em qualquer
-- schema. É aceitável e falha na direção segura — as migrations deste projeto
-- criam função só em `public`, e no Supabase as extensões pertencem a
-- `supabase_admin`, não a `postgres`.

-- Padrão da linguagem, gravado no nível do papel.
alter default privileges
  revoke execute on functions from public;

-- Concessão do Supabase, gravada no nível do schema.
alter default privileges in schema public
  revoke execute on functions from anon;

-- ── Devolver só o que é do aplicativo ───────────────────────────────────────
--
-- Mesma lista das migrations de origem, sem `anon`: nenhuma destas três é
-- alcançável sem sessão.

grant execute on function register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, uuid
) to authenticated;

grant execute on function reset_club_access(club_role) to authenticated;

grant execute on function delete_orphan_account() to authenticated;

notify pgrst, 'reload schema';
