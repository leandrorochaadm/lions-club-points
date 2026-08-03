-- ============================================================================
-- Remove os clubes fictícios do seed.
--
--   psql "$DATABASE_URL" -f supabase/cleanup_seed.sql
--
-- Existe porque a massa de teste foi aplicada no mesmo projeto que vai atender
-- o clube de verdade. Rodar isto **antes** de a diretoria cadastrar o clube
-- real evita que ela encontre um ranking inventado ao lado do dela.
--
-- Apaga **apenas** os dois clubes do seed, identificados pelo slug. Associados,
-- tipos, participações e presenças vão junto, por `on delete cascade` — o mesmo
-- que antes, com uma tabela a menos na cadeia. O
-- histórico em `audit_log` fica: ele guarda `club_id` sem chave estrangeira, de
-- propósito — nada é apagado de lá.
--
-- Nenhum clube cadastrado pela tela é tocado: os slugs abaixo só existem no
-- seed.
-- ============================================================================

-- **O estado do ano sai primeiro, e sem ele o `delete` abaixo falha.**
--
-- O seed encerra o ano anterior de propósito, para a tela do resultado oficial ter
-- o que mostrar. Mas `assert_year_open` barra INSERT, UPDATE **e DELETE** em ano
-- encerrado — a trava não distingue "lançar em ano fechado" de "apagar o clube
-- inteiro". Sem esta linha, o comando morre com `O ano 2025 foi encerrado.` e nada
-- é apagado, porque o psql roda cada comando em transação própria.
--
-- Descoberto em 2026-08-03, ao recriar a massa: esta ferramenta existia desde o
-- começo e **nunca havia sido executada num banco com ano encerrado** — ou seja,
-- nunca havia sido executada de verdade. Ela ia falhar exatamente na hora em que
-- mais importa: quando alguém a roda para limpar a massa fictícia antes de a
-- diretoria cadastrar o clube real.
delete from lions_year_status
 where club_id in (select id from club where slug in ('modelo-7k2m', 'vizinho-3p9x'));

delete from club
 where slug in ('modelo-7k2m', 'vizinho-3p9x');

-- Confere o que sobrou. Deve listar só os clubes cadastrados de verdade.
select name, slug, created_at from club order by created_at;
