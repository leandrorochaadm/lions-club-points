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

delete from club
 where slug in ('lions-clube-modelo-7k2m', 'lions-clube-vizinho-3p9x');

-- Confere o que sobrou. Deve listar só os clubes cadastrados de verdade.
select name, slug, created_at from club order by created_at;
