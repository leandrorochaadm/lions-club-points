-- ============================================================================
-- 0002 — Regras garantidas pelo banco
--
-- O banco é o **guardião** das regras; o `domain/` em Dart é a expressão delas
-- para a interface. A duplicação é intencional: o banco garante mesmo que o
-- app erre, e fecha o caminho do acesso direto à API.
--
-- Códigos de erro próprios, lidos por `core/error/error_mapper.dart`:
--   P0002 — escrita em ano leonístico encerrado
--   P0003 — clube bloqueado pelo administrador
-- ============================================================================

-- ── Ano encerrado trava a escrita ───────────────────────────────────────────

create or replace function assert_year_open()
returns trigger
language plpgsql
as $$
declare
  v_club_id     uuid;
  v_year        int;
  v_activity_id uuid;
  v_closed      timestamptz;
begin
  -- `NEW` não existe num gatilho de DELETE: referenciar seus campos ali é erro
  -- de execução, não nulo. Daí a separação explícita dos dois caminhos.
  if tg_op = 'DELETE' then
    v_club_id := old.club_id;
  else
    v_club_id := new.club_id;
  end if;

  -- O ano vem da própria linha quando ela tem data; da atividade, no caso da
  -- presença — que não tem data própria.
  if tg_table_name = 'attendance' then
    if tg_op = 'DELETE' then
      v_activity_id := old.activity_id;
    else
      v_activity_id := new.activity_id;
    end if;
    select a.lions_year into v_year
      from activity a
     where a.id = v_activity_id;
  -- O ano vem de `lions_year(date)`, e **não** de `new.lions_year`: num
  -- gatilho BEFORE INSERT a coluna gerada ainda não foi calculada, e vale
  -- `null`. A comparação `lions_year = null` não casa com nada, e a escrita em
  -- ano encerrado passaria sem erro nenhum — a trava simplesmente não valeria.
  elsif tg_op = 'DELETE' then
    v_year := lions_year(old.date);
  else
    v_year := lions_year(new.date);
  end if;

  select s.closed_at into v_closed
    from lions_year_status s
   where s.club_id = v_club_id
     and s.lions_year = v_year;

  if v_closed is not null then
    raise exception 'O ano % foi encerrado.', v_year
      using errcode = 'P0002';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create or replace trigger activity_year_open
  before insert or update or delete on activity
  for each row execute function assert_year_open();

create or replace trigger attendance_year_open
  before insert or update or delete on attendance
  for each row execute function assert_year_open();

-- ── Clube bloqueado não recebe escrita ──────────────────────────────────────

create or replace function assert_club_active()
returns trigger
language plpgsql
as $$
declare
  v_club_id uuid;
begin
  if tg_op = 'DELETE' then
    v_club_id := old.club_id;
  else
    v_club_id := new.club_id;
  end if;

  if exists (select 1 from club c where c.id = v_club_id and c.blocked_at is not null) then
    raise exception 'Clube bloqueado.' using errcode = 'P0003';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create or replace trigger activity_club_active
  before insert or update or delete on activity
  for each row execute function assert_club_active();

create or replace trigger attendance_club_active
  before insert or update or delete on attendance
  for each row execute function assert_club_active();

create or replace trigger member_club_active
  before insert or update or delete on member
  for each row execute function assert_club_active();

-- ── O slug nunca muda ───────────────────────────────────────────────────────

create or replace function assert_slug_immutable()
returns trigger
language plpgsql
as $$
begin
  if new.slug is distinct from old.slug then
    raise exception 'O endereço do clube não pode ser alterado.'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace trigger club_slug_immutable
  before update on club
  for each row execute function assert_slug_immutable();

-- ── Coerência do club_id nas tabelas filhas ─────────────────────────────────

-- `attendance.club_id` é redundante com `activity.club_id`. A redundância
-- serve à RLS uniforme; este gatilho impede que ela fique inconsistente e abra
-- um caminho de vazamento entre clubes.
create or replace function assert_attendance_club_matches()
returns trigger
language plpgsql
as $$
begin
  if new.club_id is distinct from (select a.club_id from activity a where a.id = new.activity_id)
     or new.club_id is distinct from (select m.club_id from member m where m.id = new.member_id) then
    raise exception 'Presença de outro clube.' using errcode = '42501';
  end if;
  return new;
end;
$$;

create or replace trigger attendance_club_matches
  before insert or update on attendance
  for each row execute function assert_attendance_club_matches();

-- ── Tipos de participação padrão ────────────────────────────────────────────

-- Um clube recém-criado já tem dez tipos disponíveis: o secretário lança a
-- primeira participação sem precisar criar nenhum, e a lista cobre o que um Lions
-- Clube faz num ano — da reunião semanal à campanha comunitária.
-- `security definer` é obrigatório aqui: o gatilho roda no cadastro do clube,
-- quando o presidente ainda não tem vínculo de acesso e `current_club_id()` é
-- nulo. Sem isso, a política de `activity_type` recusaria a inserção e o
-- cadastro inteiro falharia.
create or replace function seed_default_activity_types()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- **Dez tipos, e a escala não é arbitrária.**
  --
  -- Ela foi escolhida para que **ação extra pese mais que presença**: reunião vale
  -- 5, e organizar uma campanha vale 60. A consequência é a que o clube quis — num
  -- ano de 24 reuniões, quem só comparece soma ~155, e quem organiza duas campanhas
  -- e uma captação soma ~260. A escala oposta (reunião 10, campanha 30) invertia
  -- isso, e o prêmio de associado mais atuante ia para quem só aparece.
  --
  -- A taxa de câmbio, escrita para ser discutível: uma campanha vale 12 reuniões,
  -- uma captação vale 10, trazer um associado vale 8. O clube muda qualquer valor na
  -- tela de tipos, e nada aqui reescreve o que já foi lançado — a pontuação é
  -- copiada para a participação no momento do lançamento.
  --
  -- **Os três "eventos" se separam por onde aconteceram, e o valor segue o esforço**
  -- — não o tamanho da festa. O critério vem de uma observação do clube: o jantar do
  -- próprio clube todo mundo vai, porque é agradável, e há associado que aparece só
  -- nos jantares e falta às reuniões e às campanhas. Com o jantar valendo 15, seis
  -- deles davam 90 pontos, mais que ir a 17 reuniões (85) — o ranking premiava quem
  -- só comparece ao que é fácil.
  --
  -- Por isso 'Evento do clube' vale 5, o mesmo da reunião: é presença, e presença
  -- vale presença. Sair da cidade vale 30, porque exige tempo, estrada e dinheiro do
  -- próprio associado. O secretário decide com uma pergunta objetiva — saiu da
  -- cidade? —, e não julgando importância.
  --
  -- **Os três primeiros nomes são fixos por contrato**, não por gosto: o documento
  -- de requisitos promete que o clube nasce com Reunião ordinária, Evento e
  -- Campanha, e o atalho "+ NOVA REUNIÃO" procura o tipo pelo nome exato
  -- 'Reunião ordinária' (`StartQuickMeeting.defaultTypeName`). Renomeá-lo aqui faz
  -- o atalho cair no primeiro tipo da lista, criando uma "reunião" com outro nome e
  -- outra pontuação.
  --
  -- Dez, contra o teto de 20: sobram dez vagas para o clube criar as dele, e o
  -- gatilho do limite não interfere.
  insert into activity_type (club_id, name, description, default_points) values
    (new.id, 'Reunião ordinária',
     'Reunião regular do clube. Presença conta cheia, mesmo chegando atrasado.', 5),
    (new.id, 'Reunião de diretoria',
     'Reunião da diretoria do clube.', 3),
    (new.id, 'Evento do clube',
     'Jantar, bingo, confraternização ou aniversário do clube, na cidade.', 5),
    (new.id, 'Representação do clube',
     'Representou o clube em solenidade ou convite de outra entidade, na própria cidade.', 20),
    (new.id, 'Evento fora da cidade',
     'Viajou para representar o clube: visita a outro clube, evento distrital, convenção. Conte onde e o que houve.', 30),
    (new.id, 'Divulgação do Lions',
     'Divulgou o Lions em espaço público: feira, escola, praça. Conte onde, como e o impacto.', 30),
    (new.id, 'Formação leonística',
     'Concluiu curso, seminário ou capacitação do Lions.', 30),
    (new.id, 'Trazer associado novo',
     'Indicou um associado que efetivou o ingresso no clube.', 40),
    (new.id, 'Iniciativa criativa',
     'Algo criativo alinhado aos princípios e à missão do Lions. Conte onde, como e o impacto.', 40),
    (new.id, 'Captação de recursos',
     'Conseguiu dinheiro, insumos, produtos ou patrocínio para o clube. Conte onde, como e o impacto.', 50),
    (new.id, 'Campanha comunitária',
     'Criou, organizou e realizou campanha de caridade, voluntariado ou ação em prol da comunidade. Conte onde, como e o impacto.', 60);
  return new;
end;
$$;

create or replace trigger club_default_activity_types
  after insert on club
  for each row execute function seed_default_activity_types();

-- ── Mandato acompanha o acesso ──────────────────────────────────────────────

-- Conceder acesso registra o mandato do ano em andamento — é o que tira o
-- associado do ranking daquele ano. Revogar o acesso não apaga o mandato: o
-- vínculo cargo↔ano é histórico, e apagá-lo alteraria um ranking já apurado.
-- `security definer` pelo mesmo motivo do gatilho anterior: na concessão do
-- primeiro acesso, o vínculo que a política de `term` consulta ainda está sendo
-- criado.
create or replace function register_term_for_access()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_year int := lions_year(current_date);
begin
  insert into term (club_id, lions_year, role, member_id)
  values (new.club_id, v_year, new.role, new.member_id)
  on conflict (club_id, lions_year, role)
    do update set member_id = excluded.member_id;
  return new;
end;
$$;

create or replace trigger club_access_registers_term
  after insert or update of member_id on club_access
  for each row execute function register_term_for_access();
