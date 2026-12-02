-- ============================================================================
-- 0018 — O administrador enxerga os associados
--
-- **O que esta migration conserta.** A lista de clubes do painel mostrava
-- "0 associados" em todos, sempre. O dado não estava errado no banco: ele não
-- chegava.
--
-- A tela lê a contagem com `member(count)` — uma consulta direta a `member`
-- pelo PostgREST, e portanto **sob RLS**. A única política da tabela é
-- `member_all`, da `0005`:
--
--     using (club_id = current_club_id())
--
-- O administrador da plataforma não tem `club_access` — é justamente o que o
-- distingue de um dirigente —, então `current_club_id()` devolve nulo e
-- nenhuma linha passa. A contagem sai zero, sem erro nenhum: o `404` avisa, o
-- zero mente.
--
-- **Foi esquecimento, não decisão.** Todas as outras tabelas que o painel
-- alcança já abriam para o administrador desde a `0005`: `club_read`,
-- `club_update`, `club_access_read`, `club_access_write` e `year_status_read`
-- terminam em `or is_platform_admin()`. `member` ficou sendo a única sem.
--
-- **Não amplia o que ele já podia ver.** `admin_club_detail`, da `0017`, é
-- `security definer` e devolve a lista inteira de associados do clube — é o
-- que a tela de detalhe mostra. O administrador já lia esses nomes; o que
-- faltava era o caminho pela tabela.
--
-- ── Por que uma política nova, e não `or is_platform_admin()` na existente ──
--
-- `member_all` é `for all`: acrescentar a condição nela daria ao administrador
-- **inserir, alterar e apagar** associado de qualquer clube. Ele não faz isso
-- em tela nenhuma, e o painel não deve poder mexer no quadro social — as ações
-- dele são sobre acesso, bloqueio e ano, nunca sobre a lista de pessoas.
--
-- Uma política é uma disjunção com as outras: `for select` separada concede
-- exatamente leitura, e deixa a escrita como estava.
--
-- ── Por que não uma função `security definer`, como no resto da `0017` ──
--
-- Porque não há pergunta a responder aqui, e sim uma linha a ler. A `0017`
-- criou função onde precisava esconder a linha inteira de `club_invite` atrás
-- de três campos. Aqui a tela quer a contagem de uma tabela que o
-- administrador já pode ler por outro caminho — e o datasource já registra a
-- escolha: "consulta direta, e não função: a política de leitura de `club` já
-- deixa o administrador ver todos". Esta migration só faz `member` cumprir a
-- mesma promessa.
-- ============================================================================

drop policy if exists member_read_admin on member;
create policy member_read_admin on member
  for select
  to authenticated
  using (is_platform_admin());

comment on policy member_read_admin on member is
  'Leitura para o administrador da plataforma. Separada de member_all, que é '
  'for all: o painel lê o quadro social e nunca o altera.';

notify pgrst, 'reload schema';
