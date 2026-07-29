-- ============================================================================
-- Massa de dados de desenvolvimento
--
-- **Realista de propósito.** Com 5 registros de teste a tela de presença parece
-- ótima e esconde os problemas reais: rolagem longa, nomes truncados, "marcar
-- todos" fora do alcance do polegar, ranking que não cabe na tela do celular.
-- Aqui há 50 associados e um ano leonístico inteiro de atividades.
--
-- Cria **dois** clubes — o segundo existe para o teste de isolamento ter contra
-- o que rodar: um clube nunca vê dados do outro.
--
--   supabase db reset            # aplica migrations + este seed
-- ============================================================================

do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_year     int := lions_year(current_date);
  v_start    date;
  v_type_id  uuid;
  v_activity uuid;
  v_member   uuid;
  v_reason   uuid;
  v_names    text[] := array[
    'Ana Costa', 'Carlos Souza', 'João Pereira', 'Maria Silva', 'Pedro Lima',
    'Beatriz Almeida', 'Rafael Moreira', 'Luciana Barros', 'Marcos Antunes',
    'Fernanda Rocha', 'Paulo Cardoso', 'Juliana Ferraz', 'Antônio Nogueira',
    'Cláudia Menezes', 'Roberto Dias', 'Sandra Bittencourt', 'Eduardo Ramos',
    'Patrícia Xavier', 'Gilberto Fontes', 'Vera Lúcia Prado', 'Sérgio Camargo',
    'Helena Tavares', 'Ricardo Peixoto', 'Mônica Vasconcelos', 'André Bulhões',
    'Cristina Amaral', 'Fábio Queiroz', 'Regina Sampaio', 'Otávio Bandeira',
    'Simone Rezende', 'Leonardo Pacheco', 'Tereza Galvão', 'Nelson Bastos',
    'Adriana Coutinho', 'Wilson Marques', 'Elaine Cavalcanti', 'Murilo Serpa',
    'Rosângela Pinto', 'Jorge Bezerra', 'Lúcia Helena Braga', 'Alberto Siqueira',
    'Denise Falcão', 'Renato Aguiar', 'Isabel Monteiro', 'Vicente Duarte',
    'Marta Guimarães', 'Osvaldo Teixeira', 'Silvia Andrade', 'Hélio Rabelo',
    'Zuleica Andrade'
  ];
  v_activity_names text[] := array[
    'Reunião ordinária', 'Reunião ordinária', 'Campanha do agasalho',
    'Jantar beneficente', 'Reunião ordinária', 'Campanha do brinquedo',
    'Reunião ordinária', 'Visita do governador', 'Reunião ordinária',
    'Mutirão de doação de sangue'
  ];
  v_full text;
begin
  -- ── Clube A: Lions Clube de Ji-Paraná ────────────────────────────────────
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'Lions Clube de Ji-Paraná', 'Ji-Paraná', 'RO', 'A', 'LD-4',
    '12345678000195', 'Av. Marechal Rondon, 1000, Centro',
    'Maria Silva', '69999990001', 'Carlos Souza', '69999990002',
    'lions-ji-parana-7k2m'
  ) returning id into v_club_a;

  -- ── Clube B: existe para o teste de isolamento ───────────────────────────
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'Lions Clube de Cacoal', 'Cacoal', 'RO', 'A', 'LD-4',
    '98765432000110', 'Rua Anísio Serrão, 250, Centro',
    'Joana Ribeiro', '69999990003', 'Tiago Melo', '69999990004',
    'lions-cacoal-3p9x'
  ) returning id into v_club_b;

  -- ── Associados ───────────────────────────────────────────────────────────
  foreach v_full in array v_names loop
    insert into member (club_id, first_name, last_name)
    values (
      v_club_a,
      split_part(v_full, ' ', 1),
      substr(v_full, length(split_part(v_full, ' ', 1)) + 2)
    );
  end loop;

  -- Um associado que saiu do clube: continua com histórico e extrato, fora do
  -- ranking.
  update member set active = false
   where club_id = v_club_a and first_name = 'Pedro' and last_name = 'Lima';

  insert into member (club_id, first_name, last_name) values
    (v_club_b, 'Joana', 'Ribeiro'),
    (v_club_b, 'Tiago', 'Melo'),
    (v_club_b, 'Marcelo', 'Nunes');

  -- ── Mandato: presidente e secretário do ano ficam fora do ranking ────────
  insert into term (club_id, lions_year, role, member_id)
  select v_club_a, v_year, 'president',
         id from member where club_id = v_club_a and first_name = 'Maria';
  insert into term (club_id, lions_year, role, member_id)
  select v_club_a, v_year, 'secretary',
         id from member where club_id = v_club_a and first_name = 'Carlos';

  -- ── Motivos de pontos avulsos ────────────────────────────────────────────
  -- (os três tipos de atividade já vêm com o clube, por gatilho)
  insert into bonus_reason (club_id, name, default_points) values
    (v_club_a, 'Trazer associado novo', 20),
    (v_club_a, 'Participar de comissão', 15),
    (v_club_a, 'Representar o clube', 25),
    (v_club_a, 'Doação', 10);

  -- ── Atividades: uma a cada duas semanas, desde 1º de julho ───────────────
  v_start := make_date(v_year, 7, 1);

  for i in 0..(array_length(v_activity_names, 1) - 1) loop
    select id into v_type_id
      from activity_type
     where club_id = v_club_a
       and name = case
             when v_activity_names[i + 1] = 'Reunião ordinária' then 'Reunião ordinária'
             when v_activity_names[i + 1] like 'Campanha%' then 'Campanha'
             else 'Evento'
           end;

    insert into activity (club_id, activity_type_id, name, date, points)
    select v_club_a, v_type_id, v_activity_names[i + 1],
           v_start + (i * 14),
           (select default_points from activity_type where id = v_type_id)
    -- Atividade só entra se a data cair dentro do ano em andamento.
    where v_start + (i * 14) <= current_date
    returning id into v_activity;

    continue when v_activity is null;

    -- Presença variando de associado para associado, para o ranking ter
    -- empates, zerados e uma cauda longa — como no clube real.
    insert into attendance (club_id, activity_id, member_id)
    select v_club_a, v_activity, m.id
      from (
        select id, row_number() over (order by first_name, last_name) as n
          from member where club_id = v_club_a and active
      ) m
     where (m.n + i) % 4 <> 0        -- a maioria presente
       and m.n <= 42;                -- os últimos oito nunca participam

    v_activity := null;
  end loop;

  -- Uma atividade cancelada: continua no histórico, não conta para ninguém.
  update activity
     set canceled_at = now()
   where club_id = v_club_a
     and name = 'Jantar beneficente';

  -- ── Lançamentos avulsos ──────────────────────────────────────────────────
  select id into v_reason
    from bonus_reason where club_id = v_club_a and name = 'Trazer associado novo';
  select id into v_member
    from member where club_id = v_club_a and first_name = 'Ana';

  insert into bonus_entry (club_id, bonus_reason_id, member_id, date, points, note)
  values (v_club_a, v_reason, v_member, current_date - 20, 20,
          'trouxe o João Pereira');

  select id into v_reason
    from bonus_reason where club_id = v_club_a and name = 'Participar de comissão';

  insert into bonus_entry (club_id, bonus_reason_id, member_id, date, points, note)
  select v_club_a, v_reason, m.id, current_date - 10, 15, 'comissão da campanha'
    from (
      select id from member
       where club_id = v_club_a and active
       order by first_name limit 5
    ) m;
end;
$$;
