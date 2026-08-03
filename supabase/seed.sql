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
  v_club_a   uuid;
  v_club_b   uuid;
  v_year     int := lions_year(current_date);
  v_start    date;
  v_type_id  uuid;
  v_activity uuid;
  v_member   uuid;
  v_solo     uuid;
  v_cause    uuid;
  v_pass     int;
  v_date     date;
  v_name     text;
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
  -- ── Clube A: clube de testes, com um ano inteiro de dados ────────────────
  -- Nome, cidade e CNPJ fictícios: nada aqui colide com o cadastro real.
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'Modelo', 'Cidade Exemplo', 'RO', 'A', 'LD-4',
    '11222333000181', 'Rua das Acácias, 100, Centro',
    'Maria Silva', '69999990001', 'Carlos Souza', '69999990002',
    'modelo-7k2m'
  ) returning id into v_club_a;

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

  -- ── Mais tipos de participação ───────────────────────────────────────────
  --
  -- Os dez primeiros já vêm com o clube, por gatilho. Estes dois eram, até esta
  -- refatoração, *motivos de pontos avulsos* — uma segunda tabela, com um segundo
  -- catálogo e uma segunda tela. Hoje são tipos de participação como qualquer
  -- outro: o que os diferenciava era só terem um participante, e isso é
  -- característica do lançamento, não do catálogo.
  --
  -- Doze tipos, contra o teto de 20: sobra folga para o desenvolvedor criar mais
  -- alguns na tela sem topar no limite sem querer.
  --
  -- **Nenhum destes repete nome do padrão**, e o cuidado é obrigatório:
  -- `activity_type` tem `unique (club_id, name)`, então um nome repetido faz o seed
  -- inteiro falhar. 'Trazer associado novo' e 'Representação do clube' saíram desta
  -- lista quando entraram na dos dez padrão.
  insert into activity_type (club_id, name, description, default_points) values
    (v_club_a, 'Participar de comissão',
     'Integrar comissão de trabalho do clube durante o ano.', 15),
    (v_club_a, 'Doação', 'Doação de bem ou valor a uma campanha do clube.', 10);

  -- ── Dois anos leonísticos ────────────────────────────────────────────────
  --
  -- O ano em andamento mal começou — semeá-lo sozinho daria três atividades e
  -- um ranking curto demais para revelar qualquer problema de tela. Por isso o
  -- ano anterior entra completo **e encerrado**: é o que permite ver o filtro
  -- de anos com duas opções, a faixa de resultado oficial e a escrita travada.
  foreach v_pass in array array[v_year - 1, v_year] loop
    v_start := make_date(v_pass, 7, 1);

    -- Diretoria do ano. O par muda de um ano para o outro, que é justamente o
    -- ponto do mandato: trocar a diretoria não altera o ranking já apurado.
    insert into term (club_id, lions_year, role, member_id)
    select v_club_a, v_pass, 'president', id
      from member
     where club_id = v_club_a
       and first_name = case when v_pass = v_year then 'Maria' else 'Paulo' end;
    insert into term (club_id, lions_year, role, member_id)
    select v_club_a, v_pass, 'secretary', id
      from member
     where club_id = v_club_a
       and first_name = case when v_pass = v_year then 'Carlos' else 'Helena' end;

    -- Uma participação a cada duas semanas, até o fim do ano ou até hoje.
    for i in 0..25 loop
      v_date := v_start + (i * 14);
      exit when v_date > current_date or v_date > make_date(v_pass + 1, 6, 30);

      v_name := v_activity_names[(i % array_length(v_activity_names, 1)) + 1];

      select id into v_type_id
        from activity_type
       where club_id = v_club_a
         -- Os nomes aqui têm de existir no catálogo padrão: `activity_type_id` é
         -- `not null`, e um nome que não casa deixa `v_type_id` nulo e derruba o
         -- seed inteiro. Foi o que aconteceu quando 'Campanha' passou a se chamar
         -- 'Campanha comunitária'.
         and name = case
               when v_name = 'Reunião ordinária' then 'Reunião ordinária'
               when v_name like 'Campanha%' then 'Campanha comunitária'
               else 'Evento do clube'
             end;

      insert into activity (club_id, activity_type_id, name, date, points)
      values (
        v_club_a, v_type_id, v_name, v_date,
        (select default_points from activity_type where id = v_type_id)
      )
      returning id into v_activity;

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
    end loop;

    -- ── Participações de um só associado ───────────────────────────────────
    --
    -- É o que antes era *lançamento avulso*. Continua na massa de propósito:
    -- ele é o caso extremo do formulário unificado — um participante marcado
    -- entre cinquenta — e é o que revela se a tela ficou boa para os dois usos
    -- ou só para o de marcar a reunião cheia.
    select id into v_solo
      from activity_type
     where club_id = v_club_a and name = 'Trazer associado novo';
    select id into v_member
      from member where club_id = v_club_a and first_name = 'Ana';

    -- `least(..., current_date)`: no ano em andamento, `v_start + 60` cairia no
    -- futuro. Participação com data futura não é estado que o clube produza — a
    -- ata é escrita depois da reunião —, e semeá-la faria a tela de
    -- desenvolvimento mostrar um caso que não existe em produção.
    insert into activity (club_id, activity_type_id, name, date, points, note)
    values (v_club_a, v_solo, 'Trazer associado novo',
            least(v_start + 60, current_date), 20,
            'trouxe o João Pereira')
    returning id into v_activity;

    insert into attendance (club_id, activity_id, member_id)
    values (v_club_a, v_activity, v_member);

    -- Participação de grupo pequeno, **com causa global**: cinco associados na
    -- mesma comissão. Antes eram cinco linhas de avulso repetindo o mesmo fato
    -- cinco vezes; hoje é uma participação com cinco presenças, e a observação
    -- é escrita uma vez só.
    select id into v_solo
      from activity_type
     where club_id = v_club_a and name = 'Participar de comissão';
    select id into v_cause from global_cause where name = 'Fome';

    insert into activity (
      club_id, activity_type_id, name, date, points, note, global_cause_id
    ) values (
      v_club_a, v_solo, 'Comissão da campanha do agasalho',
      least(v_start + 20, current_date), 15, 'comissão da campanha', v_cause
    )
    returning id into v_activity;

    insert into attendance (club_id, activity_id, member_id)
    select v_club_a, v_activity, m.id
      from (
        select id from member
         where club_id = v_club_a and active
         order by first_name limit 5
      ) m;
  end loop;

  -- ── Causa global nas campanhas ───────────────────────────────────────────
  --
  -- Nem toda participação tem causa — reunião ordinária não tem —, e é isso que
  -- a massa precisa mostrar: a tela e o extrato têm de ficar bons **com e sem**
  -- a causa preenchida. Semear todas seria esconder o caso mais comum.
  select id into v_cause from global_cause where name = 'Socorro em Catástrofes';
  update activity set global_cause_id = v_cause
   where club_id = v_club_a and name = 'Campanha do agasalho';

  select id into v_cause from global_cause where name = 'Juventude';
  update activity set global_cause_id = v_cause
   where club_id = v_club_a and name = 'Campanha do brinquedo';

  select id into v_cause from global_cause where name = 'Esforços Humanitários';
  update activity set global_cause_id = v_cause
   where club_id = v_club_a and name = 'Mutirão de doação de sangue';

  -- Uma participação cancelada: continua no histórico, não conta para ninguém.
  update activity
     set canceled_at = now()
   where id = (
     select id from activity
      where club_id = v_club_a and name = 'Jantar beneficente'
      order by date desc limit 1
   );

  -- ── O ano anterior fica encerrado ────────────────────────────────────────
  -- Precisa vir **depois** das participações: o gatilho que trava a escrita em
  -- ano encerrado recusaria tudo o que veio acima.
  insert into lions_year_status (club_id, lions_year, closed_at)
  values (v_club_a, v_year - 1, make_date(v_year, 6, 30) + interval '20 hours');
end;
$$;
