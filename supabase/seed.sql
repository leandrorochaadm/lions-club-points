-- ============================================================================
-- Massa de dados de desenvolvimento
--
-- **Realista de propósito.** Com 5 registros de teste a tela de presença parece
-- ótima e esconde os problemas reais: rolagem longa, nomes truncados, "marcar
-- todos" fora do alcance do polegar, ranking que não cabe na tela do celular.
-- Aqui há 50 associados e um ano leonístico inteiro de participações.
--
-- Cria **dois** clubes, e o segundo é obrigatório: sem ele o `rls_test.sql` para na
-- primeira linha, porque o teste de isolamento não tem contra o que rodar — a
-- afirmação central do projeto é que um clube nunca vê dados do outro.
--
-- **No banco do Supabase pode ficar só o primeiro.** Lá o segundo não serve para
-- nada: quem exercita a RLS é o banco descartável do `db_test.sh`, no CI. Apagar o
-- vizinho de lá é seguro e não afeta teste nenhum.
--
-- Os nomes não trazem "Lions Clube" na frente de propósito: o cabeçalho das telas já
-- diz de que clube se trata, e o prefixo repetido só gastava largura em 360 px.
--
-- **Os nomes são fictícios de propósito.** O Lions de Ji-Paraná é o clube real
-- e será cadastrado pela própria tela, pela diretoria. Semear dados de mentira
-- com o nome verdadeiro criaria dois problemas na hora do cadastro real: o CNPJ
-- bateria na restrição de unicidade — e o erro pareceria defeito do sistema — e
-- o clube encontraria um ranking inventado no lugar do dele.
--
--   supabase db reset            # aplica migrations + este seed
-- ============================================================================

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
begin
  -- ── Clube A: clube de testes, com um ano inteiro de dados ────────────────
  -- Vem de `seed_demo_club()` (migration `0074`): é o mesmo clube que a
  -- demonstração recria toda noite no projeto hospedado.
  v_club_a := seed_demo_club();

  -- ── Clube B: existe para o teste de isolamento ───────────────────────────
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'Vizinho', 'Vila Exemplo', 'RO', 'A', 'LD-4',
    '44555666000181', 'Avenida das Palmeiras, 250, Centro',
    'Joana Ribeiro', '69999990003', 'Tiago Melo', '69999990004',
    'vizinho-3p9x'
  ) returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values
    (v_club_b, 'Joana', 'Ribeiro'),
    (v_club_b, 'Tiago', 'Melo'),
    (v_club_b, 'Marcelo', 'Nunes');
end;
$$;
