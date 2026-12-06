-- ============================================================================
-- Teste de isolamento entre clubes e de leitura pública
--
-- É o critério de aceitação que ninguém verifica à mão: "um clube não vê dados
-- de outro". Uma refatoração de RLS o quebra em silêncio — nenhuma tela dá
-- erro, o vizinho simplesmente aparece.
--
-- **Não passa pelo Flutter nem por HTTP.** A política é uma cláusula do
-- Postgres; testá-la pela interface acrescentaria três camadas que podem
-- falhar por outro motivo e esconder a que interessa. Aqui a transação *é* a
-- sessão: `set local request.jwt.claims` faz `auth.uid()` responder o que o
-- caso precisa, e `set local role` troca de papel sem trocar de conexão.
--
-- Como rodar: `./tool/db_test.sh` (sobe esquema + massa e executa este arquivo).
--
-- ── Duas armadilhas que este arquivo evita de propósito ─────────────────────
--
-- **Falso verde por privilégio ausente.** Se `anon` não tiver `grant` de
-- tabela, toda leitura falha por permissão e o teste "passa" sem exercitar
-- política nenhuma. Por isso o shim concede privilégio amplo, como o Supabase,
-- e por isso cada bloco de recusa tem um **controle positivo** ao lado: se o
-- clube próprio também não aparecesse, o verde não valeria nada.
--
-- **Recusa pelo motivo errado.** Recusar é fácil; recusar por RLS é o que se
-- quer. Os blocos que esperam erro capturam o `errcode` específico
-- (`insufficient_privilege`, `P0002`, `P0003`) e deixam qualquer outro subir.
--
-- Toda asserção falha com `raise exception 'FALHOU: ...'`. O `psql` roda com
-- `ON_ERROR_STOP=1`, então a primeira falha encerra o arquivo com status
-- diferente de zero e barra o CI.
-- ============================================================================

begin;

-- ============================================================================
-- Massa do teste
--
-- O `seed.sql` cria os dois clubes e os associados, mas **não** cria contas:
-- só o provedor de autenticação cria conta, e o seed não o alcança. As contas
-- e os vínculos de acesso nascem aqui, e a transação termina em `rollback` —
-- nada disso sobrevive ao teste.
-- ============================================================================

do $$
declare
  v_club_a  uuid;
  v_club_b  uuid;
  v_year    int := lions_year(current_date);
  v_user_a  uuid := gen_random_uuid();
  v_user_b  uuid := gen_random_uuid();
  v_admin   uuid := gen_random_uuid();
  v_mem_a   uuid;
  v_mem_b   uuid;
  v_left    uuid;
  v_activity_b uuid;
begin
  select id into v_club_a from club where slug = 'modelo-7k2m';
  select id into v_club_b from club where slug = 'vizinho-3p9x';

  if v_club_a is null or v_club_b is null then
    raise exception
      'FALHOU: a massa de `seed.sql` não está aplicada — os dois clubes são o '
      'objeto do teste de isolamento.';
  end if;

  insert into auth.users (id, email) values
    (v_user_a, 'presidente.a@exemplo.test'),
    (v_user_b, 'presidente.b@exemplo.test'),
    (v_admin,  'admin@exemplo.test');

  -- O acesso vai para quem **já é** presidente do ano no `seed.sql` (Maria
  -- Silva). O gatilho `club_access_registers_term` grava o mandato do ano ao
  -- conceder acesso; apontar para outro associado trocaria a diretoria e
  -- mudaria o ranking semeado, tirando o chão dos casos de leitura pública.
  select id into v_mem_a
    from member
   where club_id = v_club_a and first_name = 'Maria' and last_name = 'Silva';
  select id into v_mem_b
    from member
   where club_id = v_club_b and first_name = 'Joana' and last_name = 'Ribeiro';

  -- Quem saiu do clube: fora do ranking, logo sem extrato público.
  select id into v_left
    from member
   where club_id = v_club_a and first_name = 'Pedro' and last_name = 'Lima';

  -- Uma atividade no clube B, alvo do caso de presença cruzada. O `seed.sql`
  -- não lança atividade para o clube B — ele existe lá só como clube vizinho —
  -- e sem alvo aquele caso passaria sem exercitar nada.
  insert into activity (club_id, activity_type_id, name, date, points)
  select v_club_b, t.id, 'Reunião do vizinho', current_date, 10
    from activity_type t
   where t.club_id = v_club_b
   limit 1
  returning id into v_activity_b;

  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_mem_a, v_user_a),
    (v_club_b, 'president', v_mem_b, v_user_b);

  insert into platform_admin (user_id) values (v_admin);

  -- As variáveis de sessão são a única forma de os blocos seguintes conhecerem
  -- os identificadores: já rodando como `authenticated` do clube A, uma
  -- consulta a `club` pelo slug do clube B devolveria vazio — que é justamente
  -- o que o teste quer provar, e não pode ser a fonte do dado.
  perform set_config('test.club_a', v_club_a::text, true);
  perform set_config('test.club_b', v_club_b::text, true);
  perform set_config('test.user_a', v_user_a::text, true);
  perform set_config('test.user_b', v_user_b::text, true);
  perform set_config('test.admin',  v_admin::text,  true);
  perform set_config('test.mem_b',  v_mem_b::text,  true);
  perform set_config('test.activity_b', v_activity_b::text, true);
  perform set_config('test.left',   v_left::text,   true);
  perform set_config('test.year',   v_year::text,   true);
end;
$$;

-- ============================================================================
-- Grupo 1 — O clube A, autenticado, não alcança o clube B
-- ============================================================================

select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.user_a'))::text,
  true
);
set local role authenticated;

-- ── Controle positivo ───────────────────────────────────────────────────────
--
-- Vem primeiro de propósito: se o próprio clube não aparecesse, todo "não vê o
-- vizinho" abaixo passaria por engano.
do $$
declare n int;
begin
  if current_club_id() <> current_setting('test.club_a')::uuid then
    raise exception 'FALHOU: `current_club_id()` não resolveu o clube da sessão.';
  end if;

  select count(*) into n from club where id = current_setting('test.club_a')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: a sessão não lê o próprio clube (% linha(s)).', n;
  end if;

  select count(*) into n from member where club_id = current_setting('test.club_a')::uuid;
  if n = 0 then
    raise exception
      'FALHOU: a sessão não lê associado nenhum do próprio clube — o teste de '
      'isolamento passaria por falta de privilégio, não por política.';
  end if;
end;
$$;

-- ── Leitura do clube vizinho ────────────────────────────────────────────────

do $$
declare
  t text;
  n int;
  v_b uuid := current_setting('test.club_b')::uuid;
begin
  -- `club` fica de fora do laço: é o próprio clube, e não tem coluna `club_id`.
  select count(*) into n from club where id = v_b;
  if n <> 0 then
    raise exception 'FALHOU: a sessão do clube A leu o cadastro do clube B.';
  end if;

  foreach t in array array[
    'member', 'term', 'activity_type', 'activity', 'attendance',
    'lions_year_status', 'club_access', 'audit_log'
  ] loop
    execute format('select count(*) from %I where club_id = $1', t)
       into n using v_b;
    if n <> 0 then
      raise exception
        'FALHOU: a sessão do clube A leu % linha(s) de `%` do clube B.', n, t;
    end if;
  end loop;
end;
$$;

-- `platform_admin` não tem `club_id`: a política exige *ser* administrador, e
-- quem não é não enxerga sequer que existe administrador.
do $$
declare n int;
begin
  select count(*) into n from platform_admin;
  if n <> 0 then
    raise exception 'FALHOU: a sessão do clube A leu a lista de administradores.';
  end if;
  if is_platform_admin() then
    raise exception 'FALHOU: presidente de clube passou por administrador da plataforma.';
  end if;
end;
$$;

-- ── Escrita no clube vizinho ────────────────────────────────────────────────
--
-- `insert` é recusado pela cláusula `with check` e levanta 42501. `update` e
-- `delete` **não dão erro**: a cláusula `using` filtra a linha antes, e a
-- operação atinge zero linhas. Confundir os dois é o erro clássico — daí a
-- asserção ser sobre a contagem de linhas afetadas, e não sobre exceção.

do $$
begin
  insert into member (club_id, first_name, last_name)
  values (current_setting('test.club_b')::uuid, 'Invasor', 'Silva');
  raise exception 'FALHOU: a sessão do clube A inseriu associado no clube B.';
exception
  when insufficient_privilege then null;   -- 42501, o esperado
end;
$$;

do $$
declare n int;
begin
  update member set first_name = 'Renomeado'
   where club_id = current_setting('test.club_b')::uuid;
  get diagnostics n = row_count;
  if n <> 0 then
    raise exception 'FALHOU: a sessão do clube A alterou % associado(s) do clube B.', n;
  end if;

  delete from member where club_id = current_setting('test.club_b')::uuid;
  get diagnostics n = row_count;
  if n <> 0 then
    raise exception 'FALHOU: a sessão do clube A apagou % associado(s) do clube B.', n;
  end if;
end;
$$;

-- Presença apontando para atividade do vizinho: aqui não é só a RLS. O
-- `club_id` seria o do clube A (para passar pela política) e o `activity_id` o
-- do clube B — a incoerência é barrada pelo gatilho
-- `attendance_club_matches`, que também responde 42501.
do $$
declare
  v_activity uuid := current_setting('test.activity_b')::uuid;
  v_member   uuid;
begin
  select id into v_member from member
   where club_id = current_setting('test.club_a')::uuid and active limit 1;

  insert into attendance (club_id, activity_id, member_id)
  values (current_setting('test.club_a')::uuid, v_activity, v_member);
  raise exception
    'FALHOU: presença registrada em atividade de outro clube.';
exception
  when insufficient_privilege then null;   -- 42501, o esperado
end;
$$;

-- Controle positivo da escrita: no próprio clube, o mesmo `insert` funciona.
do $$
declare n int;
begin
  insert into member (club_id, first_name, last_name)
  values (current_setting('test.club_a')::uuid, 'Associado', 'DeTeste');
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception
      'FALHOU: a sessão não consegue escrever no próprio clube — as recusas '
      'acima não provam nada.';
  end if;
  delete from member
   where club_id = current_setting('test.club_a')::uuid
     and first_name = 'Associado' and last_name = 'DeTeste';
end;
$$;

-- ── Travas de escrita que não são RLS ───────────────────────────────────────

-- Ano encerrado: o `seed.sql` encerra o ano anterior.
do $$
declare v_type uuid;
begin
  select id into v_type from activity_type
   where club_id = current_setting('test.club_a')::uuid limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (
    current_setting('test.club_a')::uuid, v_type, 'Retroativa',
    make_date(current_setting('test.year')::int - 1, 8, 15), 10
  );
  raise exception 'FALHOU: atividade lançada em ano encerrado.';
exception
  when sqlstate 'P0002' then null;   -- YearClosed, o esperado
end;
$$;

-- Reabrir o ano é do administrador da plataforma, não do clube: a cláusula
-- `with check` da política do clube exige que o ano continue encerrado.
do $$
declare n int;
begin
  update lions_year_status
     set closed_at = null, reopened_at = now()
   where club_id = current_setting('test.club_a')::uuid
     and lions_year = current_setting('test.year')::int - 1;
  raise exception 'FALHOU: o clube reabriu um ano encerrado sozinho.';
exception
  when insufficient_privilege then null;   -- 42501, o esperado
end;
$$;

-- Slug imutável: o link divulgado no WhatsApp nunca muda.
do $$
begin
  update club set slug = 'outro-endereco-9z9z'
   where id = current_setting('test.club_a')::uuid;
  raise exception 'FALHOU: o slug do clube foi alterado.';
exception
  when check_violation then null;   -- 23514, o esperado
end;
$$;

-- Clube bloqueado trava a escrita. O bloqueio fica dentro de um `savepoint`
-- porque valeria para todos os casos seguintes.
savepoint antes_do_bloqueio;

do $$
begin
  update club set blocked_at = now() where id = current_setting('test.club_a')::uuid;

  insert into member (club_id, first_name, last_name)
  values (current_setting('test.club_a')::uuid, 'Durante', 'Bloqueio');
  raise exception 'FALHOU: associado cadastrado em clube bloqueado.';
exception
  when sqlstate 'P0003' then null;   -- ClubBlocked, o esperado
end;
$$;

rollback to savepoint antes_do_bloqueio;

-- ============================================================================
-- Grupo 2 — O visitante anônimo não enxerga tabela alguma
--
-- É o que mantém o slug não-enumerável: se `select` anônimo funcionasse em
-- `club`, qualquer pessoa listaria todos os clubes da plataforma e o sufixo
-- aleatório perderia a função.
-- ============================================================================

reset role;
select set_config('request.jwt.claims', null, true);
set local role anon;

do $$
declare
  t text;
  n int;
begin
  foreach t in array array[
    -- `global_cause` fica **de fora de propósito**: ela é a única tabela que o
    -- visitante anônimo pode ler, porque a tabela de pontos e o extrato
    -- públicos citam a causa. O caso dela é adiante, e é positivo.
    'club', 'member', 'club_access', 'term', 'activity_type',
    'activity', 'attendance', 'lions_year_status',
    'platform_admin', 'audit_log'
  ] loop
    execute format('select count(*) from %I', t) into n;
    if n <> 0 then
      raise exception
        'FALHOU: o visitante anônimo leu % linha(s) de `%`.', n, t;
    end if;
  end loop;
end;
$$;

-- O cálculo interno não é público: chamá-lo direto com um `club_id` adivinhado
-- contornaria a exigência do slug.
do $$
begin
  perform * from club_ranking(
    current_setting('test.club_a')::uuid,
    current_setting('test.year')::int
  );
  raise exception 'FALHOU: o visitante anônimo chamou `club_ranking` direto.';
exception
  when insufficient_privilege then null;   -- 42501, o esperado
end;
$$;

-- ── Leitura pública, só pelo slug ───────────────────────────────────────────

do $$
declare n int;
begin
  -- Controle positivo: com o slug certo, o ranking sai.
  select count(*) into n
    from public_ranking('modelo-7k2m', current_setting('test.year')::int);
  if n = 0 then
    raise exception
      'FALHOU: o ranking público não devolveu linha alguma com o slug certo — '
      'as recusas abaixo passariam por engano.';
  end if;

  select count(*) into n from public_club('modelo-7k2m');
  if n <> 1 then
    raise exception 'FALHOU: `public_club` não resolveu o slug certo.';
  end if;

  -- Slug inexistente devolve vazio, não erro: erro diferenciaria "não existe"
  -- de "existe e está vazio", e daria uma pista a quem varre endereços.
  select count(*) into n from public_club('lions-clube-inventado-0000');
  if n <> 0 then
    raise exception 'FALHOU: slug inexistente devolveu dado de clube.';
  end if;

  select count(*) into n
    from public_ranking('lions-clube-inventado-0000', current_setting('test.year')::int);
  if n <> 0 then
    raise exception 'FALHOU: slug inexistente devolveu ranking.';
  end if;
end;
$$;

-- Extrato público só de quem está no ranking daquele ano.
do $$
declare n int;
begin
  -- Quem saiu do clube não tem extrato público.
  select count(*) into n
    from public_statement(
      'modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.left')::uuid
    );
  if n <> 0 then
    raise exception
      'FALHOU: o extrato público expôs quem saiu do clube (% linha(s)).', n;
  end if;

  select count(*) into n
    from public_statement_header(
      'modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.left')::uuid
    );
  if n <> 0 then
    raise exception 'FALHOU: o cabeçalho do extrato público expôs quem saiu do clube.';
  end if;

  -- Associado do clube B, pedido pelo slug do clube A: o identificador é o de
  -- outro clube e não está no ranking deste, então não há extrato.
  select count(*) into n
    from public_statement(
      'modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.mem_b')::uuid
    );
  if n <> 0 then
    raise exception
      'FALHOU: o extrato público do clube A devolveu dado de associado do clube B.';
  end if;
end;
$$;

-- Clube bloqueado sai do ar sem revelar que o endereço existe.
reset role;
savepoint antes_do_bloqueio_publico;
update club set blocked_at = now() where slug = 'modelo-7k2m';
set local role anon;

do $$
declare n int;
begin
  select count(*) into n from public_club('modelo-7k2m');
  if n <> 0 then
    raise exception 'FALHOU: clube bloqueado continuou visível na leitura pública.';
  end if;
  select count(*) into n
    from public_ranking('modelo-7k2m', current_setting('test.year')::int);
  if n <> 0 then
    raise exception 'FALHOU: o ranking de clube bloqueado continuou público.';
  end if;
end;
$$;

reset role;
rollback to savepoint antes_do_bloqueio_publico;

-- ============================================================================
-- Grupo 3 — Nenhuma função de escrita é alcançável pelo visitante
--
-- Este caso é **estrutural**, e não sobre uma chamada: o Postgres concede
-- `execute` a `PUBLIC` em toda função nova, e a 0005 revoga só o que existia
-- quando ela rodou. Cada migration posterior que cria função reabre a porta em
-- silêncio, e nenhum teste de comportamento pega isso — só uma varredura do
-- catálogo, que passa a valer para as funções que ainda não foram escritas.
-- ============================================================================

do $$
declare
  v_leaked text;
begin
  select string_agg(
           p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')',
           ', ' order by p.proname
         )
    into v_leaked
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and has_function_privilege('anon', p.oid, 'execute')
     and p.proname not in (
       -- A lista da 0005: leitura pública, que exige o slug.
       'public_club', 'public_ranking', 'public_years', 'public_points_table',
       'public_year_status', 'public_statement', 'public_statement_header',
       -- Cálculo de data, sem acesso a dado.
       'lions_year',
       -- City club lookup (0021): `anon` needs it because whoever asks to sign
       -- up has not signed in yet. It returns only `id` and `name`, one city at
       -- a time, and requires the city IBGE code.
       'clubs_in_city',
       -- Membership request (0022): `anon` needs it because whoever asks to
       -- sign up has not signed in yet. It only writes one `pending` request,
       -- returns only the outcome and reads nothing back.
       'submit_membership_request',
       -- Membership request notice (0027): `anon` needs it because whoever has a
       -- request has no account yet. It answers only to the right WhatsApp and
       -- password, and returns only the status.
       'membership_request_sign_in_status',
       -- Access link redemption (0029): `anon` needs it because whoever opens
       -- the link has no account yet. It requires the 256-bit token that only
       -- the board handed out, returns only the outcome and reads nothing back.
       'redeem_access_link',
       -- Access link preview (0032): `anon` needs it because whoever opens
       -- the link has no account yet. It requires the 256-bit token, returns
       -- only the status and writes nothing.
       'access_link_preview',
       -- Prévia do convite: `anon` **precisa** alcançá-la, porque quem abre o
       -- link ainda não tem conta. É deliberadamente pobre — responde sobre um
       -- código por vez, nunca lista, e o código tem seis caracteres num
       -- alfabeto de 31 justamente porque ela é um oráculo exposto.
       'invite_preview'
     );

  if v_leaked is not null then
    raise exception
      'FALHOU: o visitante anônimo pode executar função fora da leitura '
      'pública: %', v_leaked;
  end if;
end;
$$;

-- ── A trava, e não só o estado de hoje ──────────────────────────────────────
--
-- O caso acima confere o que **já existe**. Este confere o que **vai existir**:
-- cria uma função aqui, depois de todas as migrations, e exige que ela nasça
-- fechada. É o caso que prova que a próxima migration não repete a falha.
--
-- Precisa de duas vias fechadas, e é fácil fechar só uma: o Postgres concede
-- `execute` a `PUBLIC` por padrão, e o Supabase concede a `anon`
-- **nominalmente**, além disso. Revogar de `PUBLIC` e parar aí deixa a porta
-- aberta — foi exatamente o primeiro erro da 0010.
create function canario_do_teste()
returns int
language sql
immutable
as $$ select 1 $$;

do $$
begin
  if has_function_privilege('anon', 'canario_do_teste()', 'execute') then
    raise exception
      'FALHOU: função criada depois das migrations nasceu executável por '
      '`anon` — a trava de privilégio padrão não está fechando as duas vias '
      '(`public` e o `grant` nominal).';
  end if;
end;
$$;

drop function canario_do_teste();

-- ============================================================================
-- Grupo 4 — O administrador da plataforma alcança os dois clubes
--
-- É o contrapeso: as três ações excepcionais (bloquear clube, reabrir ano,
-- devolver acesso) existem justamente para atravessar o isolamento, e um
-- `current_club_id()` nulo não pode barrá-las.
-- ============================================================================

select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.admin'))::text,
  true
);
set local role authenticated;

do $$
declare n int;
begin
  if not is_platform_admin() then
    raise exception 'FALHOU: a conta de administrador não foi reconhecida.';
  end if;

  -- Sem vínculo de acesso, `current_club_id()` é nulo — e ainda assim os dois
  -- clubes precisam aparecer.
  if current_club_id() is not null then
    raise exception 'FALHOU: o administrador não deveria ter clube próprio.';
  end if;

  select count(*) into n from club
   where id in (
     current_setting('test.club_a')::uuid,
     current_setting('test.club_b')::uuid
   );
  if n <> 2 then
    raise exception
      'FALHOU: o administrador enxergou % clube(s) dos dois esperados.', n;
  end if;

  -- **A contagem de associados, que a lista do painel mostra.** É consulta
  -- direta a `member`, sob RLS — e a política `member_all` sozinha exige
  -- `club_id = current_club_id()`, que é nulo aqui. Sem a `member_read_admin`
  -- da `0018` isto devolve zero, calado: a tela dizia "0 associados" em todos
  -- os clubes e ninguém via erro nenhum.
  select count(*) into n from member
   where club_id = current_setting('test.club_a')::uuid;
  if n = 0 then
    raise exception
      'FALHOU: o administrador não enxergou associado nenhum do clube A.';
  end if;

  -- E enxergar não é poder mexer: `member_read_admin` é `for select`, de
  -- propósito. O painel nunca altera o quadro social — as ações dele são sobre
  -- acesso, bloqueio e ano.
  begin
    update member set last_name = 'NAO DEVIA'
     where club_id = current_setting('test.club_a')::uuid;
    get diagnostics n = row_count;
    if n > 0 then
      raise exception
        'FALHOU: o administrador alterou % associado(s) — a leitura virou escrita.', n;
    end if;
  exception
    when insufficient_privilege then null;  -- recusado, que é o esperado
  end;

  -- Reabrir o ano encerrado: o que o clube não pode fazer sozinho.
  update lions_year_status
     set closed_at = null, reopened_at = now(), reopened_by = auth.uid()
   where club_id = current_setting('test.club_a')::uuid
     and lions_year = current_setting('test.year')::int - 1;
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'FALHOU: o administrador não conseguiu reabrir o ano encerrado.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- ============================================================================
-- Grupo 5 — O cadastro por convite, do link ao segundo dirigente
--
-- Substitui o grupo do cadastro em uma etapa, que a `0014` encerrou. O que só a
-- execução prova: que o convite é de uso único, que a recusa não deixa nada
-- para trás, que o fundador escolhe o próprio cargo, e que a prévia não conta
-- a um estranho o que ele não precisa saber.
--
-- Os `raise exception 'FALHOU: ...'` seguem a convenção do arquivo; os blocos
-- de recusa capturam o `errcode` específico e deixam qualquer outro subir, para
-- que "recusou" nunca seja confundido com "recusou pelo motivo errado".
-- ============================================================================

reset role;
select set_config('request.jwt.claims', null, true);

-- Três contas, como o provedor de autenticação as cria: fundador, segundo
-- dirigente, e um terceiro que serve de estranho nos casos de prévia.
insert into auth.users (id, email, aud, role, is_sso_user, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000c1', 'fundador@clube.invalid',
   'authenticated', 'authenticated', false, false),
  ('00000000-0000-0000-0000-0000000000c2', 'parceiro@clube.invalid',
   'authenticated', 'authenticated', false, false),
  ('00000000-0000-0000-0000-0000000000c3', 'estranho@clube.invalid',
   'authenticated', 'authenticated', false, false),
  ('00000000-0000-0000-0000-0000000000c4', 'sem-clube@clube.invalid',
   'authenticated', 'authenticated', false, false);

-- Os convites que o administrador emitiria no SQL Editor, mais os dois casos
-- de borda que precisam existir prontos.
insert into club_invite (code, kind, note, expires_at, revoked_at) values
  ('LIONS-AAAAAA', 'founder', 'fundador do teste', now() + interval '30 days', null),
  ('LIONS-BBBBBB', 'founder', 'primeiro do sem-clube', now() + interval '30 days', null),
  ('LIONS-CCCCCC', 'founder', 'segundo do sem-clube', now() + interval '30 days', null),
  ('LIONS-DDDDDD', 'founder', 'vencido', now() - interval '1 day', null),
  ('LIONS-EEEEEE', 'founder', 'revogado', now() + interval '30 days', now());

-- ── A prévia, vista pelo visitante anônimo ──────────────────────────────────
--
-- É como a tela do convite a consulta: quem abre o link ainda não tem conta.

set local role anon;

do $$
declare v jsonb;
begin
  v := invite_preview('LIONS-AAAAAA');
  if v ->> 'status' <> 'valid' then
    raise exception 'FALHOU: convite em circulação não veio como válido: %', v;
  end if;
  if v ->> 'kind' <> 'founder' then
    raise exception 'FALHOU: a prévia não disse que o convite é de fundador.';
  end if;
  -- Convite `founder` não define cargo: quem aceita escolhe.
  if v ->> 'role' is not null then
    raise exception 'FALHOU: convite de fundador chegou com cargo definido.';
  end if;

  -- Código inexistente e código revogado respondem **igual**, de propósito:
  -- separá-los confirmaria a um estranho que aquele código existiu um dia.
  if invite_preview('LIONS-ZZZZZZ') ->> 'status' <> 'unknown' then
    raise exception 'FALHOU: código inexistente não veio como desconhecido.';
  end if;
  if invite_preview('LIONS-EEEEEE') ->> 'status' <> 'unknown' then
    raise exception
      'FALHOU: convite revogado se distinguiu do inexistente — a diferença '
      'confirma a um estranho que o código existiu.';
  end if;

  if invite_preview('LIONS-DDDDDD') ->> 'status' <> 'expired' then
    raise exception 'FALHOU: convite vencido não veio como vencido.';
  end if;

  -- Nenhum dos estados de recusa conta de que clube se tratava.
  if invite_preview('LIONS-DDDDDD') ? 'club_name'
     or invite_preview('LIONS-EEEEEE') ? 'club_id' then
    raise exception
      'FALHOU: a prévia entregou dados do clube a quem não vai prosseguir.';
  end if;

  -- Espaço e minúscula no meio do caminho não podem invalidar o convite: o
  -- código viaja no link, mas às vezes é colado à mão.
  if invite_preview('  lions-aaaaaa ') ->> 'status' <> 'valid' then
    raise exception 'FALHOU: a prévia não normalizou o código recebido.';
  end if;
end;
$$;

reset role;

-- ── O aceite do convite de fundador ─────────────────────────────────────────

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c1')::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  -- **O fundador escolhe o próprio cargo.** Aqui ele é secretário, que é o
  -- caso comum em clube pequeno: quem opera o sistema não é o presidente.
  v := accept_invite('LIONS-AAAAAA', 'Ana', 'Souza', '(69) 99999-0101', 'secretary');

  if v ->> 'kind' <> 'founder' or v ->> 'role' <> 'secretary' then
    raise exception 'FALHOU: o aceite não devolveu o convite de fundador: %', v;
  end if;
  if v ->> 'club_id' is not null then
    raise exception
      'FALHOU: o aceite do fundador devolveu clube — ele ainda não existe.';
  end if;
end;
$$;

-- As recusas do aceite vêm de **outra** conta, e não é detalhe de arranjo: a
-- conta que acabou de reivindicar um convite `founder` já é barrada por
-- `P0004` antes de o código ser sequer olhado. Repetir com ela provaria a
-- trava errada.
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
begin
  -- Uso único: a segunda chamada é recusada, senão dois aceites concorrentes
  -- criariam dois vínculos.
  begin
    perform accept_invite('LIONS-AAAAAA', 'Outra', 'Pessoa', '69999990199', 'president');
    raise exception 'FALHOU: o mesmo convite foi aceito duas vezes.';
  exception
    when sqlstate 'P0006' then null;
  end;

  -- Vencido e revogado são recusados no aceite, e não só na prévia: a prévia é
  -- conveniência da tela, a recusa é a garantia.
  begin
    perform accept_invite('LIONS-DDDDDD', 'Bia', 'Alves', '69999990198', 'president');
    raise exception 'FALHOU: um convite vencido foi aceito.';
  exception
    when sqlstate 'P0006' then null;
  end;
  begin
    perform accept_invite('LIONS-EEEEEE', 'Bia', 'Alves', '69999990198', 'president');
    raise exception 'FALHOU: um convite revogado foi aceito.';
  exception
    when sqlstate 'P0006' then null;
  end;

  -- Convite `founder` sem cargo escolhido: a tela pergunta, e o banco cobra.
  begin
    perform accept_invite('LIONS-CCCCCC', 'Bia', 'Alves', '69999990198', null);
    raise exception 'FALHOU: um fundador entrou sem cargo definido.';
  exception
    when sqlstate '22023' then null;
  end;
end;
$$;

reset role;

do $$
declare v club_invite;
begin
  select * into v from club_invite where code = 'LIONS-AAAAAA';

  if v.claimed_by <> '00000000-0000-0000-0000-0000000000c1'::uuid then
    raise exception 'FALHOU: o convite não ficou com quem o aceitou.';
  end if;
  if v.role <> 'secretary' then
    raise exception 'FALHOU: o cargo escolhido no aceite não foi gravado.';
  end if;
  -- Os dados moram na linha do convite, e não na metadata da conta — que o
  -- próprio interessado poderia reescrever entre uma etapa e outra.
  if v.first_name <> 'Ana' or v.last_name <> 'Souza' then
    raise exception 'FALHOU: o nome não foi gravado na linha do convite.';
  end if;
  -- Só dígitos: a máscara da tela não pode virar duplicata no banco.
  if v.whatsapp <> '69999990101' then
    raise exception 'FALHOU: o WhatsApp não foi normalizado: %', v.whatsapp;
  end if;
  -- A recusa da segunda chamada não deixou rastro na linha.
  if v.club_id is not null then
    raise exception 'FALHOU: o convite foi carimbado antes de o clube existir.';
  end if;
end;
$$;

-- ── A prévia depois do aceite: quem é o dono, e quem não é ──────────────────

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c1')::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  -- É a retomada de quem fechou a aba no meio: a tela mostra "Continuar", e o
  -- clube nulo é o que diz que o destino é o cadastro do clube.
  v := invite_preview('LIONS-AAAAAA');
  if v ->> 'status' <> 'claimed_by_me' then
    raise exception 'FALHOU: o dono do convite não se reconheceu nele: %', v;
  end if;
  if v ->> 'club_id' is not null then
    raise exception
      'FALHOU: a prévia disse que o clube já existe — o botão levaria ao lugar errado.';
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  -- Para qualquer outra conta é só "já foi usado" — sem dizer por quem.
  v := invite_preview('LIONS-AAAAAA');
  if v ->> 'status' <> 'claimed' then
    raise exception 'FALHOU: um estranho viu o convite como algo além de usado: %', v;
  end if;
  if v ? 'club_name' or v ? 'club_id' then
    raise exception 'FALHOU: a prévia entregou dados a quem não é o dono.';
  end if;
end;
$$;

-- ── O cadastro do clube exige o convite reivindicado ────────────────────────

do $$
begin
  -- O terceiro tem conta, mas nenhum convite: não funda clube.
  begin
    perform register_club(
      'Lions Clube Sem Convite', 'Ji-Paraná', 'RO', 'A', 'LD-4',
      '11111111000191', 'Rua Sem Convite, 1', 'lions-clube-sem-convite-1a1a'
    );
    raise exception 'FALHOU: uma conta sem convite cadastrou um clube.';
  exception
    when sqlstate 'P0006' then null;
  end;
end;
$$;

reset role;

do $$
declare n int;
begin
  select count(*) into n from club where cnpj = '11111111000191';
  if n <> 0 then
    raise exception 'FALHOU: o clube do cadastro recusado ficou no banco.';
  end if;
end;
$$;

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c1')::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  v := register_club(
    'Lions Clube do Teste', 'Ji-Paraná', 'RO', 'A', 'LD-4',
    '99888777000166', 'Rua do Teste, 1', 'lions-clube-do-teste-9z9z'
  );

  perform set_config('test.club_novo', v -> 'club' ->> 'id', true);
  perform set_config('test.partner',   v -> 'partner_invite' ->> 'code', true);

  -- O convite do outro dirigente sai do mesmo cadastro, já com o cargo oposto
  -- ao do fundador: é ele que o presidente vai copiar e mandar no WhatsApp.
  if v -> 'partner_invite' ->> 'role' <> 'president' then
    raise exception
      'FALHOU: o convite emitido não é do cargo oposto ao do fundador: %',
      v -> 'partner_invite';
  end if;

  -- Mesmo convite não funda dois clubes: o carimbo do `club_id` fecha isso.
  begin
    perform register_club(
      'Lions Clube Bis', 'Ji-Paraná', 'RO', 'A', 'LD-4',
      '22222222000191', 'Rua Bis, 2', 'lions-clube-bis-2b2b'
    );
    raise exception 'FALHOU: a mesma conta cadastrou um segundo clube.';
  exception
    when sqlstate 'P0004' then null;
  end;
end;
$$;

reset role;

do $$
declare
  n      int;
  v_club uuid := current_setting('test.club_novo')::uuid;
  v      club;
begin
  select * into v from club where id = v_club;

  -- O fundador escolheu secretário: é o par de colunas dele que nasce
  -- preenchido. O do presidente fica vazio até o convite `partner` ser aceito.
  if v.secretary_name <> 'Ana Souza' or v.secretary_whatsapp <> '69999990101' then
    raise exception 'FALHOU: o clube não guardou o fundador no cargo dele.';
  end if;
  if v.president_name <> '' or v.president_whatsapp <> '' then
    raise exception
      'FALHOU: o clube nasceu com um presidente que ninguém cadastrou.';
  end if;

  select count(*) into n
    from club_access ca
   where ca.club_id = v_club and ca.role = 'secretary'
     and ca.auth_user_id = '00000000-0000-0000-0000-0000000000c1'::uuid;
  if n <> 1 then
    raise exception 'FALHOU: o fundador ficou sem vínculo com o clube.';
  end if;

  -- O mandato sai por gatilho, e é ele que tira o dirigente do ranking. Um só:
  -- o outro cargo ainda não tem ninguém.
  select count(*) into n from term where club_id = v_club;
  if n <> 1 then
    raise exception 'FALHOU: o cadastro registrou % mandato(s), esperado 1.', n;
  end if;

  if (select club_id from club_invite where code = 'LIONS-AAAAAA') is distinct from v_club then
    raise exception 'FALHOU: o convite do fundador não foi carimbado com o clube.';
  end if;

  -- Um único convite `partner` pendente, e o índice parcial é quem garante.
  select count(*) into n
    from club_invite
   where club_id = v_club and kind = 'partner'
     and claimed_at is null and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: há % convite(s) de parceiro pendentes, esperado 1.', n;
  end if;
end;
$$;

-- ── O segundo dirigente ─────────────────────────────────────────────────────

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  -- A prévia do convite `partner` diz o clube: é assim que a pessoa confirma
  -- que abriu o link certo.
  v := invite_preview(current_setting('test.partner'));
  if v ->> 'status' <> 'valid' or v ->> 'club_name' <> 'Lions Clube do Teste' then
    raise exception 'FALHOU: a prévia do convite de parceiro não mostrou o clube: %', v;
  end if;
  if v ->> 'role' <> 'president' then
    raise exception 'FALHOU: o cargo do convite de parceiro não veio na prévia.';
  end if;

  -- Nome completo igual ao do fundador colide com `unique (club_id,
  -- first_name, last_name)`. A transação inteira volta atrás e o convite
  -- continua reivindicável: a pessoa corrige o nome e tenta de novo.
  begin
    perform accept_invite(current_setting('test.partner'), 'Ana', 'Souza',
                          '69999990103', null);
    raise exception 'FALHOU: dois associados com o mesmo nome completo entraram no clube.';
  exception
    when unique_violation then null;
  end;
end;
$$;

reset role;

do $$
begin
  if (select claimed_at from club_invite
       where code = current_setting('test.partner')) is not null then
    raise exception
      'FALHOU: o convite ficou gasto depois de uma recusa — a pessoa não teria '
      'como corrigir o nome e tentar de novo.';
  end if;
end;
$$;

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c2')::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  -- O cargo vem do convite: o que a pessoa mandar é ignorado.
  v := accept_invite(current_setting('test.partner'), 'Carlos', 'Lima',
                     '(69) 99999-0102', 'secretary');
  if v ->> 'role' <> 'president' then
    raise exception
      'FALHOU: o aceite usou o cargo enviado pelo aplicativo em vez do cargo '
      'do convite: %', v;
  end if;
end;
$$;

reset role;

do $$
declare
  n      int;
  v_club uuid := current_setting('test.club_novo')::uuid;
  v      club;
begin
  select * into v from club where id = v_club;

  if v.president_name <> 'Carlos Lima' or v.president_whatsapp <> '69999990102' then
    raise exception 'FALHOU: o aceite não preencheu o cargo do clube.';
  end if;

  select count(*) into n
    from club_access ca
   where ca.club_id = v_club and ca.role = 'president'
     and ca.auth_user_id = '00000000-0000-0000-0000-0000000000c2'::uuid;
  if n <> 1 then
    raise exception 'FALHOU: o segundo dirigente ficou sem vínculo.';
  end if;

  select count(*) into n from term where club_id = v_club;
  if n <> 2 then
    raise exception 'FALHOU: o clube tem % mandato(s), esperado 2.', n;
  end if;

  select count(*) into n from club_access where club_id = v_club;
  if n <> 2 then
    raise exception
      'FALHOU: o clube tem % acesso(s) — são dois dirigentes, e nem um a mais.', n;
  end if;
end;
$$;

-- ── Cargo ocupado: barrado antes de a pessoa gastar esforço ─────────────────
--
-- O limite existe desde a `0001`, como `unique (club_id, role)`. O que estes
-- casos verificam é que a recusa chega **antes** do `insert` final — depois, a
-- pessoa já teria criado a conta à toa.

insert into club_invite (code, kind, role, club_id, expires_at)
select 'LIONS-FFFFFF', 'partner', 'president',
       current_setting('test.club_novo')::uuid, now() + interval '7 days';

set local role anon;

do $$
begin
  -- Do ponto de vista de quem abre o link, "alguém já ocupou este lugar" e
  -- "alguém já usou este convite" pedem a mesma ação.
  if invite_preview('LIONS-FFFFFF') ->> 'status' <> 'claimed' then
    raise exception
      'FALHOU: convite para cargo já ocupado apareceu como aproveitável.';
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
begin
  begin
    perform accept_invite('LIONS-FFFFFF', 'Bia', 'Alves', '69999990104', null);
    raise exception 'FALHOU: um terceiro acesso entrou no clube.';
  exception
    when sqlstate 'P0006' then null;
  end;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c1')::text,
  true
);
set local role authenticated;

do $$
begin
  -- E o fundador não consegue emitir outro para um cargo que já tem gente.
  begin
    perform issue_partner_invite();
    raise exception 'FALHOU: foi emitido convite para um cargo ocupado.';
  exception
    when insufficient_privilege then null;
  end;

  -- Quem já tem clube não aceita convite de outro.
  begin
    perform accept_invite('LIONS-BBBBBB', 'Ana', 'Souza', '69999990101', 'president');
    raise exception 'FALHOU: quem já tem clube aceitou um convite.';
  exception
    when sqlstate 'P0004' then null;
  end;
end;
$$;

-- ── A conta sem clube é estado legítimo, mas não acumula convites ───────────

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c4')::text,
  true
);
set local role authenticated;

do $$
begin
  perform accept_invite('LIONS-BBBBBB', 'Dino', 'Melo', '69999990105', 'president');

  -- Ela não tem linha em `club_access` e passaria pela primeira verificação.
  -- Sem esta trava, `register_club` acharia duas linhas candidatas e escolheria
  -- uma ao acaso.
  begin
    perform accept_invite('LIONS-CCCCCC', 'Dino', 'Melo', '69999990105', 'president');
    raise exception 'FALHOU: uma conta sem clube reivindicou um segundo convite.';
  exception
    when sqlstate 'P0004' then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

do $$
begin
  if (select claimed_at from club_invite where code = 'LIONS-CCCCCC') is not null then
    raise exception
      'FALHOU: o segundo convite foi gasto — ele precisa continuar livre para '
      'outra pessoa.';
  end if;
end;
$$;

-- ── Apagar a conta não derruba nem trava a linha do convite ─────────────────
--
-- `claimed_by references auth.users(id)` **sem** `on delete` faria a exclusão
-- falhar por chave estrangeira, e `delete_orphan_account` passaria a errar em
-- silêncio para todo fundador. A linha é registro histórico: fica.

delete from auth.users where id = '00000000-0000-0000-0000-0000000000c4';

do $$
declare v club_invite;
begin
  select * into v from club_invite where code = 'LIONS-BBBBBB';
  if not found then
    raise exception 'FALHOU: a linha do convite sumiu junto com a conta.';
  end if;
  if v.claimed_by is not null then
    raise exception 'FALHOU: `claimed_by` não foi anulado ao apagar a conta.';
  end if;
  if v.first_name <> 'Dino' then
    raise exception 'FALHOU: o registro histórico do convite foi perdido.';
  end if;
end;
$$;

-- ── Isolamento: o convite de um clube não aparece para outro ────────────────

select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.user_a'))::text,
  true
);
set local role authenticated;

do $$
declare v jsonb;
begin
  -- O presidente do clube A não tem convite pendente; o do clube do teste tem.
  -- Um vazamento aqui entregaria o código a quem pode usá-lo.
  v := club_partner_invite();
  if v is not null and (v ->> 'club_id')::uuid
       = current_setting('test.club_novo')::uuid then
    raise exception 'FALHOU: o convite de um clube apareceu para outro.';
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c2')::text,
  true
);
set local role authenticated;

do $$
begin
  -- Cancelar é operação de quem está dentro, e vale só para o próprio clube.
  perform revoke_partner_invite();
  if club_partner_invite() is not null then
    raise exception 'FALHOU: o convite continuou pendente depois de cancelado.';
  end if;
end;
$$;

-- ── "Esta conta pode cadastrar clube?" (`my_founder_invite`, 0016) ──────────
--
-- A função existe para o aplicativo parar de oferecer o cadastro a quem o
-- banco vai recusar. O que estes casos garantem é o alinhamento: **a resposta
-- desta função e a decisão de `register_club` nunca podem discordar** — um
-- `true` aqui com uma recusa lá deixaria a pessoa diante de um formulário que
-- nunca envia, que é exatamente o problema que a `0016` veio resolver.

reset role;
select set_config('request.jwt.claims', null, true);
set local role anon;

do $$
begin
  -- Ao contrário de `invite_preview`, esta não é para visitante: ela responde
  -- sobre a conta em uso, e sem conta não há o que responder.
  begin
    perform my_founder_invite();
    raise exception 'FALHOU: um visitante anônimo executou my_founder_invite().';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c1')::text,
  true
);
set local role authenticated;

do $$
begin
  -- O fundador do clube do teste: o convite dele está carimbado com o
  -- `club_id` desde o cadastro. Sem esta checagem, a tela ofereceria um
  -- segundo cadastro a quem já fundou.
  if (my_founder_invite() ->> 'pending')::boolean then
    raise exception
      'FALHOU: quem já fundou o clube continua podendo cadastrar outro.';
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c2')::text,
  true
);
set local role authenticated;

do $$
begin
  -- Convite de parceiro dá acesso a um clube que já existe; não funda nada.
  if (my_founder_invite() ->> 'pending')::boolean then
    raise exception 'FALHOU: um convite de parceiro autorizou fundar clube.';
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
begin
  -- A conta que existe e nunca reivindicou convite nenhum. É a pessoa que a
  -- interface mandava fundar um clube, e a razão de a `0016` existir.
  if (my_founder_invite() ->> 'pending')::boolean then
    raise exception 'FALHOU: uma conta sem convite pode cadastrar clube.';
  end if;

  -- E a recusa de `register_club` confirma que a resposta acima é a verdade,
  -- e não um palpite que a interface vai desmentir.
  begin
    perform register_club(
      'Lions Clube Desalinhado', 'Ji-Paraná', 'RO', 'A', 'LD-4',
      '33333333000191', 'Rua Desalinhada, 3', 'lions-clube-desalinhado-3c3c'
    );
    raise exception
      'FALHOU: my_founder_invite() e register_club discordam — a função disse '
      'que não havia convite e o cadastro passou.';
  exception
    when sqlstate 'P0006' then null;
  end;
end;
$$;

-- O único caso verdadeiro: convite de fundador reivindicado e ainda sem clube.

reset role;
insert into club_invite (code, kind) values ('LIONS-GGGGGG', 'founder');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
begin
  perform accept_invite('LIONS-GGGGGG', 'Eva', 'Nunes', '69999990106', 'secretary');

  if not (my_founder_invite() ->> 'pending')::boolean then
    raise exception
      'FALHOU: quem tem convite de fundador reivindicado foi barrado — o '
      'portão da interface prenderia quem tem direito.';
  end if;
end;
$$;

-- Revogar o convite fecha a porta na hora, sem apagar a linha.

reset role;
update club_invite set revoked_at = now() where code = 'LIONS-GGGGGG';

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c3')::text,
  true
);
set local role authenticated;

do $$
begin
  if (my_founder_invite() ->> 'pending')::boolean then
    raise exception 'FALHOU: um convite revogado continuou autorizando o cadastro.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- ============================================================================
-- O painel do administrador da plataforma (`0017`)
--
-- São duas garantias distintas, e as duas precisam valer:
--
-- 1. **a porta** — nenhuma das seis funções responde a quem não é
--    administrador, nem a visitante anônimo. É a guarda `is_platform_admin()`,
--    e sem estes casos ela sairia numa refatoração sem ninguém notar: as
--    funções são `security definer`, então rodam como dono e **não** são
--    barradas pela RLS. A guarda é a única barreira que existe ali.
--
-- 2. **o que cada uma faz** — com destaque para a que é frágil: revogar acesso
--    **preserva o mandato do ano**. Ela depende de o gatilho
--    `club_access_registers_term` não disparar em `delete`, o que é verdade
--    hoje por omissão. Um dia alguém acrescenta `or delete` àquele gatilho por
--    um motivo legítimo, e o ranking de um ano em apuração muda em silêncio.
-- ============================================================================

-- ── A porta: quem não é administrador não passa ─────────────────────────────

select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.user_a'))::text,
  true
);
set local role authenticated;

do $$
declare
  v_club uuid := current_setting('test.club_a')::uuid;
begin
  -- O dirigente de um clube é uma conta legítima e autenticada: é justamente
  -- ele que passaria se a guarda fosse esquecida.
  begin
    perform issue_founder_invite('tentativa');
    raise exception 'FALHOU: um dirigente emitiu convite de fundação.';
  exception when insufficient_privilege then null;
  end;

  begin
    perform list_founder_invites();
    raise exception 'FALHOU: um dirigente listou os convites de fundação.';
  exception when insufficient_privilege then null;
  end;

  begin
    perform revoke_founder_invite('LIONS-AAAAAA');
    raise exception 'FALHOU: um dirigente cancelou um convite de fundação.';
  exception when insufficient_privilege then null;
  end;

  -- Inclusive sobre o **próprio** clube: esta função é o painel da plataforma,
  -- não uma segunda via da tela de acessos.
  begin
    perform admin_club_detail(v_club);
    raise exception 'FALHOU: um dirigente abriu o detalhe administrativo do clube.';
  exception when insufficient_privilege then null;
  end;

  begin
    perform admin_revoke_access(v_club, 'secretary');
    raise exception 'FALHOU: um dirigente revogou acesso pela função do administrador.';
  exception when insufficient_privilege then null;
  end;

  begin
    perform admin_issue_partner_invite(v_club, 'secretary');
    raise exception 'FALHOU: um dirigente emitiu convite pela função do administrador.';
  exception when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
set local role anon;

do $$
begin
  -- Sem sessão, `auth.uid()` é nulo e `is_platform_admin()` responde falso —
  -- o visitante toma a mesma recusa, e não um erro de coluna inexistente.
  begin
    perform list_founder_invites();
    raise exception 'FALHOU: um visitante anônimo listou os convites de fundação.';
  exception when insufficient_privilege then null;
  end;

  begin
    perform issue_founder_invite('tentativa anônima');
    raise exception 'FALHOU: um visitante anônimo emitiu convite de fundação.';
  exception when insufficient_privilege then null;
  end;
end;
$$;

reset role;

-- ── Os convites de fundação, pelo administrador ─────────────────────────────

select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.admin'))::text,
  true
);
set local role authenticated;

-- **As asserções são sobre o `jsonb` que a função devolve, e não sobre a
-- tabela.** Não é preferência de estilo: `club_invite` tem RLS ligada e
-- **nenhuma política** desde a `0014`, então um `select` direto daqui — onde o
-- papel é `authenticated` — não devolve linha nenhuma, e as comparações
-- passariam contra `null` sem exercitar coisa alguma. Ler o retorno é também o
-- que o aplicativo faz: é o contrato de verdade.

do $$
declare
  v      jsonb;
  v_code text;
  n      int;
begin
  v := issue_founder_invite('Lions Ji-Paraná — falei com o Carlos');
  v_code := v ->> 'code';
  perform set_config('test.founder_code', v_code, true);

  if v_code !~ '^LIONS-[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$' then
    raise exception 'FALHOU: o código emitido não segue o formato: %.', v_code;
  end if;

  -- As três chaves que definem um convite de fundação recém-emitido. `role`
  -- nula é o que permite a quem aceita escolher o cargo; `club_id` nulo é o
  -- que `register_club` carimba no fim.
  if (v ->> 'kind') <> 'founder'
     or (v ->> 'role') is not null
     or (v ->> 'club_id') is not null then
    raise exception 'FALHOU: o convite de fundação nasceu com cargo ou clube preenchido.';
  end if;

  if (v ->> 'note') is distinct from 'Lions Ji-Paraná — falei com o Carlos' then
    raise exception 'FALHOU: a anotação do convite não foi gravada.';
  end if;

  -- Trinta dias, e não os sete do convite de parceiro. A folga de um dia
  -- absorve o tempo de execução do próprio teste.
  if (v ->> 'expires_at')::timestamptz < now() + interval '29 days'
     or (v ->> 'expires_at')::timestamptz > now() + interval '31 days' then
    raise exception 'FALHOU: o prazo do convite de fundação não é de 30 dias.';
  end if;

  -- A anotação em branco vira nulo, e não string vazia: a tela distingue "sem
  -- anotação" de "anotação vazia" ao escolher o que mostrar no título.
  v := issue_founder_invite('   ');
  if (v ->> 'note') is not null then
    raise exception 'FALHOU: anotação em branco virou texto vazio em vez de nulo.';
  end if;

  -- A lista traz os `founder` da massa e os dois recém-emitidos, e **não** traz
  -- convite de parceiro nenhum.
  select jsonb_array_length(list_founder_invites()) into n;
  if n < 2 then
    raise exception 'FALHOU: a lista de convites de fundação veio com % item(ns).', n;
  end if;

  if exists (
    select 1 from jsonb_array_elements(list_founder_invites()) e
     where e ->> 'code' = 'LIONS-FFFFFF'
  ) then
    raise exception 'FALHOU: um convite de parceiro apareceu na lista de fundação.';
  end if;

  -- Pendentes primeiro: é o que torna a lista utilizável quando houver
  -- sessenta convites e três em aberto.
  if (list_founder_invites() -> 0 ->> 'revoked_at') is not null
     or (list_founder_invites() -> 0 ->> 'claimed_at') is not null then
    raise exception 'FALHOU: a lista não trouxe um convite pendente em primeiro lugar.';
  end if;

  -- Cancelar o pendente: a segunda chamada é recusada, e é isso que prova que
  -- a primeira gravou a revogação — sem precisar ler a tabela, que está
  -- fechada. Responder "pronto" duas vezes faria o administrador acreditar que
  -- agiu quando não havia o que fazer.
  perform revoke_founder_invite(v_code);

  begin
    perform revoke_founder_invite(v_code);
    raise exception 'FALHOU: um convite já cancelado foi cancelado de novo.';
  exception when sqlstate 'P0006' then null;
  end;

  -- E o cancelado sai da lista de pendentes: como `list_founder_invites`
  -- ordena os em aberto primeiro, ele não pode mais ser o primeiro item.
  if (list_founder_invites() -> 0 ->> 'code') = v_code then
    raise exception 'FALHOU: um convite cancelado continuou no topo da lista.';
  end if;

  if not exists (
    select 1 from jsonb_array_elements(list_founder_invites()) e
     where e ->> 'code' = v_code and (e ->> 'revoked_at') is not null
  ) then
    raise exception 'FALHOU: cancelar o convite não gravou a revogação.';
  end if;

  -- Convite já aceito não é cancelável: quem o reivindicou pode estar no meio
  -- do cadastro do clube, e revogá-lo o deixaria sem caminho de volta.
  begin
    perform revoke_founder_invite('LIONS-AAAAAA');
    raise exception 'FALHOU: um convite já aceito foi cancelado.';
  exception when sqlstate 'P0006' then null;
  end;
end;
$$;

-- ── O detalhe do clube ──────────────────────────────────────────────────────

do $$
declare
  v jsonb;
begin
  v := admin_club_detail(current_setting('test.club_a')::uuid);

  -- A linha do clube vai inteira: o aplicativo a lê com o mesmo model de
  -- sempre, que exige todas as colunas. Faltando uma, a conversão quebraria
  -- com um erro de tipo — que não é erro do Postgres e escaparia da tradução.
  if not (v -> 'club' ? 'address'
      and v -> 'club' ? 'president_whatsapp'
      and v -> 'club' ? 'secretary_whatsapp'
      and v -> 'club' ? 'slug') then
    raise exception 'FALHOU: o detalhe devolveu o clube sem todas as colunas.';
  end if;

  if jsonb_array_length(v -> 'accesses') < 1 then
    raise exception 'FALHOU: o detalhe não trouxe os acessos do clube.';
  end if;

  -- `identity` é o nome de usuário, nunca o endereço inteiro: todo login é um
  -- e-mail sintético, e o domínio não diz nada a ninguém.
  if (v -> 'accesses' -> 0 ->> 'identity') like '%@%' then
    raise exception 'FALHOU: o detalhe expôs o endereço de e-mail inteiro.';
  end if;

  -- Os associados vão inteiros pelo mesmo motivo do clube.
  if jsonb_array_length(v -> 'members') < 1
     or not (v -> 'members' -> 0 ? 'first_name' and v -> 'members' -> 0 ? 'active') then
    raise exception 'FALHOU: o detalhe não trouxe os associados no formato esperado.';
  end if;

  -- Clube inexistente é recusado, e não devolve um objeto com campos nulos que
  -- a tela mostraria como um clube sem nome.
  begin
    perform admin_club_detail('00000000-0000-0000-0000-0000000000ff');
    raise exception 'FALHOU: o detalhe respondeu sobre um clube que não existe.';
  exception when sqlstate 'P0007' then null;
  end;
end;
$$;

-- ── Revogar acesso: o mandato do ano permanece ──────────────────────────────
--
-- **É o caso mais importante deste arquivo.** A permanência do mandato não está
-- escrita em lugar nenhum como código — ela acontece porque o gatilho
-- `club_access_registers_term` é `after insert or update of member_id`. Se um
-- dia ele passar a disparar em `delete`, o ranking de um ano em apuração muda
-- sozinho, e só este caso avisa.

-- O alvo é o **clube B**, e de propósito: o clube A é a massa dos casos de
-- leitura pública e do ranking semeado, e mexer no acesso dele tiraria o chão
-- de tudo que veio antes. O clube B existe justamente como clube vizinho.

-- **A conferência do mandato sai do papel `authenticated`**, e a razão é ela
-- própria uma garantia: `term_all` (`0005`) é `using (club_id =
-- current_club_id())` e **não** menciona `is_platform_admin()` — o
-- administrador da plataforma não enxerga mandato nenhum. Está certo assim: ele
-- socorre acesso, não administra a diretoria de ninguém. Consequência para este
-- teste: quem confere o antes e o depois é o dono da conexão, não o admin.

reset role;

do $$
declare
  v_club   uuid := current_setting('test.club_b')::uuid;
  v_year   int  := current_setting('test.year')::int;
  v_member uuid;
  n        int;
begin
  select member_id into v_member
    from club_access where club_id = v_club and role = 'president';

  if v_member is null then
    raise exception 'FALHOU: a massa não tem presidente no clube B.';
  end if;

  select count(*) into n
    from term where club_id = v_club and member_id = v_member and lions_year = v_year;
  if n <> 1 then
    raise exception 'FALHOU: o mandato do presidente não existia antes da revogação.';
  end if;

  perform set_config('test.revoked_member', v_member::text, true);
end;
$$;

set local role authenticated;

do $$
begin
  perform admin_revoke_access(current_setting('test.club_b')::uuid, 'president');

  -- Revogar cargo vago é recusado: um `delete` que não acha linha devolveria
  -- sucesso, e o administrador acharia que agiu.
  begin
    perform admin_revoke_access(current_setting('test.club_b')::uuid, 'president');
    raise exception 'FALHOU: revogar um cargo vago foi aceito em silêncio.';
  exception when sqlstate 'P0007' then null;
  end;
end;
$$;

reset role;

do $$
declare
  v_club uuid := current_setting('test.club_b')::uuid;
  n      int;
begin
  if exists (select 1 from club_access where club_id = v_club and role = 'president') then
    raise exception 'FALHOU: o acesso não foi revogado.';
  end if;

  select count(*) into n
    from term
   where club_id = v_club
     and member_id = current_setting('test.revoked_member')::uuid
     and lions_year = current_setting('test.year')::int;

  if n <> 1 then
    raise exception
      'FALHOU: revogar o acesso apagou o mandato do ano — a pessoa voltaria a '
      'concorrer num ranking já em apuração.';
  end if;
end;
$$;

set local role authenticated;

-- ── Emitir convite para o cargo vago de um clube ────────────────────────────

do $$
declare
  v_club uuid := current_setting('test.club_b')::uuid;
  v      jsonb;
  n      int;
begin
  -- O cargo de presidente do clube B ficou vago no bloco anterior — é o caso
  -- real: o clube perdeu o acesso e o administrador reabre a porta.
  v := admin_issue_partner_invite(v_club, 'president');

  if (v ->> 'kind') <> 'partner' or (v ->> 'role') <> 'president'
     or (v ->> 'club_id') <> v_club::text then
    raise exception 'FALHOU: o convite emitido não é o do cargo pedido.';
  end if;

  -- Emitir de novo revoga o anterior em vez de esbarrar no índice único
  -- `club_invite_one_pending_partner` — que devolveria violação de unicidade
  -- à tela em vez de um convite novo.
  v := admin_issue_partner_invite(v_club, 'president');

  -- A contagem vai por `club_partner_invite`? Não: aquela função responde
  -- sobre o clube de quem chama, e o administrador não tem clube. Aqui a
  -- leitura direta funciona porque o papel voltou a ser o dono da conexão no
  -- `reset role` abaixo — dentro deste bloco, quem responde é `invite_preview`,
  -- que é pública e diz se o código ainda vale.
  if invite_preview(v ->> 'code') ->> 'status' <> 'valid' then
    raise exception 'FALHOU: o convite recém-emitido não vale.';
  end if;

  -- Cargo ocupado é barrado antes de o convidado gastar esforço criando conta.
  -- O clube A continua com o presidente dele.
  begin
    perform admin_issue_partner_invite(current_setting('test.club_a')::uuid, 'president');
    raise exception 'FALHOU: emitiu convite para um cargo que já está ocupado.';
  exception when insufficient_privilege then null;
  end;
end;
$$;

-- O convite anterior foi revogado, e não ficaram dois em circulação disputando
-- o mesmo cargo. A leitura é direta porque `club_invite` só se deixa ler fora
-- do papel `authenticated`.

reset role;

do $$
declare n int;
begin
  select count(*) into n
    from club_invite
   where club_id = current_setting('test.club_b')::uuid
     and kind = 'partner'
     and claimed_at is null and revoked_at is null;

  if n <> 1 then
    raise exception
      'FALHOU: o clube ficou com % convite(s) de parceiro pendente(s).', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- ============================================================================
-- Grupo 8 — O teto de 20 tipos de participação, e o catálogo único
--
-- O teto existe no banco porque é regra de negócio com consequência de
-- desempenho: o formulário de participação carrega o catálogo inteiro num
-- dropdown, e catálogo sem limite transforma a tela principal do secretário
-- numa lista infinita. O gatilho é o guardião; o `domain/` em Dart recusa antes,
-- com mensagem.
--
-- **O invariante que estes casos protegem:** o teto conta **só** os tipos
-- oferecidos (`archived_at is null`), e só dispara em operação que **consome
-- vaga** — inserir oferecido, ou desarquivar. Renomear, corrigir pontos e
-- arquivar não consomem vaga, e um gatilho que os barrasse deixaria o catálogo
-- congelado sem saída.
-- ============================================================================

savepoint antes_do_teto;

do $$
declare
  v_a     uuid := current_setting('test.club_a')::uuid;
  v_b     uuid := current_setting('test.club_b')::uuid;
  v_n     int;
  v_id    uuid;
  v_first uuid;
begin
  -- O `seed.sql` deixa 7 tipos no clube A. Enche até 20 — o último aceito.
  select count(*) into v_n from activity_type
   where club_id = v_a and archived_at is null;

  for i in 1..(20 - v_n) loop
    insert into activity_type (club_id, name, default_points)
    values (v_a, 'Tipo de enchimento ' || i, 5);
  end loop;

  -- Caso 2 — o 20º passa.
  select count(*) into v_n from activity_type
   where club_id = v_a and archived_at is null;
  if v_n <> 20 then
    raise exception
      'FALHOU: o clube deveria ter exatamente 20 tipos oferecidos, tem %.', v_n;
  end if;

  -- Caso 1 — o 21º é recusado, com o código que o app traduz.
  begin
    insert into activity_type (club_id, name, default_points)
    values (v_a, 'O vigésimo primeiro', 5);
    raise exception 'FALHOU: o 21º tipo de participação foi aceito.';
  exception
    when sqlstate 'P0008' then null;   -- o esperado
  end;

  -- Caso 6 — o teto é **por clube**: o clube B não é afetado pelo clube A.
  insert into activity_type (club_id, name, default_points)
  values (v_b, 'Tipo do vizinho', 5);

  -- Caso 5b — renomear um tipo oferecido, com 20 oferecidos, **passa**.
  -- É o caso que separa o gatilho correto do errado: um gatilho que só olhasse
  -- `new.archived_at is null` recusaria isto, e o catálogo cheio ficaria sem
  -- conserto de digitação possível.
  select id into v_first from activity_type
   where club_id = v_a and name = 'Tipo de enchimento 1';
  update activity_type set name = 'Tipo de enchimento renomeado' where id = v_first;

  -- E corrigir pontos, pelo mesmo motivo.
  update activity_type set default_points = 7 where id = v_first;

  -- Caso 5c — arquivar, com 20 oferecidos, **passa**: arquivar libera vaga.
  update activity_type set archived_at = now() where id = v_first;

  -- Caso 3 — com uma vaga liberada, inserir outro passa.
  insert into activity_type (club_id, name, default_points)
  values (v_a, 'O que entrou na vaga', 5)
  returning id into v_id;

  -- Caso 4 — desarquivar com 20 oferecidos é recusado. É o caminho pelo qual o
  -- teto seria furado **sem `insert` nenhum**, e por isso o gatilho cobre
  -- `update` também.
  begin
    update activity_type set archived_at = null where id = v_first;
    raise exception 'FALHOU: desarquivar furou o teto de 20 tipos.';
  exception
    when sqlstate 'P0008' then null;   -- o esperado
  end;

  -- Caso 5 — o mesmo `update`, com 19 oferecidos, passa.
  update activity_type set archived_at = now() where id = v_id;
  update activity_type set archived_at = null where id = v_first;

  -- Caso 7 — `description` acima de 128 caracteres é recusada pelo `check`.
  begin
    insert into activity_type (club_id, name, description, default_points)
    values (v_b, 'Descrição longa', repeat('x', 129), 5);
    raise exception 'FALHOU: descrição de 129 caracteres foi aceita.';
  exception
    when check_violation then null;    -- 23514, o esperado
  end;

  -- Caso 8 — descrição só com espaços é recusada: o `btrim` é do lado do banco,
  -- e não depende de a tela ter lembrado de aparar o campo.
  begin
    insert into activity_type (club_id, name, description, default_points)
    values (v_b, 'Descrição vazia', '   ', 5);
    raise exception 'FALHOU: descrição só com espaços foi aceita.';
  exception
    when check_violation then null;    -- 23514, o esperado
  end;
end;
$$;

rollback to savepoint antes_do_teto;

-- ============================================================================
-- Grupo 9 — As causas globais do Lions
--
-- A única tabela do schema sem `club_id`. Ela é lida por todo mundo, inclusive
-- pelo visitante anônimo, e escrita só pelo administrador da plataforma.
-- ============================================================================

savepoint antes_das_causas;

-- Caso 9 — o visitante anônimo lê as causas: a tabela de pontos pública e o
-- extrato público citam a causa, e são alcançados sem login.
set local role anon;

do $$
declare n int;
begin
  select count(*) into n from global_cause;
  if n <> 8 then
    raise exception
      'FALHOU: o visitante anônimo leu % causa(s) globais; esperado 8.', n;
  end if;
end;
$$;

-- Caso 10 — associado comum não escreve: a lista é do Lions, não do clube.
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.user_a'))::text,
  true
);
set local role authenticated;

do $$
begin
  insert into global_cause (name) values ('Causa inventada pelo clube');
  raise exception 'FALHOU: presidente de clube inseriu causa global.';
exception
  when insufficient_privilege then null;   -- 42501, o esperado
end;
$$;

do $$
begin
  update global_cause set name = 'Renomeada pelo clube' where name = 'Visão';
  -- `update` recusado pela RLS não levanta erro: a política filtra as linhas
  -- antes, e o comando afeta zero. É por isso que este caso confere o **efeito**
  -- em vez de esperar exceção.
  if exists (select 1 from global_cause where name = 'Renomeada pelo clube') then
    raise exception 'FALHOU: presidente de clube renomeou causa global.';
  end if;
end;
$$;

-- Caso 11 — o administrador da plataforma escreve.
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.admin'))::text,
  true
);
set local role authenticated;

do $$
begin
  insert into global_cause (name) values ('Causa nova do Lions');
  if not exists (select 1 from global_cause where name = 'Causa nova do Lions') then
    raise exception 'FALHOU: o administrador da plataforma não inseriu a causa.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- Caso 12 — causa em uso não é apagada: `on delete restrict`. Apagar levaria a
-- participação a perder a causa em silêncio, e o extrato de um ano já apurado
-- mudaria sozinho.
do $$
begin
  delete from global_cause where name = 'Fome';
  raise exception 'FALHOU: causa em uso por uma participação foi apagada.';
exception
  when foreign_key_violation or restrict_violation then null;   -- 23503 (PG 17) ou 23001 (PG 18), o esperado
end;
$$;

-- Caso 13 — a escrita fica no `audit_log`. É o caso em que a auditoria importa
-- mais: não há tela, não há revisão, e o administrador escreve direto no banco.
--
-- `club_id` é **nulo** nestas linhas, porque a tabela é global — daí o filtro
-- por `entity`, e não por clube como em toda outra consulta de auditoria.
do $$
declare n int;
begin
  insert into global_cause (name) values ('Causa auditada');
  update global_cause set name = 'Causa auditada, corrigida'
   where name = 'Causa auditada';

  select count(*) into n
    from audit_log
   where entity = 'global_cause' and club_id is null;

  if n < 2 then
    raise exception
      'FALHOU: a auditoria de `global_cause` gravou % linha(s); esperado ao '
      'menos 2 (o insert e o update).', n;
  end if;
end;
$$;

rollback to savepoint antes_das_causas;

-- ============================================================================
-- Grupo 10 — Dirigentes fora do ranking, inclusive no ano que acabou de virar
--
-- **O defeito que estes casos fecham.** `insert into term` existe em um único
-- lugar do schema: `register_term_for_access`, disparada por escrita em
-- `club_access`. Em 1º de julho o ano leonístico vira; se a diretoria continua a
-- mesma, ninguém toca `club_access`, o gatilho não dispara, e não nasce linha de
-- `term` para o ano novo. O `eligible` que olhasse só `term` não excluiria
-- ninguém — e presidente e secretário entrariam no ranking.
--
-- O dano não parava na lista: `public_statement` usa a presença no ranking como
-- portão, então o extrato do presidente ficava legível por **qualquer visitante
-- anônimo** com o link. Os casos 16 e 22 abaixo são os que provam o conserto, e
-- ambos falham contra a versão anterior da `0004`.
-- ============================================================================

savepoint antes_da_elegibilidade;

-- O secretário do ano também ganha acesso: sem isso, o caso 16 provaria o
-- conserto só para o presidente, e o ramo do acesso vivo cobre os dois.
do $$
declare
  v_a   uuid := current_setting('test.club_a')::uuid;
  v_sec uuid;
  v_usr uuid := gen_random_uuid();
begin
  select id into v_sec from member
   where club_id = v_a and first_name = 'Carlos' and last_name = 'Souza';

  insert into auth.users (id, email) values (v_usr, 'secretario.a@exemplo.test');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_a, 'secretary', v_sec, v_usr);

  perform set_config('test.pres', (
    select id::text from member
     where club_id = v_a and first_name = 'Maria' and last_name = 'Silva'
  ), true);
  perform set_config('test.sec', v_sec::text, true);
  perform set_config('test.comum', (
    select id::text from member
     where club_id = v_a and first_name = 'Ana' and last_name = 'Costa'
  ), true);
  perform set_config('test.pres_antigo', (
    select id::text from member
     where club_id = v_a and first_name = 'Paulo' and last_name = 'Cardoso'
  ), true);
end;
$$;

-- Caso 16 — **o caso do defeito.** Apaga o mandato do ano em andamento, que é
-- exatamente o estado em que o banco se encontra todo 1º de julho, e exige que
-- os dois dirigentes continuem fora do ranking.
do $$
declare
  v_a    uuid := current_setting('test.club_a')::uuid;
  v_year int  := current_setting('test.year')::int;
begin
  delete from term where club_id = v_a and lions_year = v_year;

  if exists (select 1 from club_ranking(v_a, v_year) r
              where r.member_id = current_setting('test.pres')::uuid) then
    raise exception
      'FALHOU: o presidente entrou no ranking do ano em andamento sem linha de '
      '`term` — é o defeito de 1º de julho.';
  end if;

  if exists (select 1 from club_ranking(v_a, v_year) r
              where r.member_id = current_setting('test.sec')::uuid) then
    raise exception
      'FALHOU: o secretário entrou no ranking do ano em andamento sem linha de '
      '`term`.';
  end if;

  -- Caso 20 — o associado comum continua no ranking. Sem isto, um `eligible`
  -- que excluísse todo mundo passaria os casos acima.
  if not exists (select 1 from club_ranking(v_a, v_year) r
                  where r.member_id = current_setting('test.comum')::uuid) then
    raise exception 'FALHOU: associado comum ficou fora do ranking.';
  end if;
end;
$$;

-- Caso 22 e 23 — o extrato público, que é o dano grave do defeito.
set local role anon;

do $$
declare n int;
begin
  select count(*) into n
    from public_statement(
      'modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.pres')::uuid
    );
  if n <> 0 then
    raise exception
      'FALHOU: o extrato público do presidente respondeu % linha(s) ao '
      'visitante anônimo no ano em andamento.', n;
  end if;

  select count(*) into n
    from public_statement_header(
      'modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.pres')::uuid
    );
  if n <> 0 then
    raise exception
      'FALHOU: o cabeçalho do extrato público do presidente respondeu ao '
      'visitante anônimo.';
  end if;

  -- Caso 23 — e o do associado comum continua respondendo, como sempre.
  select count(*) into n
    from public_statement(
      'modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.comum')::uuid
    );
  if n = 0 then
    raise exception
      'FALHOU: o extrato público do associado comum ficou vazio — o portão '
      'passou a barrar quem deveria alcançar.';
  end if;
end;
$$;

reset role;

-- Caso 21 — **os três caminhos**. `club_ranking` passou a ler `club_access`, e
-- as três formas de alcançá-la vivem sob regimes de permissão diferentes:
-- `security definer` para o anônimo, `club_access_read` por `current_club_id()`
-- para o dirigente logado, e a mesma política por `is_platform_admin()` para o
-- administrador. Se um deles não lesse `club_access`, `directors` viria vazio e
-- o dirigente **voltaria** ao ranking naquele caminho só — divergência que não
-- aparece como erro, aparece como uma pessoa sobrando na lista.
do $$
declare
  v_year int := current_setting('test.year')::int;
  v_anon int;
  v_dir  int;
  v_adm  int;
begin
  set local role anon;
  select count(*) into v_anon
    from public_ranking('modelo-7k2m', v_year);

  reset role;
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', current_setting('test.user_a'))::text,
    true
  );
  set local role authenticated;
  select count(*) into v_dir
    from club_ranking(current_setting('test.club_a')::uuid, v_year);

  reset role;
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', current_setting('test.admin'))::text,
    true
  );
  set local role authenticated;
  select count(*) into v_adm
    from club_ranking(current_setting('test.club_a')::uuid, v_year);

  reset role;
  perform set_config('request.jwt.claims', null, true);

  if v_anon <> v_dir or v_dir <> v_adm then
    raise exception
      'FALHOU: o ranking tem tamanho diferente por caminho — anônimo %, '
      'dirigente %, administrador %. Algum deles não está lendo '
      '`club_access`, e um dirigente sobrou na lista.', v_anon, v_dir, v_adm;
  end if;
end;
$$;

-- Caso 17 — com a linha de `term` de volta, os dois continuam fora e o `union`
-- não duplica ninguém: o ranking tem o mesmo tamanho de antes.
do $$
declare
  v_a     uuid := current_setting('test.club_a')::uuid;
  v_year  int  := current_setting('test.year')::int;
  v_antes int;
  v_depois int;
begin
  select count(*) into v_antes from club_ranking(v_a, v_year);

  insert into term (club_id, lions_year, role, member_id) values
    (v_a, v_year, 'president', current_setting('test.pres')::uuid),
    (v_a, v_year, 'secretary', current_setting('test.sec')::uuid)
  on conflict (club_id, lions_year, role) do update
    set member_id = excluded.member_id;

  select count(*) into v_depois from club_ranking(v_a, v_year);

  if v_antes <> v_depois then
    raise exception
      'FALHOU: o `union` de `directors` duplicou linha — ranking tinha %, '
      'passou a ter %.', v_antes, v_depois;
  end if;
end;
$$;

-- Casos 18 e 19 — o ano anterior sai **do mandato congelado**, não do acesso de
-- hoje. É a razão de `term` guardar o cargo por ano: a diretoria do ano passado
-- era outra (Paulo e Helena, no `seed.sql`), e trocá-la hoje não pode mexer num
-- ranking já apurado e premiado.
do $$
declare
  v_a      uuid := current_setting('test.club_a')::uuid;
  v_ant    int  := current_setting('test.year')::int - 1;
  v_antes  int;
  v_depois int;
begin
  -- Caso 18 — quem era dirigente **então** fica fora.
  if exists (select 1 from club_ranking(v_a, v_ant) r
              where r.member_id = current_setting('test.pres_antigo')::uuid) then
    raise exception
      'FALHOU: o presidente do ano anterior entrou no ranking daquele ano.';
  end if;

  -- ...e quem é dirigente **hoje** entra no ranking do ano anterior, porque
  -- naquele ano era associado comum. O ramo do acesso vivo precisa valer só
  -- para o ano em andamento; se ele vazasse para os anteriores, este caso
  -- falharia — e é o único que enxerga esse vazamento.
  if not exists (select 1 from club_ranking(v_a, v_ant) r
                  where r.member_id = current_setting('test.pres')::uuid) then
    raise exception
      'FALHOU: o presidente de hoje ficou fora do ranking do ano anterior, no '
      'qual era associado comum — o acesso vivo vazou para um ano fechado.';
  end if;

  -- Caso 19 — trocar a diretoria hoje não altera o ranking do ano encerrado.
  select count(*) into v_antes from club_ranking(v_a, v_ant);

  update club_access
     set member_id = current_setting('test.comum')::uuid
   where club_id = v_a and role = 'president';

  select count(*) into v_depois from club_ranking(v_a, v_ant);

  if v_antes <> v_depois then
    raise exception
      'FALHOU: trocar a diretoria hoje mudou o ranking do ano encerrado — '
      'tinha % linha(s), passou a ter %.', v_antes, v_depois;
  end if;
end;
$$;

rollback to savepoint antes_da_elegibilidade;

reset role;
select set_config('request.jwt.claims', null, true);

-- ============================================================================
-- Group 11 — The platform admin flag travels with the account (0020)
--
-- The app reads `app_metadata.platform_admin` at sign-in to pick the landing
-- screen. The copy must follow `platform_admin` both ways: an admin removed
-- from the table who kept the flag would still land on the admin area.
-- ============================================================================

do $$
declare
  v_admin  uuid := current_setting('test.admin')::uuid;
  v_user_a uuid := current_setting('test.user_a')::uuid;
begin
  -- The fixture's insert into `platform_admin` already went through the trigger.
  if not exists (select 1 from auth.users
                  where id = v_admin
                    and raw_app_meta_data -> 'platform_admin' = 'true'::jsonb) then
    raise exception 'FALHOU: o administrador ficou sem a marcação na conta.';
  end if;

  -- Positive control: a club officer never gets the flag.
  if exists (select 1 from auth.users
              where id = v_user_a
                and raw_app_meta_data ? 'platform_admin') then
    raise exception 'FALHOU: o presidente do clube A recebeu a marcação de administrador.';
  end if;

  -- Moving the role to another account moves the flag with it.
  update platform_admin set user_id = v_user_a where user_id = v_admin;

  if exists (select 1 from auth.users
              where id = v_admin
                and raw_app_meta_data ? 'platform_admin') then
    raise exception
      'FALHOU: a conta que passou o papel de administrador continua com a marcação.';
  end if;
  if not exists (select 1 from auth.users
                  where id = v_user_a
                    and raw_app_meta_data -> 'platform_admin' = 'true'::jsonb) then
    raise exception
      'FALHOU: a conta que recebeu o papel de administrador ficou sem a marcação.';
  end if;

  delete from platform_admin where user_id = v_user_a;

  if exists (select 1 from auth.users
              where id = v_user_a
                and raw_app_meta_data ? 'platform_admin') then
    raise exception
      'FALHOU: quem deixou de ser administrador continua com a marcação na conta.';
  end if;
end;
$$;

-- The flag is server-only: a signed-in user cannot run the trigger function.
do $$
begin
  if has_function_privilege('authenticated', 'sync_platform_admin_claim()', 'execute')
     or has_function_privilege('anon', 'sync_platform_admin_claim()', 'execute') then
    raise exception 'FALHOU: a função do gatilho da marcação de administrador está aberta.';
  end if;
end;
$$;

-- ============================================================================
-- Group 12 — Clubs of a city (0021)
--
-- Public exception: whoever is signing up has no session yet, so `anon` reaches
-- `clubs_in_city`, and only it. The city of a club is written by the platform
-- admin alone; otherwise an officer could list their club in any city.
-- ============================================================================

reset role;
select set_config('request.jwt.claims', null, true);
savepoint antes_da_cidade_do_clube;

-- Group 11 leaves no platform admin behind; the savepoint undoes this insert.
insert into platform_admin (user_id) values (current_setting('test.admin')::uuid);

update club set city_ibge_code = '1100122' where id = current_setting('test.club_a')::uuid;
update club set city_ibge_code = '1100205' where id = current_setting('test.club_b')::uuid;

set local role anon;

-- REQ-008: an anonymous visitor asking for Ji-Paraná (1100122) gets only its club, with id and name
do $$
declare
  n    int;
  v_id uuid;
begin
  select count(*) into n from clubs_in_city('1100122');
  if n <> 1 then
    raise exception 'FALHOU: a cidade 1100122 devolveu % clubes ao anônimo, e não 1.', n;
  end if;

  select c.id into v_id from clubs_in_city('1100122') c;
  if v_id is distinct from current_setting('test.club_a')::uuid then
    raise exception 'FALHOU: a cidade 1100122 devolveu um clube que não é o A.';
  end if;

  if pg_get_function_result('clubs_in_city(text)'::regprocedure) <> 'TABLE(id uuid, name text)' then
    raise exception 'FALHOU: `clubs_in_city` devolve mais do que `id` e `name`.';
  end if;
end;
$$;

-- REQ-008: without a code, with an empty code or for a city without clubs: 0 clubs
do $$
declare
  v_code text;
  n      int;
begin
  foreach v_code in array array[null, '', '9999999']::text[] loop
    select count(*) into n from clubs_in_city(v_code);
    if n <> 0 then
      raise exception 'FALHOU: `clubs_in_city` com o código % devolveu % clubes.', quote_nullable(v_code), n;
    end if;
  end loop;
end;
$$;

-- REQ-008: an anonymous visitor cannot read the club table directly
do $$
declare n int;
begin
  select count(*) into n from club;
  if n <> 0 then
    raise exception 'FALHOU: o anônimo leu % linhas direto da tabela `club`.', n;
  end if;
end;
$$;

reset role;
update club set city_ibge_code = '1100122', blocked_at = now()
 where id = current_setting('test.club_b')::uuid;
set local role anon;

-- REQ-008: all clubs of the city are shown, including a blocked one
do $$
declare n int;
begin
  select count(*) into n from clubs_in_city('1100122');
  if n <> 2 then
    raise exception 'FALHOU: a cidade com um clube bloqueado devolveu % clubes, e não 2.', n;
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.user_a'))::text,
  true
);
set local role authenticated;

-- REQ-008: a club officer cannot change, clear or create a club with a city IBGE code
do $$
declare
  v_club_a uuid := current_setting('test.club_a')::uuid;
  n        int;
begin
  begin
    update club set city_ibge_code = '1100205' where id = v_club_a;
    raise exception 'FALHOU: o presidente mudou a cidade do próprio clube.';
  exception when insufficient_privilege then null;
  end;

  begin
    update club set city_ibge_code = null where id = v_club_a;
    raise exception 'FALHOU: o presidente apagou a cidade do próprio clube.';
  exception when insufficient_privilege then null;
  end;

  -- No `returning`: the read policy would refuse it with the same errcode.
  begin
    insert into club (
      name, city, state, division, district, cnpj, address,
      president_name, president_whatsapp, secretary_name, secretary_whatsapp,
      slug, city_ibge_code
    ) values (
      'Clube Falso', 'Ji-Paraná', 'RO', 'A', 'LD-1', '99888777000166', 'Rua Um, 1',
      'Ana Costa', '69999990000', 'Pedro Lima', '69999990001',
      'clube-falso-1a2b', '1100122'
    );
    raise exception 'FALHOU: uma conta comum criou um clube já numa cidade.';
  exception when insufficient_privilege then null;
  end;

  -- Positive control: other columns of the own club stay editable.
  update club set name = 'Clube A Renomeado' where id = v_club_a;
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'FALHOU: o presidente não conseguiu mudar o nome do próprio clube.';
  end if;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.admin'))::text,
  true
);
set local role authenticated;

-- REQ-008: the platform admin changes the city of a club
do $$
declare n int;
begin
  update club set city_ibge_code = '1100205' where id = current_setting('test.club_a')::uuid;
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'FALHOU: o administrador não conseguiu mudar a cidade do clube.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- REQ-008: a city IBGE code outside the 7-digit format is refused
do $$
begin
  begin
    update club set city_ibge_code = '110012' where id = current_setting('test.club_a')::uuid;
    raise exception 'FALHOU: o banco aceitou um código de cidade com 6 dígitos.';
  exception when check_violation then null;
  end;
end;
$$;

-- REQ-008: the lookup is open to signed-in users and the guard trigger function is closed
do $$
begin
  if not has_function_privilege('authenticated', 'clubs_in_city(text)', 'execute') then
    raise exception 'FALHOU: quem entrou não pode executar `clubs_in_city`.';
  end if;

  if has_function_privilege('anon', 'assert_city_ibge_code_guarded()', 'execute')
     or has_function_privilege('authenticated', 'assert_city_ibge_code_guarded()', 'execute') then
    raise exception 'FALHOU: a função do gatilho da cidade do clube está aberta.';
  end if;
end;
$$;

reset role;
rollback to savepoint antes_da_cidade_do_clube;

-- ============================================================================
-- Membership request (0022)
--
-- Whoever asks to sign up has not signed in: the function is open to `anon`, and
-- the table is closed to everybody. Rows are counted as the owner, because no
-- app role can read them; each block switches to `anon` only for the call.
-- ============================================================================

savepoint antes_do_pedido_de_cadastro;

-- REQ-010: "João Silva", (69) 99999-0001, password "abcdefgh" with 8 characters: 1 request sent
-- envio válido cria 1 pedido pendente
do $$
declare
  v_club_a  uuid := current_setting('test.club_a')::uuid;
  v_before  int;
  v_outcome text;
  n         int;
begin
  select count(*) into v_before from membership_request;

  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'João Silva', '69999990001', 'abcdefgh');
  reset role;

  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o envio válido devolveu %, e não submitted.', v_outcome;
  end if;

  select count(*) into n from membership_request;
  if n <> v_before + 1 then
    raise exception 'FALHOU: o envio válido criou % pedidos, e não 1.', n - v_before;
  end if;

  select count(*) into n
    from membership_request
   where club_id = v_club_a
     and full_name = 'João Silva'
     and whatsapp = '69999990001'
     and status = 'pending'
     and decided_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o pedido não ficou pendente no clube escolhido.';
  end if;
end;
$$;

-- REQ-011: the REQ-010 blocks below resubmit the same name; their requests leave 'pending' so the duplicate name rule does not apply
update membership_request set status = 'rejected', decided_at = now() where full_name = 'João Silva';

create function test_reject_new_request() returns trigger
language plpgsql
as $$
begin
  update membership_request set status = 'rejected', decided_at = now() where id = new.id;
  return null;
end;
$$;

create trigger test_reject_new_request after insert on membership_request
  for each row execute function test_reject_new_request();

-- REQ-010: password "abcdefghi" with 9 characters and password "12345678", only digits: 1 request sent each
-- senha de 9 e só números aceitas
do $$
declare
  v_club_a   uuid := current_setting('test.club_a')::uuid;
  v_password text;
  v_before   int;
  v_outcome  text;
  n          int;
begin
  foreach v_password in array array['abcdefghi', '12345678'] loop
    select count(*) into v_before from membership_request;

    set local role anon;
    v_outcome := submit_membership_request(v_club_a, 'João Silva', '69999990001', v_password);
    reset role;

    if v_outcome is distinct from 'submitted' then
      raise exception 'FALHOU: a senha % devolveu %, e não submitted.', v_password, v_outcome;
    end if;

    select count(*) into n from membership_request;
    if n <> v_before + 1 then
      raise exception 'FALHOU: a senha % criou % pedidos, e não 1.', v_password, n - v_before;
    end if;
  end loop;
end;
$$;

drop trigger test_reject_new_request on membership_request;
drop function test_reject_new_request();

-- REQ-010: "João Silva", (69) 99999-0001, password "abcdefg" with 7 characters: 0 requests
-- senha de 7 recusada
do $$
declare
  v_before int;
  n        int;
begin
  select count(*) into v_before from membership_request;

  begin
    set local role anon;
    perform submit_membership_request(current_setting('test.club_a')::uuid, 'João Silva', '69999990001', 'abcdefg');
    raise exception 'FALHOU: o banco aceitou uma senha com 7 caracteres.';
  exception when check_violation then null;
  end;
  reset role;

  select count(*) into n from membership_request;
  if n <> v_before then
    raise exception 'FALHOU: a senha curta deixou pedido gravado.';
  end if;
end;
$$;

-- REQ-010: name "João" without a surname: 0 requests
-- nome sem sobrenome recusado
do $$
declare
  v_before int;
  n        int;
begin
  select count(*) into v_before from membership_request;

  begin
    set local role anon;
    perform submit_membership_request(current_setting('test.club_a')::uuid, 'João', '69999990001', 'abcdefgh');
    raise exception 'FALHOU: o banco aceitou um nome sem sobrenome.';
  exception when check_violation then null;
  end;
  reset role;

  select count(*) into n from membership_request;
  if n <> v_before then
    raise exception 'FALHOU: o nome sem sobrenome deixou pedido gravado.';
  end if;
end;
$$;

-- REQ-010: the password is never stored as text, only as a hash
-- senha guardada só como hash
do $$
declare n int;
begin
  select count(*) into n from membership_request;
  if n = 0 then
    raise exception 'FALHOU: não há pedido para conferir o hash da senha.';
  end if;

  select count(*) into n
    from membership_request
   where full_name = 'João Silva'
     and password_hash <> 'abcdefgh'
     and password_hash = extensions.crypt('abcdefgh', password_hash);
  if n <> 1 then
    raise exception 'FALHOU: a senha não foi guardada só como hash.';
  end if;

  select count(*) into n
    from membership_request
   where password_hash in ('abcdefgh', 'abcdefghi', '12345678');
  if n <> 0 then
    raise exception 'FALHOU: há senha gravada em texto.';
  end if;
end;
$$;

-- REQ-010: a request for a Club that does not exist: 0 requests
-- clube inexistente recusado
do $$
declare
  v_before int;
  n        int;
begin
  select count(*) into v_before from membership_request;

  begin
    set local role anon;
    perform submit_membership_request(gen_random_uuid(), 'João Silva', '69999990001', 'abcdefgh');
    raise exception 'FALHOU: o banco aceitou um pedido para um clube que não existe.';
  exception when foreign_key_violation or restrict_violation then null;
  end;
  reset role;

  select count(*) into n from membership_request;
  if n <> v_before then
    raise exception 'FALHOU: o clube inexistente deixou pedido gravado.';
  end if;
end;
$$;

set local role anon;

-- REQ-010: without signing in nobody reads or writes the membership requests directly
-- anônimo não toca a tabela
do $$
begin
  begin
    perform 1 from membership_request;
    raise exception 'FALHOU: o anônimo leu a tabela de pedidos.';
  exception when insufficient_privilege then null;
  end;

  begin
    insert into membership_request (club_id, full_name, whatsapp, password_hash)
    values (current_setting('test.club_a')::uuid, 'Ana Costa', '69999990005', 'x');
    raise exception 'FALHOU: o anônimo inseriu direto na tabela de pedidos.';
  exception when insufficient_privilege then null;
  end;

  begin
    update membership_request set full_name = 'Ana Costa';
    raise exception 'FALHOU: o anônimo alterou a tabela de pedidos.';
  exception when insufficient_privilege then null;
  end;

  begin
    delete from membership_request;
    raise exception 'FALHOU: o anônimo apagou da tabela de pedidos.';
  exception when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', current_setting('test.user_a'))::text,
  true
);
set local role authenticated;

-- REQ-010: even the president of the chosen Club does not read the table directly
-- logado não lê a tabela direto
do $$
begin
  begin
    perform 1 from membership_request;
    raise exception 'FALHOU: o presidente leu a tabela de pedidos direto.';
  exception when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- REQ-010: whoever asks to sign up, signed in or not, can send the request
-- função aberta a anônimo e logado
do $$
begin
  if not has_function_privilege('anon', 'submit_membership_request(uuid, text, text, text)', 'execute') then
    raise exception 'FALHOU: quem não entrou não pode enviar o pedido de cadastro.';
  end if;

  if not has_function_privilege('authenticated', 'submit_membership_request(uuid, text, text, text)', 'execute') then
    raise exception 'FALHOU: quem entrou não pode enviar o pedido de cadastro.';
  end if;
end;
$$;

reset role;
rollback to savepoint antes_do_pedido_de_cadastro;

-- ============================================================================
-- Duplicate member name (0023)
--
-- Two clubs of its own, so the names of the seed do not interfere. Rows are
-- counted as the owner; the helper switches to `anon` only for the call.
-- ============================================================================

savepoint antes_do_nome_repetido;

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
begin
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'Nome A', 'Cidade Exemplo', 'RO', 'A', 'LD-4',
    '77888999000101', 'Rua Um, 1',
    'Rosa Dias', '69999990011', 'Caio Nunes', '69999990012',
    'nome-a-1a2b'
  ) returning id into v_club_a;

  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'Nome B', 'Vila Exemplo', 'RO', 'A', 'LD-4',
    '77888999000202', 'Rua Dois, 2',
    'Lia Moura', '69999990013', 'Davi Rocha', '69999990014',
    'nome-b-3c4d'
  ) returning id into v_club_b;

  insert into member (club_id, first_name, last_name, active) values
    (v_club_a, 'Maria', 'Souza', true),
    (v_club_a, 'João', 'Silva', true),
    (v_club_a, 'Paulo', 'Lima', false);

  perform set_config('test.name_club_a', v_club_a::text, true);
  perform set_config('test.name_club_b', v_club_b::text, true);
end;
$$;

-- Sends one request as `anon` and checks the answer and how many rows it created.
create function test_name_request(
  p_case text, p_club_id uuid, p_name text, p_outcome text, p_created int
) returns void
language plpgsql
as $$
declare
  v_before  int;
  v_outcome text;
  n         int;
begin
  select count(*) into v_before from membership_request;

  set local role anon;
  v_outcome := submit_membership_request(p_club_id, p_name, '69999990001', 'abcdefgh');
  reset role;

  if v_outcome is distinct from p_outcome then
    raise exception 'FALHOU: % devolveu %, e não %.', p_case, v_outcome, p_outcome;
  end if;

  select count(*) into n from membership_request;
  if n <> v_before + p_created then
    raise exception 'FALHOU: % criou % pedidos, e não %.', p_case, n - v_before, p_created;
  end if;
end;
$$;

-- REQ-012: the REQ-011 blocks below resubmit the same WhatsApp; each new request gets a number of its own so the WhatsApp rule does not apply
create function test_free_name_whatsapp() returns trigger
language plpgsql
as $$
begin
  new.whatsapp := '6880000' || lpad((select count(*) from membership_request)::text, 4, '0');
  return new;
end;
$$;

create trigger test_free_name_whatsapp before insert on membership_request
  for each row execute function test_free_name_whatsapp();

-- REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza": 0 requests, 1 duplicate name notice
-- nome igual a associado ativo
do $$
begin
  perform test_name_request('nome igual a associado ativo', current_setting('test.name_club_a')::uuid, 'Maria Souza', 'duplicate_name', 0);
end;
$$;

-- REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza Lima": 1 request sent
-- nome com palavra a mais
do $$
begin
  perform test_name_request('nome com palavra a mais', current_setting('test.name_club_a')::uuid, 'Maria Souza Lima', 'submitted', 1);
end;
$$;

-- REQ-011: "João Silva" with 120 points, registered by the board, someone asks for "João Silva": 0 requests, 1 notice
-- nome igual a associado da Diretoria
do $$
begin
  perform test_name_request('nome igual a associado da Diretoria', current_setting('test.name_club_a')::uuid, 'João Silva', 'duplicate_name', 0);
end;
$$;

-- REQ-011: "João Silva" in the Club, someone asks for "joao  silva": 0 requests, 1 notice
-- sem acento e com espaço a mais
do $$
begin
  perform test_name_request('sem acento e com espaço a mais', current_setting('test.name_club_a')::uuid, 'joao  silva', 'duplicate_name', 0);
end;
$$;

-- REQ-011: "Paulo Lima" left the Club, someone asks for "Paulo Lima": 0 requests, 1 notice
-- associado que saiu
do $$
begin
  perform test_name_request('associado que saiu', current_setting('test.name_club_a')::uuid, 'Paulo Lima', 'duplicate_name', 0);
end;
$$;

-- REQ-011: request of "Ana Costa" rejected, another person asks for "Ana Costa": 1 request sent
-- pedido recusado não conta
insert into membership_request (club_id, full_name, whatsapp, password_hash, status, decided_at)
values (current_setting('test.name_club_a')::uuid, 'Ana Costa', '69999990009', 'x', 'rejected', now());

do $$
begin
  perform test_name_request('pedido recusado não conta', current_setting('test.name_club_a')::uuid, 'Ana Costa', 'submitted', 1);
end;
$$;

-- REQ-011: request of "Ana Costa" waiting, another person asks for "Ana Costa" in the same Club: 0 requests, 1 notice
-- pedido aguardando conta
do $$
begin
  perform test_name_request('pedido aguardando conta', current_setting('test.name_club_a')::uuid, 'Ana Costa', 'duplicate_name', 0);
end;
$$;

-- REQ-011: "Maria Souza" in Club A, a person asks for "Maria Souza" in Club B: 1 request sent
-- mesmo nome em outro clube
do $$
begin
  perform test_name_request('mesmo nome em outro clube', current_setting('test.name_club_b')::uuid, 'Maria Souza', 'submitted', 1);
end;
$$;

-- REQ-011: an approved request with the same name and no member does not count: 1 request sent
-- pedido aprovado não conta
insert into membership_request (club_id, full_name, whatsapp, password_hash, status, decided_at)
values (current_setting('test.name_club_a')::uuid, 'Rita Alves', '69999990009', 'x', 'approved', now());

do $$
begin
  perform test_name_request('pedido aprovado não conta', current_setting('test.name_club_a')::uuid, 'Rita Alves', 'submitted', 1);
end;
$$;

-- REQ-011: the helper that builds the comparable name is closed to the app roles
-- função auxiliar fechada
do $$
begin
  if has_function_privilege('anon', 'comparable_name(text)', 'execute')
     or has_function_privilege('authenticated', 'comparable_name(text)', 'execute') then
    raise exception 'FALHOU: a função `comparable_name` está aberta.';
  end if;
end;
$$;

drop trigger test_free_name_whatsapp on membership_request;
drop function test_free_name_whatsapp();

reset role;
rollback to savepoint antes_do_nome_repetido;

-- ============================================================================
-- Membership decision (0024)
-- ============================================================================

savepoint antes_da_decisao_do_pedido;

reset role;
select set_config('request.jwt.claims', null, true);

-- Group 7 revoked the president of club B for good; this group needs that board back.
insert into club_access (club_id, role, member_id, auth_user_id)
values (
  current_setting('test.club_b')::uuid,
  'president',
  current_setting('test.revoked_member')::uuid,
  current_setting('test.user_b')::uuid
);

-- Only the requests below exist inside this group.
delete from membership_request;

do $$
declare
  v_a    uuid := current_setting('test.club_a')::uuid;
  v_b    uuid := current_setting('test.club_b')::uuid;
  v_hash text := extensions.crypt('abcdefgh', extensions.gen_salt('bf'));
  v_id   uuid;
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash, created_at)
  values (v_a, 'Carlos Pereira', '69999990004', v_hash, now() - interval '3 hours')
  returning id into v_id;
  perform set_config('test.req_carlos', v_id::text, true);

  insert into membership_request (club_id, full_name, whatsapp, password_hash, created_at)
  values (v_a, 'João Silva', '69999990001', v_hash, now() - interval '2 hours')
  returning id into v_id;
  perform set_config('test.req_joao', v_id::text, true);

  insert into membership_request (club_id, full_name, whatsapp, password_hash, created_at)
  values (v_a, 'Rita Alves Lima', '69999990006', v_hash, now() - interval '1 hour')
  returning id into v_id;
  perform set_config('test.req_rita', v_id::text, true);

  insert into membership_request (club_id, full_name, whatsapp, password_hash, created_at)
  values (v_b, 'Bruno Melo', '69999990007', v_hash, now())
  returning id into v_id;
  perform set_config('test.req_bruno', v_id::text, true);
end;
$$;

-- Opens the session of one app role; `reset role` goes back to the owner.
create function test_decision_session(p_user text) returns void
language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true);
end;
$$;

-- Everything an approval creates, counted as the owner.
create function test_decision_totals() returns text
language sql as $$
  select format('member=%s users=%s identities=%s access=%s',
    (select count(*) from member), (select count(*) from auth.users),
    (select count(*) from auth.identities), (select count(*) from member_access));
$$;

-- An approval refused with `p_state` creates nothing and keeps the request waiting.
create function test_refused_approval(p_case text, p_user text, p_request uuid, p_state text) returns void
language plpgsql as $$
declare
  v_before text := test_decision_totals();
  v_status text;
begin
  perform test_decision_session(p_user);
  begin
    set local role authenticated;
    perform approve_membership_request(p_request);
    raise exception 'FALHOU: % aprovou o pedido.', p_case;
  exception
    when others then
      if sqlstate <> p_state then raise; end if;
  end;
  reset role;

  if test_decision_totals() <> v_before then
    raise exception 'FALHOU: % criou registros: % -> %.', p_case, v_before, test_decision_totals();
  end if;
  select status::text into v_status from membership_request where id = p_request;
  if v_status <> 'pending' then
    raise exception 'FALHOU: % deixou o pedido %.', p_case, v_status;
  end if;
end;
$$;

savepoint caso_da_decisao;

-- REQ-037: request of "Carlos Pereira", (69) 99999-0004: the board sees 1 request with name, Club and WhatsApp
-- Diretoria vê o pedido com nome, clube e WhatsApp
do $$
declare
  n int;
  r record;
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  select count(*) into n from club_membership_requests() where full_name = 'Carlos Pereira';
  if n <> 1 then
    raise exception 'FALHOU: a Diretoria vê % pedidos de Carlos.', n;
  end if;

  select * into r from club_membership_requests() where full_name = 'Carlos Pereira';
  reset role;

  if r.id <> current_setting('test.req_carlos')::uuid
     or r.club_id <> current_setting('test.club_a')::uuid
     or r.whatsapp <> '69999990004'
     or r.club_name is distinct from (select name from club where id = current_setting('test.club_a')::uuid)
     or r.status::text <> 'pending'
     or r.decided_at is not null then
    raise exception 'FALHOU: linha errada na lista: %.', r;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: Carlos chose the wrong club and the board rejects: request rejected, 0 members created
-- recusa não cria associado
do $$
declare
  v_before text;
  v_outcome text;
begin
  v_before := test_decision_totals();
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  v_outcome := reject_membership_request(current_setting('test.req_carlos')::uuid);
  reset role;

  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a recusa devolveu %.', v_outcome;
  end if;
  if test_decision_totals() <> v_before then
    raise exception 'FALHOU: a recusa criou registros: % -> %.', v_before, test_decision_totals();
  end if;
  if not exists (select 1 from membership_request
                  where id = current_setting('test.req_carlos')::uuid and status = 'rejected' and decided_at is not null) then
    raise exception 'FALHOU: o pedido não ficou recusado com data.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: the board approves the request of "João Silva": 1 member created
-- aprovar cria o associado, a conta e o acesso
do $$
declare
  v_members int;
  v_users int;
  v_identities int;
  v_accesses int;
  v_member uuid;
  v_outcome text;
  u record;
begin
  select count(*) into v_members from member;
  select count(*) into v_users from auth.users;
  select count(*) into v_identities from auth.identities;
  select count(*) into v_accesses from member_access;
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  v_outcome := approve_membership_request(current_setting('test.req_joao')::uuid);
  reset role;

  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a aprovação devolveu %.', v_outcome;
  end if;

  if (select count(*) from member) <> v_members + 1
     or (select count(*) from auth.users) <> v_users + 1
     or (select count(*) from auth.identities) <> v_identities + 1
     or (select count(*) from member_access) <> v_accesses + 1 then
    raise exception 'FALHOU: a aprovação não criou exatamente um de cada: %.', test_decision_totals();
  end if;

  select id into v_member from member
   where club_id = current_setting('test.club_a')::uuid
     and first_name = 'João' and last_name = 'Silva' and active;
  if v_member is null then
    raise exception 'FALHOU: o associado João Silva não nasceu ativo no clube A.';
  end if;

  select * into u from auth.users where email = '69999990001@clube.invalid';
  if u.id is null then
    raise exception 'FALHOU: a conta de entrada não foi criada.';
  end if;
  if u.encrypted_password is distinct from
       (select password_hash from membership_request where id = current_setting('test.req_joao')::uuid)
     or extensions.crypt('abcdefgh', u.encrypted_password) is distinct from u.encrypted_password then
    raise exception 'FALHOU: a conta não entra com a senha do pedido.';
  end if;
  if coalesce(u.raw_user_meta_data, '{}'::jsonb) ? 'senha_inicial' then
    raise exception 'FALHOU: a conta nasceu marcada com senha inicial.';
  end if;
  if (select count(*) from auth.identities where user_id = u.id) <> 1 then
    raise exception 'FALHOU: a conta nasceu sem identidade.';
  end if;

  if not exists (select 1 from member_access
                  where club_id = current_setting('test.club_a')::uuid and member_id = v_member
                    and auth_user_id = u.id and whatsapp = '69999990001') then
    raise exception 'FALHOU: o acesso do associado está errado.';
  end if;
  if not exists (select 1 from membership_request
                  where id = current_setting('test.req_joao')::uuid and status = 'approved' and decided_at is not null) then
    raise exception 'FALHOU: o pedido não ficou aprovado com data.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: a name with more than two words, "Rita Alves Lima", is split on the first space
-- sobrenome com duas palavras
do $$
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  perform approve_membership_request(current_setting('test.req_rita')::uuid);
  reset role;

  if not exists (select 1 from member
                  where club_id = current_setting('test.club_a')::uuid
                    and first_name = 'Rita' and last_name = 'Alves Lima') then
    raise exception 'FALHOU: o nome com três palavras foi dividido errado.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: after every request of the Club is decided, the board list has 0 rows
-- lista só os aguardando
do $$
declare
  n int;
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  select count(*) into n from club_membership_requests();
  if n <> 3 then
    raise exception 'FALHOU: a lista começou com % pedidos, e não 3.', n;
  end if;

  perform approve_membership_request(current_setting('test.req_joao')::uuid);
  perform approve_membership_request(current_setting('test.req_rita')::uuid);
  perform reject_membership_request(current_setting('test.req_carlos')::uuid);

  select count(*) into n from club_membership_requests();
  if n <> 0 then
    raise exception 'FALHOU: a lista ainda tem % pedidos decididos.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: pending requests come from the oldest to the newest
-- mais antigo primeiro
do $$
declare
  v_names text[];
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  select array_agg(t.full_name order by t.position) into v_names
    from club_membership_requests() with ordinality
      as t(id, club_id, club_name, full_name, whatsapp, status, created_at, decided_at, position);

  if v_names is distinct from array['Carlos Pereira', 'João Silva', 'Rita Alves Lima'] then
    raise exception 'FALHOU: ordem da lista: %.', v_names;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: approving the same request twice creates nothing the second time
-- aprovar duas vezes
do $$
declare
  v_before text;
  v_outcome text;
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  perform approve_membership_request(current_setting('test.req_joao')::uuid);
  reset role;
  v_before := test_decision_totals();

  set local role authenticated;
  v_outcome := approve_membership_request(current_setting('test.req_joao')::uuid);
  reset role;

  if v_outcome is distinct from 'already_decided' then
    raise exception 'FALHOU: a segunda aprovação devolveu %.', v_outcome;
  end if;
  if test_decision_totals() <> v_before then
    raise exception 'FALHOU: a segunda aprovação criou registros: % -> %.', v_before, test_decision_totals();
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: rejecting an approved request answers already_decided and keeps it approved
-- recusar pedido já decidido
do $$
declare
  v_outcome text;
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  perform approve_membership_request(current_setting('test.req_joao')::uuid);
  v_outcome := reject_membership_request(current_setting('test.req_joao')::uuid);
  reset role;

  if v_outcome is distinct from 'already_decided' then
    raise exception 'FALHOU: recusar pedido aprovado devolveu %.', v_outcome;
  end if;
  if (select status::text from membership_request where id = current_setting('test.req_joao')::uuid) <> 'approved' then
    raise exception 'FALHOU: o pedido aprovado mudou de situação.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: the board of Club B neither lists nor decides a request of Club A
-- Clube B não lista nem decide pedido do A
do $$
declare
  v_names text[];
begin
  perform test_decision_session(current_setting('test.user_b'));
  set local role authenticated;
  select array_agg(full_name) into v_names from club_membership_requests();
  reset role;
  if v_names is distinct from array['Bruno Melo'] then
    raise exception 'FALHOU: a Diretoria B vê %.', v_names;
  end if;

  perform test_refused_approval('a Diretoria B', current_setting('test.user_b'), current_setting('test.req_carlos')::uuid, '42501');

  perform test_decision_session(current_setting('test.user_b'));
  begin
    set local role authenticated;
    perform reject_membership_request(current_setting('test.req_carlos')::uuid);
    raise exception 'FALHOU: a Diretoria B recusou o pedido do clube A.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  if (select status::text from membership_request where id = current_setting('test.req_carlos')::uuid) <> 'pending' then
    raise exception 'FALHOU: o pedido do clube A mudou de situação.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: the platform administrator without club access sees nothing and decides nothing
-- administrador não decide pedido
do $$
declare
  n int;
begin
  perform test_decision_session(current_setting('test.admin'));
  set local role authenticated;
  select count(*) into n from club_membership_requests();
  reset role;
  if n <> 0 then
    raise exception 'FALHOU: o administrador vê % pedidos.', n;
  end if;

  perform test_refused_approval('o administrador', current_setting('test.admin'), current_setting('test.req_carlos')::uuid, '42501');

  perform test_decision_session(current_setting('test.admin'));
  begin
    set local role authenticated;
    perform reject_membership_request(current_setting('test.req_carlos')::uuid);
    raise exception 'FALHOU: o administrador recusou o pedido do clube A.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  if (select status::text from membership_request where id = current_setting('test.req_carlos')::uuid) <> 'pending' then
    raise exception 'FALHOU: o pedido do clube A mudou de situação.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: anonymous can neither run the decision functions nor read member_access
-- anônimo nada
do $$
declare
  f text;
begin
  foreach f in array array[
    'club_membership_requests()', 'approve_membership_request(uuid)',
    'reject_membership_request(uuid)', 'create_member_login(text, text)'
  ] loop
    if has_function_privilege('anon', f, 'execute') then
      raise exception 'FALHOU: `%` está aberta a anônimo.', f;
    end if;
    if f <> 'create_member_login(text, text)' and not has_function_privilege('authenticated', f, 'execute') then
      raise exception 'FALHOU: `%` está fechada a quem entrou.', f;
    end if;
  end loop;

  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform count(*) from member_access;
    raise exception 'FALHOU: anônimo leu `member_access`.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: create_member_login is closed to authenticated users
-- criar conta fechado
do $$
begin
  if has_function_privilege('authenticated', 'create_member_login(text, text)', 'execute') then
    raise exception 'FALHOU: `create_member_login` está aberta a quem entrou.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: member_access is read by the Club board and by its owner only
-- acesso lido pela Diretoria e pelo dono
do $$
declare
  n int;
  v_joao uuid;
  v_whatsapp text;
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  perform approve_membership_request(current_setting('test.req_joao')::uuid);
  reset role;

  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  select count(*) into n from member_access;
  reset role;
  if n <> 1 then
    raise exception 'FALHOU: a Diretoria A lê % acesso(s), e não 1.', n;
  end if;

  perform test_decision_session(current_setting('test.user_b'));
  set local role authenticated;
  select count(*) into n from member_access;
  reset role;
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria B lê % acesso(s), e não 0.', n;
  end if;

  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  perform approve_membership_request(current_setting('test.req_rita')::uuid);
  reset role;
  select auth_user_id into v_joao from member_access where whatsapp = '69999990001';

  perform test_decision_session(v_joao::text);
  set local role authenticated;
  select count(*), min(whatsapp) into n, v_whatsapp from member_access;
  reset role;
  if n <> 1 or v_whatsapp <> '69999990001' then
    raise exception 'FALHOU: o associado lê % acesso(s), e não só o próprio.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: nobody writes member_access directly
-- ninguém escreve o acesso direto
do $$
begin
  perform test_decision_session(current_setting('test.user_a'));
  set local role authenticated;
  perform approve_membership_request(current_setting('test.req_joao')::uuid);

  begin
    insert into member_access (club_id, member_id, auth_user_id, whatsapp)
    select club_id, member_id, auth_user_id, whatsapp from member_access;
    raise exception 'FALHOU: a Diretoria fez insert direto em `member_access`.';
  exception
    when insufficient_privilege then null;
  end;

  begin
    update member_access set whatsapp = '69988880001';
    raise exception 'FALHOU: a Diretoria fez update do whatsapp direto em `member_access`.';
  exception
    when insufficient_privilege then null;
  end;

  begin
    update member_access set club_id = current_setting('test.club_b')::uuid;
    raise exception 'FALHOU: a Diretoria fez update do clube direto em `member_access`.';
  exception
    when insufficient_privilege then null;
  end;

  begin
    delete from member_access;
    raise exception 'FALHOU: a Diretoria fez delete direto em `member_access`.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: an access only points to a member of the same Club
-- acesso só com associado do mesmo clube
do $$
declare
  v_member uuid;
  v_user uuid := gen_random_uuid();
begin
  select id into v_member from member
   where club_id = current_setting('test.club_a')::uuid and first_name = 'Maria' and last_name = 'Silva';
  insert into auth.users (id, email) values (v_user, 'acesso.cruzado@exemplo.test');

  begin
    insert into member_access (club_id, member_id, auth_user_id, whatsapp)
    values (current_setting('test.club_b')::uuid, v_member, v_user, '69999990008');
    raise exception 'FALHOU: o acesso do clube B apontou para associado do clube A.';
  exception
    when foreign_key_violation or restrict_violation then null;
  end;
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: a blocked Club approves nothing
-- clube bloqueado não aprova
do $$
begin
  update club set blocked_at = now() where id = current_setting('test.club_a')::uuid;
  perform test_refused_approval('o clube bloqueado', current_setting('test.user_a'), current_setting('test.req_joao')::uuid, 'P0003');
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: a WhatsApp that already has an account is not approved
-- número com conta não aprova
do $$
begin
  insert into auth.users (id, email) values (gen_random_uuid(), '69999990006@clube.invalid');
  perform test_refused_approval('o número com conta', current_setting('test.user_a'), current_setting('test.req_rita')::uuid, 'P0005');
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

savepoint caso_da_decisao;

-- REQ-037: a member with the same exact name created after the request blocks the approval
-- associado com o mesmo nome criado depois
do $$
begin
  insert into member (club_id, first_name, last_name)
  values (current_setting('test.club_a')::uuid, 'João', 'Silva');
  perform test_refused_approval('o nome repetido', current_setting('test.user_a'), current_setting('test.req_joao')::uuid, '23505');
end;
$$;

reset role;
rollback to savepoint caso_da_decisao;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint antes_da_decisao_do_pedido;

-- ============================================================================
-- WhatsApp in use (0025)
-- ============================================================================

savepoint antes_do_whatsapp_em_uso;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the requests below exist inside this group.
delete from membership_request;

-- Sends one request as `anon` and checks the answer and how many rows it created.
create function test_whatsapp_request(
  p_case text, p_club_id uuid, p_name text, p_whatsapp text, p_outcome text, p_created int
) returns void
language plpgsql
as $$
declare
  v_before  int;
  v_outcome text;
  n         int;
begin
  select count(*) into v_before from membership_request;

  set local role anon;
  v_outcome := submit_membership_request(p_club_id, p_name, p_whatsapp, 'abcdefgh');
  reset role;

  if v_outcome is distinct from p_outcome then
    raise exception 'FALHOU: % devolveu %, e não %.', p_case, v_outcome, p_outcome;
  end if;

  select count(*) into n from membership_request;
  if n <> v_before + p_created then
    raise exception 'FALHOU: % criou % pedidos, e não %.', p_case, n - v_before, p_created;
  end if;
end;
$$;

savepoint caso_do_whatsapp;

-- REQ-012: Maria asks to sign up with (69) 99999-0001, which belongs to João's access: 0 requests, 1 number in use notice
-- número do Acesso do João
do $$
declare
  v_id     uuid;
  v_member uuid;
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash)
  values (current_setting('test.club_a')::uuid, 'João Silva', '69999990001',
          extensions.crypt('abcdefgh', extensions.gen_salt('bf')))
  returning id into v_id;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  perform approve_membership_request(v_id);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  select member_id into v_member from member_access where whatsapp = '69999990001';
  if v_member is null then
    raise exception 'FALHOU: o acesso do João não foi criado.';
  end if;
  perform set_config('test.joao_member', v_member::text, true);
end;
$$;

do $$
begin
  perform test_whatsapp_request('número do Acesso do João', current_setting('test.club_a')::uuid, 'Maria Souza', '69999990001', 'whatsapp_in_use', 0);
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: Maria asks to sign up with (69) 99999-0005, her son's, which is not in use: 1 request sent
-- número livre
do $$
begin
  perform test_whatsapp_request('número livre', current_setting('test.club_a')::uuid, 'Maria Souza', '69999990005', 'submitted', 1);
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: Carlos, rejected in Club A, asks to sign up in Club B with (69) 99999-0004: 1 request sent
-- recusado pede em outro clube
insert into membership_request (club_id, full_name, whatsapp, password_hash)
values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004', 'x');

do $$
declare
  v_id uuid;
begin
  select id into v_id from membership_request where full_name = 'Carlos Pereira';
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  perform reject_membership_request(v_id);
  reset role;
  perform set_config('request.jwt.claims', null, true);
end;
$$;

do $$
begin
  perform test_whatsapp_request('recusado pede em outro clube', current_setting('test.club_b')::uuid, 'Carlos Pereira', '69999990004', 'submitted', 1);
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: Carlos's request waiting in Club A, new request in Club B with (69) 99999-0004: 0 requests, 1 notice
-- aguardando em outro clube
insert into membership_request (club_id, full_name, whatsapp, password_hash)
values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004', 'x');

do $$
begin
  perform test_whatsapp_request('aguardando em outro clube', current_setting('test.club_b')::uuid, 'Carlos Pereira', '69999990004', 'whatsapp_in_use', 0);
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: João forgot the password and uses the access link with his own (69) 99999-0001: 1 access saved
-- o próprio número não conta
do $$
declare
  v_id     uuid;
  v_member uuid;
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash)
  values (current_setting('test.club_a')::uuid, 'João Silva', '69999990001',
          extensions.crypt('abcdefgh', extensions.gen_salt('bf')))
  returning id into v_id;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  perform approve_membership_request(v_id);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  select member_id into v_member from member_access where whatsapp = '69999990001';
  if v_member is null then
    raise exception 'FALHOU: o acesso do João não foi criado.';
  end if;
  perform set_config('test.joao_member', v_member::text, true);
end;
$$;

do $$
declare
  v_joao uuid := current_setting('test.joao_member')::uuid;
begin
  if whatsapp_in_use('69999990001', v_joao) is distinct from false then
    raise exception 'FALHOU: o próprio número do João contou como em uso.';
  end if;
  if whatsapp_in_use('69999990001') is distinct from true then
    raise exception 'FALHOU: sem exceção, o número do João deveria estar em uso.';
  end if;
  if whatsapp_in_use('69999990001', current_setting('test.revoked_member')::uuid) is distinct from true then
    raise exception 'FALHOU: a exceção de outro associado liberou o número do João.';
  end if;
  if (select count(*) from member_access where member_id = v_joao) <> 1 then
    raise exception 'FALHOU: o João deveria ter 1 acesso.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: the number of a board account is in use, except for the board member's own access
-- número da Diretoria
do $$
declare
  v_user uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values (v_user, '69999990008@clube.invalid');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (current_setting('test.club_b')::uuid, 'president',
          current_setting('test.revoked_member')::uuid, v_user);
end;
$$;

do $$
begin
  perform test_whatsapp_request('número da Diretoria', current_setting('test.club_a')::uuid, 'Maria Souza', '69999990008', 'whatsapp_in_use', 0);
end;
$$;

do $$
begin
  if whatsapp_in_use('69999990008', current_setting('test.revoked_member')::uuid) is distinct from false then
    raise exception 'FALHOU: o próprio número da Diretoria contou como em uso.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: a number sent with a mask, (69) 99999-0004, matches the waiting request
-- número com máscara
insert into membership_request (club_id, full_name, whatsapp, password_hash)
values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004', 'x');

do $$
begin
  if whatsapp_in_use('(69) 99999-0004') is distinct from true then
    raise exception 'FALHOU: o número com máscara não foi reconhecido.';
  end if;
end;
$$;

do $$
begin
  perform test_whatsapp_request('número com máscara', current_setting('test.club_b')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'whatsapp_in_use', 0);
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-012: repeated name and number in use in the same request: the name notice wins
-- nome vence o número
insert into membership_request (club_id, full_name, whatsapp, password_hash)
values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004', 'x');

do $$
begin
  perform test_whatsapp_request('nome vence o número', current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004', 'duplicate_name', 0);
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

-- REQ-012: `whatsapp_in_use` is closed to the app roles; sending the request stays open to `anon`
-- função fechada
do $$
begin
  if has_function_privilege('anon', 'whatsapp_in_use(text, uuid)', 'execute')
     or has_function_privilege('authenticated', 'whatsapp_in_use(text, uuid)', 'execute') then
    raise exception 'FALHOU: a função `whatsapp_in_use` está aberta.';
  end if;
  if not has_function_privilege('anon', 'submit_membership_request(uuid, text, text, text)', 'execute') then
    raise exception 'FALHOU: quem não entrou não pode enviar o pedido de cadastro.';
  end if;
end;
$$;

reset role;
rollback to savepoint antes_do_whatsapp_em_uso;

-- ============================================================================
-- Membership request sent (REQ-013)
--
-- Club A plays the role of "Lions Clube de Ji-Paraná".
-- ============================================================================

savepoint antes_do_pedido_enviado;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the request below exists inside this group.
delete from membership_request;

-- REQ-013: João sends the request in "Lions Clube de Ji-Paraná": 1 waiting request, 0 sign ins allowed
-- pedido enviado aguarda a diretoria
do $$
declare
  v_outcome text;
  v_id      uuid;
  n         int;
begin
  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'João Silva', '(69) 99999-0001', 'abcdefgh');
  reset role;

  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o envio do pedido devolveu %.', v_outcome;
  end if;

  select count(*) into n from membership_request;
  if n <> 1 then
    raise exception 'FALHOU: o envio criou % pedidos, e não 1.', n;
  end if;
  select id into v_id from membership_request
   where club_id = current_setting('test.club_a')::uuid and status = 'pending' and decided_at is null;
  if v_id is null then
    raise exception 'FALHOU: o pedido não ficou aguardando a diretoria.';
  end if;

  if exists (select 1 from auth.users where email = '69999990001@clube.invalid') then
    raise exception 'FALHOU: o pedido aguardando já criou uma conta de entrada.';
  end if;
  if exists (select 1 from member_access where whatsapp = '69999990001') then
    raise exception 'FALHOU: o pedido aguardando já criou um acesso.';
  end if;
  if exists (select 1 from member
              where club_id = current_setting('test.club_a')::uuid
                and first_name = 'João' and last_name = 'Silva') then
    raise exception 'FALHOU: o pedido aguardando já criou o associado.';
  end if;

  perform set_config('test.req_sent', v_id::text, true);
end;
$$;

-- REQ-013: the board approves João's request: 1 new member in the club, João can sign in
-- diretoria aprova e a conta entra
do $$
declare
  v_members  int;
  v_outcome  text;
  v_member   uuid;
  n          int;
  u          record;
begin
  select count(*) into v_members from member;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := approve_membership_request(current_setting('test.req_sent')::uuid);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a aprovação do pedido enviado devolveu %.', v_outcome;
  end if;

  select count(*) into n from member;
  if n <> v_members + 1 then
    raise exception 'FALHOU: a aprovação criou % associados, e não 1.', n - v_members;
  end if;
  select id into v_member from member
   where club_id = current_setting('test.club_a')::uuid
     and first_name = 'João' and last_name = 'Silva' and active;
  if v_member is null then
    raise exception 'FALHOU: o associado João Silva não nasceu ativo no clube.';
  end if;

  select count(*) into n from auth.users where email = '69999990001@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: há % contas de entrada para o João, e não 1.', n;
  end if;
  select * into u from auth.users where email = '69999990001@clube.invalid';
  if extensions.crypt('abcdefgh', u.encrypted_password) is distinct from u.encrypted_password then
    raise exception 'FALHOU: a conta não entra com a senha do pedido.';
  end if;
  if coalesce(u.raw_user_meta_data, '{}'::jsonb) ? 'senha_inicial' then
    raise exception 'FALHOU: a conta nasceu marcada com senha inicial.';
  end if;

  select count(*) into n from member_access
   where club_id = current_setting('test.club_a')::uuid and member_id = v_member
     and auth_user_id = u.id and whatsapp = '69999990001';
  if n <> 1 then
    raise exception 'FALHOU: o acesso do João está errado.';
  end if;
  if not exists (select 1 from membership_request
                  where id = current_setting('test.req_sent')::uuid and status = 'approved') then
    raise exception 'FALHOU: o pedido enviado não ficou aprovado.';
  end if;
end;
$$;

reset role;
rollback to savepoint antes_do_pedido_enviado;

-- ============================================================================
-- Request after rejection (REQ-014)
--
-- Club A plays the role of "Lions Clube de Ji-Paraná".
-- ============================================================================

savepoint antes_do_novo_pedido_apos_recusa;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the requests below exist inside this group.
delete from membership_request;

savepoint caso_do_novo_pedido;

-- REQ-014: Carlos, rejected in the wrong club, asks to sign up in the right club: 1 waiting request
-- clube errado, depois o certo
do $$
declare
  v_outcome text;
  v_id      uuid;
  n         int;
begin
  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o pedido no clube errado devolveu %.', v_outcome;
  end if;

  select id into v_id from membership_request
   where club_id = current_setting('test.club_a')::uuid and status = 'pending';

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := reject_membership_request(v_id);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a recusa no clube errado devolveu %.', v_outcome;
  end if;

  if exists (select 1 from auth.users where email = '69999990004@clube.invalid') then
    raise exception 'FALHOU: a recusa deixou uma conta de entrada.';
  end if;

  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_b')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o pedido no clube certo, depois da recusa, devolveu %.', v_outcome;
  end if;

  select count(*) into n from membership_request
   where club_id = current_setting('test.club_b')::uuid and status = 'pending';
  if n <> 1 then
    raise exception 'FALHOU: há % pedidos aguardando no clube certo, e não 1.', n;
  end if;
  if not exists (select 1 from membership_request where id = v_id and status = 'rejected') then
    raise exception 'FALHOU: o pedido do clube errado não continua recusado.';
  end if;
  select count(*) into n from membership_request;
  if n <> 2 then
    raise exception 'FALHOU: há % pedidos no total, e não 2.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_novo_pedido;

savepoint caso_do_novo_pedido;

-- REQ-014: Carlos, rejected in "Lions Clube de Ji-Paraná", asks again in that club three months later: 1 waiting request, approved by the board, 1 new member
-- mesmo clube, três meses depois
do $$
declare
  v_outcome text;
  v_old     uuid;
  v_new     uuid;
  v_members int;
  v_member  uuid;
  n         int;
  u         record;
begin
  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o primeiro pedido do Carlos devolveu %.', v_outcome;
  end if;

  select id into v_old from membership_request
   where club_id = current_setting('test.club_a')::uuid and status = 'pending';

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := reject_membership_request(v_old);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a recusa do primeiro pedido devolveu %.', v_outcome;
  end if;

  update membership_request
     set created_at = now() - interval '3 months', decided_at = now() - interval '3 months'
   where id = v_old;

  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'novasenha1');
  reset role;
  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o novo pedido no mesmo clube devolveu %.', v_outcome;
  end if;

  select count(*) into n from membership_request
   where club_id = current_setting('test.club_a')::uuid and status = 'pending';
  if n <> 1 then
    raise exception 'FALHOU: há % pedidos aguardando no mesmo clube, e não 1.', n;
  end if;
  select count(*) into n from membership_request where status = 'rejected';
  if n <> 1 then
    raise exception 'FALHOU: há % pedidos recusados, e não 1.', n;
  end if;
  select id into v_new from membership_request where status = 'pending';

  select count(*) into v_members from member where club_id = current_setting('test.club_a')::uuid;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := approve_membership_request(v_new);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a aprovação do novo pedido devolveu %.', v_outcome;
  end if;

  select count(*) into n from member where club_id = current_setting('test.club_a')::uuid;
  if n <> v_members + 1 then
    raise exception 'FALHOU: a aprovação criou % associados, e não 1.', n - v_members;
  end if;
  select id into v_member from member
   where club_id = current_setting('test.club_a')::uuid
     and first_name = 'Carlos' and last_name = 'Pereira' and active;
  if v_member is null then
    raise exception 'FALHOU: o associado Carlos Pereira não nasceu ativo no clube.';
  end if;

  select count(*) into n from auth.users where email = '69999990004@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: há % contas de entrada para o Carlos, e não 1.', n;
  end if;
  select * into u from auth.users where email = '69999990004@clube.invalid';
  if extensions.crypt('novasenha1', u.encrypted_password) is distinct from u.encrypted_password then
    raise exception 'FALHOU: a conta não entra com a senha do novo pedido.';
  end if;
  if extensions.crypt('abcdefgh', u.encrypted_password) = u.encrypted_password then
    raise exception 'FALHOU: a conta entra com a senha do pedido recusado.';
  end if;

  select count(*) into n from member_access
   where member_id = v_member and auth_user_id = u.id and whatsapp = '69999990004';
  if n <> 1 then
    raise exception 'FALHOU: o acesso do Carlos está errado.';
  end if;
  if not exists (select 1 from membership_request where id = v_new and status = 'approved') then
    raise exception 'FALHOU: o novo pedido não ficou aprovado.';
  end if;
  if not exists (select 1 from membership_request where id = v_old and status = 'rejected') then
    raise exception 'FALHOU: o pedido antigo não continua recusado.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_novo_pedido;

savepoint caso_do_novo_pedido;

-- REQ-014: only the rejected request is free: while the new one waits, the same name in the club and the same number in another club are refused
-- só o recusado fica livre
do $$
declare
  v_outcome text;
  v_old     uuid;
  v_before  int;
  n         int;
begin
  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o primeiro pedido do Carlos devolveu %.', v_outcome;
  end if;

  select id into v_old from membership_request where status = 'pending';

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  perform reject_membership_request(v_old);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o novo pedido depois da recusa devolveu %.', v_outcome;
  end if;

  select count(*) into v_before from membership_request;

  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_a')::uuid, 'Carlos Pereira', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'duplicate_name' then
    raise exception 'FALHOU: o terceiro pedido no mesmo clube devolveu %.', v_outcome;
  end if;
  select count(*) into n from membership_request;
  if n <> v_before then
    raise exception 'FALHOU: o nome repetido criou % pedidos, e não 0.', n - v_before;
  end if;

  set local role anon;
  v_outcome := submit_membership_request(current_setting('test.club_b')::uuid, 'Carlos Pereira Filho', '(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_outcome is distinct from 'whatsapp_in_use' then
    raise exception 'FALHOU: o mesmo número em outro clube devolveu %.', v_outcome;
  end if;
  select count(*) into n from membership_request;
  if n <> v_before then
    raise exception 'FALHOU: o número em uso criou % pedidos, e não 0.', n - v_before;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_novo_pedido;

reset role;
rollback to savepoint antes_do_novo_pedido_apos_recusa;

-- ============================================================================
-- Member sign-in (0026)
-- ============================================================================

savepoint antes_do_acesso_do_associado;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the request below exists inside this group.
delete from membership_request;

savepoint caso_do_acesso;

-- REQ-001: João, an approved Member: approving the request marks the account as a member
-- aprovar dá a marca de Associado
do $$
declare
  v_id uuid;
  v_meta jsonb;
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash)
  values (current_setting('test.club_a')::uuid, 'João Silva', '69999990001',
          extensions.crypt('abcdefgh', extensions.gen_salt('bf')))
  returning id into v_id;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  perform approve_membership_request(v_id);
  reset role;

  select raw_app_meta_data into v_meta from auth.users where email = '69999990001@clube.invalid';
  if v_meta->>'member' is distinct from 'true' then
    raise exception 'FALHOU: a conta aprovada nasceu sem a marca de Associado: %.', v_meta;
  end if;
  if v_meta->>'provider' is distinct from 'email' then
    raise exception 'FALHOU: a marca apagou as outras chaves da conta: %.', v_meta;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

-- "João Silva" with access in Club A and "Bruno Melo" with access in Club B.
do $$
declare
  v_hash   text := extensions.crypt('abcdefgh', extensions.gen_salt('bf'));
  v_member uuid;
  v_user   uuid;
begin
  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_a')::uuid, 'João', 'Silva', true)
  returning id into v_member;
  v_user := create_member_login('69999990001@clube.invalid', v_hash);
  perform set_config('test.access_joao_member', v_member::text, true);
  perform set_config('test.access_joao_user', v_user::text, true);
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (current_setting('test.club_a')::uuid, v_member, v_user, '69999990001');

  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_b')::uuid, 'Bruno', 'Melo', true)
  returning id into v_member;
  v_user := create_member_login('69999990007@clube.invalid', v_hash);
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (current_setting('test.club_b')::uuid, v_member, v_user, '69999990007');
end;
$$;

savepoint caso_do_acesso;

-- REQ-001: the member mark leaves with the access, and the other keys of the account stay
-- marca some com o acesso
do $$
declare
  v_user uuid := current_setting('test.access_joao_user')::uuid;
  v_meta jsonb;
begin
  select raw_app_meta_data into v_meta from auth.users where id = v_user;
  if v_meta->>'member' is distinct from 'true' then
    raise exception 'FALHOU: criar o acesso não deu a marca de Associado: %.', v_meta;
  end if;

  delete from member_access where auth_user_id = v_user;

  select raw_app_meta_data into v_meta from auth.users where id = v_user;
  if v_meta ? 'member' then
    raise exception 'FALHOU: a marca ficou na conta sem acesso: %.', v_meta;
  end if;
  if v_meta->>'provider' is distinct from 'email' or not v_meta ? 'providers' then
    raise exception 'FALHOU: apagar o acesso levou outras chaves da conta: %.', v_meta;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

savepoint caso_do_acesso;

-- REQ-001: the member mark follows the account of the access
-- marca acompanha a conta
do $$
declare
  v_old uuid := current_setting('test.access_joao_user')::uuid;
  v_new uuid;
begin
  v_new := create_member_login('69999990008@clube.invalid', extensions.crypt('abcdefgh', extensions.gen_salt('bf')));

  update member_access set auth_user_id = v_new where auth_user_id = v_old;

  if (select raw_app_meta_data ? 'member' from auth.users where id = v_old) then
    raise exception 'FALHOU: a conta antiga continuou com a marca de Associado.';
  end if;
  if (select raw_app_meta_data->>'member' from auth.users where id = v_new) is distinct from 'true' then
    raise exception 'FALHOU: a conta nova não ganhou a marca de Associado.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

savepoint caso_do_acesso;

-- REQ-001: deleting the account removes the access and the mark trigger does not fail
-- apagar a conta não quebra o gatilho
do $$
declare
  v_user uuid := current_setting('test.access_joao_user')::uuid;
begin
  delete from auth.users where id = v_user;

  if exists (select 1 from member_access where auth_user_id = v_user) then
    raise exception 'FALHOU: o acesso sobrou depois de apagar a conta.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

savepoint caso_do_acesso;

-- REQ-001: João reads his own access with member, name, Club, slug and WhatsApp
-- leitura do próprio acesso
do $$
declare
  v_club uuid := current_setting('test.club_a')::uuid;
  v_club_name text;
  v_slug text;
  n int;
  r record;
begin
  select name, slug into v_club_name, v_slug from club where id = v_club;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.access_joao_user'))::text, true);
  set local role authenticated;
  select count(*) into n from my_member_access();
  select * into r from my_member_access();
  reset role;

  if n <> 1 then
    raise exception 'FALHOU: o associado lê % acesso(s) próprios, e não 1.', n;
  end if;
  if r.club_id is distinct from v_club
     or r.club_name is distinct from v_club_name
     or r.club_slug is distinct from v_slug
     or r.member_id is distinct from current_setting('test.access_joao_member')::uuid
     or r.member_name is distinct from 'João Silva'
     or r.whatsapp is distinct from '69999990001'
     or r.id is null
     or r.created_at is null then
    raise exception 'FALHOU: o próprio acesso veio errado: %.', r;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

savepoint caso_do_acesso;

-- REQ-001: the Member of Club A does not read the access of the Member of Club B
-- Associado A não lê o B
do $$
declare
  n int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.access_joao_user'))::text, true);
  set local role authenticated;
  select count(*) into n from my_member_access()
   where club_id = current_setting('test.club_b')::uuid or member_name = 'Bruno Melo';
  if n <> 0 then
    raise exception 'FALHOU: o associado A leu o acesso do associado B pela função.';
  end if;

  select count(*) into n from member_access where auth_user_id <> current_setting('test.access_joao_user')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: o associado A leu % acesso(s) de outros direto na tabela.', n;
  end if;
  select count(*) into n from member_access;
  if n <> 1 then
    raise exception 'FALHOU: o associado A lê % acesso(s) na tabela, e não 1.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

savepoint caso_do_acesso;

-- REQ-001: a board account has no member access: reading it gives 0 rows
-- Diretoria sem acesso de associado
do $$
declare
  n int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select count(*) into n from my_member_access();
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria recebeu % acesso(s) de associado, e não 0.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

savepoint caso_do_acesso;

-- REQ-001: anonymous cannot read a member access, and the app roles cannot run the mark trigger function
-- anônimo não lê
do $$
begin
  if has_function_privilege('anon', 'sync_member_claim()', 'execute')
     or has_function_privilege('authenticated', 'sync_member_claim()', 'execute') then
    raise exception 'FALHOU: a função `sync_member_claim` está aberta.';
  end if;
  if not has_function_privilege('authenticated', 'my_member_access()', 'execute') then
    raise exception 'FALHOU: `my_member_access` está fechada a quem entrou.';
  end if;

  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform count(*) from my_member_access();
    raise exception 'FALHOU: anônimo executou `my_member_access`.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso;

reset role;
rollback to savepoint antes_do_acesso_do_associado;

savepoint antes_do_aviso_de_pedido_aguardando;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the requests below exist inside this group.
delete from membership_request;

insert into membership_request (club_id, full_name, whatsapp, password_hash, status, created_at)
values (current_setting('test.club_a')::uuid, 'João Silva', '69999990001',
        extensions.crypt('abcdefgh', extensions.gen_salt('bf')), 'pending', '2026-12-03 21:00-03');

-- REQ-002: João finished signing up on the night of 12/03 and tries to sign in on 12/04 before the approval: stays
-- on the sign in screen, 0 sign-ins, awaiting approval notice
-- pedido aguardando e senha certa devolvem pending, sem conta criada
do $$
declare
  v_status text;
  n        int;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('(69) 99999-0001', 'abcdefgh');
  reset role;
  if v_status is distinct from 'pending' then
    raise exception 'FALHOU: o pedido aguardando, com a senha certa: devolveu %.', v_status;
  end if;

  select count(*) into n from auth.users where email = '69999990001@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o pedido aguardando tem % conta(s), e não 0.', n;
  end if;
end;
$$;

reset role;

-- REQ-002: wrong password for the request answers nothing
-- senha errada
do $$
declare
  v_status text;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('69999990001', 'abcdefgx');
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: a senha errada: devolveu %.', v_status;
  end if;
end;
$$;

reset role;

-- REQ-002: a number without request answers nothing
-- número sem pedido
do $$
declare
  v_status text;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('69999990009', 'abcdefgh');
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: o número sem pedido: devolveu %.', v_status;
  end if;
end;
$$;

reset role;

-- REQ-002: null arguments answer nothing
-- argumentos nulos
do $$
declare
  v_status text;
begin
  set local role anon;
  v_status := membership_request_sign_in_status(null, 'abcdefgh');
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: o WhatsApp nulo: devolveu %.', v_status;
  end if;
  set local role anon;
  v_status := membership_request_sign_in_status('69999990001', null);
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: a senha nula: devolveu %.', v_status;
  end if;
  set local role anon;
  v_status := membership_request_sign_in_status(null, null);
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: os dois argumentos nulos: devolveu %.', v_status;
  end if;
end;
$$;

reset role;

-- An older rejected request of the same number, plus one with another password.
insert into membership_request (club_id, full_name, whatsapp, password_hash, status, created_at, decided_at)
values
  (current_setting('test.club_a')::uuid, 'João Silva', '69999990001',
   extensions.crypt('abcdefgh', extensions.gen_salt('bf')), 'rejected', '2026-12-01 10:00-03', '2026-12-01 12:00-03'),
  (current_setting('test.club_a')::uuid, 'João Silva', '69999990001',
   extensions.crypt('antiga123', extensions.gen_salt('bf')), 'rejected', '2026-11-30 10:00-03', '2026-11-30 12:00-03');

-- REQ-002: rejected before and a new request awaiting, same number: the latest one counts
-- o pedido mais recente vence
do $$
declare
  v_status text;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('69999990001', 'abcdefgh');
  reset role;
  if v_status is distinct from 'pending' then
    raise exception 'FALHOU: o pedido mais recente: devolveu %.', v_status;
  end if;
  set local role anon;
  v_status := membership_request_sign_in_status('69999990001', 'antiga123');
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: a senha de um pedido antigo: devolveu %.', v_status;
  end if;
end;
$$;

reset role;

-- REQ-002: anonymous still cannot read the membership requests
-- anônimo não lê a tabela
do $$
begin
  begin
    set local role anon;
    perform count(*) from membership_request;
    raise exception 'FALHOU: anônimo leu `membership_request`.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;

-- REQ-002: anonymous and signed in people can run the request status check
-- permissão de execução
do $$
begin
  if not has_function_privilege('anon', 'membership_request_sign_in_status(text, text)', 'execute') then
    raise exception 'FALHOU: `membership_request_sign_in_status` está fechada ao anônimo.';
  end if;
  if not has_function_privilege('authenticated', 'membership_request_sign_in_status(text, text)', 'execute') then
    raise exception 'FALHOU: `membership_request_sign_in_status` está fechada a quem entrou.';
  end if;
end;
$$;

reset role;

rollback to savepoint antes_do_aviso_de_pedido_aguardando;

savepoint antes_do_aviso_de_pedido_recusado;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the requests below exist inside this group.
delete from membership_request;

do $$
declare
  v_id uuid;
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status, created_at)
  values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004',
          extensions.crypt('abcdefgh', extensions.gen_salt('bf')), 'pending', '2026-12-03 10:00-03')
  returning id into v_id;
  perform set_config('test.req_carlos_rejected', v_id::text, true);
end;
$$;

-- REQ-003: Carlos, rejected, signs in with WhatsApp (69) 99999-0004 and the right password: stays on the sign in
-- screen, 0 sign-ins, rejected request notice
-- a Diretoria recusa o pedido
do $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := reject_membership_request(current_setting('test.req_carlos_rejected')::uuid);
  reset role;
  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a recusa do pedido devolveu %.', v_outcome;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- REQ-003: Carlos, rejected, signs in with WhatsApp (69) 99999-0004 and the right password: stays on the sign in
-- screen, 0 sign-ins, rejected request notice
-- pedido recusado e senha certa devolvem rejected, sem conta criada
do $$
declare
  v_status text;
  n        int;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('(69) 99999-0004', 'abcdefgh');
  reset role;
  if v_status is distinct from 'rejected' then
    raise exception 'FALHOU: o pedido recusado, com a senha certa: devolveu %.', v_status;
  end if;

  select count(*) into n from auth.users where email = '69999990004@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o pedido recusado tem % conta(s), e não 0.', n;
  end if;

  select count(*) into n from member_access where whatsapp = '69999990004';
  if n <> 0 then
    raise exception 'FALHOU: o pedido recusado tem % acesso(s), e não 0.', n;
  end if;
end;
$$;

reset role;

-- REQ-003: wrong password for the rejected request answers nothing
-- senha errada
do $$
declare
  v_status text;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('(69) 99999-0004', 'abcdefgx');
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: a senha errada do pedido recusado: devolveu %.', v_status;
  end if;
end;
$$;

reset role;

-- An older rejected request of the same number, with another password.
insert into membership_request (club_id, full_name, whatsapp, password_hash, status, created_at, decided_at)
values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004',
        extensions.crypt('antiga123', extensions.gen_salt('bf')), 'rejected',
        '2026-11-30 10:00-03', '2026-11-30 12:00-03');

-- REQ-003: two rejected requests of the same number: only the latest one counts
-- o pedido mais recente vence
do $$
declare
  v_status text;
begin
  set local role anon;
  v_status := membership_request_sign_in_status('69999990004', 'abcdefgh');
  reset role;
  if v_status is distinct from 'rejected' then
    raise exception 'FALHOU: o pedido recusado mais recente: devolveu %.', v_status;
  end if;
  set local role anon;
  v_status := membership_request_sign_in_status('69999990004', 'antiga123');
  reset role;
  if v_status is not null then
    raise exception 'FALHOU: a senha de um pedido recusado antigo: devolveu %.', v_status;
  end if;
end;
$$;

reset role;
rollback to savepoint antes_do_aviso_de_pedido_recusado;

-- ============================================================================
-- Access link (0028)
-- ============================================================================

savepoint antes_do_link_de_acesso;

reset role;
select set_config('request.jwt.claims', null, true);

-- Group 7 revoked the president of club B for good; this group needs that board back.
insert into club_access (club_id, role, member_id, auth_user_id)
values (
  current_setting('test.club_b')::uuid,
  'president',
  current_setting('test.revoked_member')::uuid,
  current_setting('test.user_b')::uuid
);

-- "João Silva" in Club A and "Bruno Melo" in Club B.
do $$
declare
  v_id uuid;
begin
  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_a')::uuid, 'João', 'Silva', true)
  returning id into v_id;
  perform set_config('test.member_joao', v_id::text, true);

  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_b')::uuid, 'Bruno', 'Melo', true)
  returning id into v_id;
  perform set_config('test.member_bruno', v_id::text, true);
end;
$$;

savepoint caso_do_link;

-- REQ-047: João Silva calls saying his name already exists and the board issues his link: 1 active link of João
-- Diretoria gera o link do João; o banco guarda só o hash do token
do $$
declare
  v_joao  uuid := current_setting('test.member_joao')::uuid;
  v_a     uuid := current_setting('test.club_a')::uuid;
  v_new   record;
  v_saved record;
  n       int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select * into strict v_new from issue_access_link(v_joao);
  reset role;

  if v_new.member_id is distinct from v_joao or v_new.club_id is distinct from v_a or v_new.created_at is null
     or v_new.used_at is not null or v_new.used_whatsapp is not null or v_new.revoked_at is not null then
    raise exception 'FALHOU: o link devolvido não é um link ativo do João no clube A.';
  end if;
  if v_new.token is null or v_new.token !~ '^[0-9a-f]{64}$' then
    raise exception 'FALHOU: o token não tem 64 caracteres hexadecimais.';
  end if;

  select count(*) into n from access_link where member_id = v_joao;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % links.', n;
  end if;

  select * into strict v_saved from access_link where member_id = v_joao;
  if v_saved.id is distinct from v_new.id or v_saved.club_id is distinct from v_a
     or v_saved.created_by is distinct from current_setting('test.user_a')::uuid then
    raise exception 'FALHOU: o link gravado tem id, clube ou autor errado.';
  end if;
  if v_saved.used_at is not null or v_saved.used_whatsapp is not null or v_saved.revoked_at is not null then
    raise exception 'FALHOU: o link novo nasceu usado ou cancelado.';
  end if;
  if v_saved.token_hash is distinct from encode(extensions.digest(v_new.token, 'sha256'), 'hex')
     or v_saved.token_hash = v_new.token then
    raise exception 'FALHOU: o banco não guardou o hash sha256 do token.';
  end if;

  select count(*) into n from access_link l where position(v_new.token in to_jsonb(l)::text) > 0;
  if n <> 0 then
    raise exception 'FALHOU: o token ficou gravado em texto.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: two links issued for João have different tokens and hashes
-- dois links, dois tokens
do $$
declare
  v_joao   uuid := current_setting('test.member_joao')::uuid;
  v_first  text;
  v_second text;
  n        int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_first from issue_access_link(v_joao);
  select token into strict v_second from issue_access_link(v_joao);
  reset role;

  if v_first = v_second then
    raise exception 'FALHOU: dois links saíram com o mesmo token.';
  end if;
  select count(distinct token_hash) into n from access_link where member_id = v_joao;
  if n <> 2 then
    raise exception 'FALHOU: dois links deixaram % hashes diferentes.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: the board of Club A asks for the link of a Member of Club B: refused, 0 links
-- Associado de outro clube
do $$
declare
  n int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  begin
    set local role authenticated;
    perform issue_access_link(current_setting('test.member_bruno')::uuid);
    raise exception 'FALHOU: a Diretoria do clube A gerou link de Associado do clube B.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  select count(*) into n from access_link;
  if n <> 0 then
    raise exception 'FALHOU: a recusa deixou % links gravados.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: the board asks for the link of a Member that does not exist: refused the same way, 0 links
-- Associado inexistente
do $$
declare
  n int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  begin
    set local role authenticated;
    perform issue_access_link(gen_random_uuid());
    raise exception 'FALHOU: a Diretoria gerou link de um Associado que não existe.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  select count(*) into n from access_link;
  if n <> 0 then
    raise exception 'FALHOU: a recusa deixou % links gravados.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: without sign-in nobody issues or reads access links
-- anônimo não gera nem lê
do $$
begin
  if has_function_privilege('anon', 'issue_access_link(uuid)', 'execute') then
    raise exception 'FALHOU: `issue_access_link` está aberta a anônimo.';
  end if;

  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform issue_access_link(current_setting('test.member_joao')::uuid);
    raise exception 'FALHOU: anônimo gerou um link de acesso.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  begin
    set local role anon;
    perform id from access_link;
    raise exception 'FALHOU: anônimo leu `access_link`.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: a signed-in account outside the board (no club, admin or Member) issues 0 links and reads 0 links
-- logado sem Diretoria
do $$
declare
  v_joao   uuid := current_setting('test.member_joao')::uuid;
  v_member uuid;
  v_user   text;
  n        int;
begin
  v_member := create_member_login('69999990001@clube.invalid',
                                  extensions.crypt('abcdefgh', extensions.gen_salt('bf')));
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (current_setting('test.club_a')::uuid, v_joao, v_member, '69999990001');

  foreach v_user in array array[gen_random_uuid()::text, current_setting('test.admin'), v_member::text] loop
    perform set_config('request.jwt.claims', json_build_object('sub', v_user)::text, true);
    begin
      set local role authenticated;
      perform issue_access_link(v_joao);
      raise exception 'FALHOU: uma conta sem Diretoria gerou um link de acesso.';
    exception
      when insufficient_privilege then null;
    end;
    reset role;
  end loop;

  select count(*) into n from access_link;
  if n <> 0 then
    raise exception 'FALHOU: contas sem Diretoria deixaram % links gravados.', n;
  end if;

  insert into access_link (club_id, member_id, token_hash)
  values (current_setting('test.club_a')::uuid, v_joao, 'hash-do-joao');

  foreach v_user in array array[gen_random_uuid()::text, v_member::text] loop
    perform set_config('request.jwt.claims', json_build_object('sub', v_user)::text, true);
    set local role authenticated;
    select count(id) into n from access_link;
    reset role;
    if n <> 0 then
      raise exception 'FALHOU: uma conta sem Diretoria leu % links.', n;
    end if;
  end loop;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: each board reads only the access links of its own Club
-- leitura A × B
do $$
declare
  v_link_a uuid;
  v_link_b uuid;
  v_seen   uuid[];
begin
  insert into access_link (club_id, member_id, token_hash)
  values (current_setting('test.club_a')::uuid, current_setting('test.member_joao')::uuid, 'hash-do-joao')
  returning id into v_link_a;
  insert into access_link (club_id, member_id, token_hash)
  values (current_setting('test.club_b')::uuid, current_setting('test.member_bruno')::uuid, 'hash-do-bruno')
  returning id into v_link_b;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select array_agg(id) into v_seen from access_link;
  reset role;
  if v_seen is distinct from array[v_link_a] then
    raise exception 'FALHOU: a Diretoria do clube A lê os links %.', v_seen;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_b'))::text, true);
  set local role authenticated;
  select array_agg(id) into v_seen from access_link;
  reset role;
  if v_seen is distinct from array[v_link_b] then
    raise exception 'FALHOU: a Diretoria do clube B lê os links %.', v_seen;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: the board cannot create, change or delete access links directly; only the function writes
-- escrita direta recusada
do $$
declare
  v_a      uuid := current_setting('test.club_a')::uuid;
  v_joao   uuid := current_setting('test.member_joao')::uuid;
  v_link   uuid;
  v_before text;
  v_after  text;
  v_sql    text;
  n        int;
begin
  insert into access_link (club_id, member_id, token_hash)
  values (v_a, v_joao, 'hash-do-joao')
  returning id into v_link;
  select to_jsonb(l)::text into v_before from access_link l where id = v_link;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);

  foreach v_sql in array array[
    format('insert into access_link (club_id, member_id, token_hash) values (%L, %L, %L)', v_a, v_joao, 'outro-hash'),
    format('update access_link set revoked_at = now() where id = %L', v_link),
    format('update access_link set used_at = now(), used_whatsapp = %L where id = %L', '69999990001', v_link),
    format('update access_link set club_id = %L where id = %L', current_setting('test.club_b'), v_link),
    format('delete from access_link where id = %L', v_link)
  ] loop
    begin
      set local role authenticated;
      execute v_sql;
      raise exception 'FALHOU: a Diretoria escreveu direto na tabela: %.', v_sql;
    exception
      when insufficient_privilege then null;
    end;
    reset role;
  end loop;

  select count(*) into n from access_link;
  select to_jsonb(l)::text into v_after from access_link l where id = v_link;
  if n <> 1 or v_after is distinct from v_before then
    raise exception 'FALHOU: a escrita direta mudou a tabela.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: not even the board of the Club reads the token hash
-- hash do token sem permissão de leitura
do $$
declare
  n int;
begin
  insert into access_link (club_id, member_id, token_hash)
  values (current_setting('test.club_a')::uuid, current_setting('test.member_joao')::uuid, 'hash-do-joao');

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select count(id) into n from access_link;
  reset role;
  if n <> 1 then
    raise exception 'FALHOU: a Diretoria vê % links do próprio clube.', n;
  end if;

  begin
    set local role authenticated;
    perform token_hash from access_link;
    raise exception 'FALHOU: a Diretoria leu o hash do token.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

savepoint caso_do_link;

-- REQ-047: an access link of Club A cannot point to a Member of Club B
-- chave composta entre Associado e clube
do $$
begin
  begin
    insert into access_link (club_id, member_id, token_hash)
    values (current_setting('test.club_a')::uuid, current_setting('test.member_bruno')::uuid, 'hash-cruzado');
    raise exception 'FALHOU: gravou link do clube A para Associado do clube B.';
  exception
    when foreign_key_violation or restrict_violation then null;
  end;
end;
$$;

reset role;
rollback to savepoint caso_do_link;

rollback to savepoint antes_do_link_de_acesso;

-- ============================================================================
-- Access link redemption (0029)
-- ============================================================================

savepoint antes_do_resgate_do_link;

reset role;
select set_config('request.jwt.claims', null, true);

-- Group 7 revoked the president of club B for good, and the group above rolled its
-- fix back: only the board of club A is needed here.
delete from membership_request;

-- "João Silva" in Club A with 120 points, and the access link the board issued for him.
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid;
  v_type     uuid;
  v_activity uuid;
  v_token    text;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'João', 'Silva', true)
  returning id into v_joao;

  select id into strict v_type from activity_type where club_id = v_a and archived_at is null limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, 'Campanha do João', current_date, 120)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id)
  values (v_a, v_activity, v_joao);

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  perform set_config('test.redeem_joao', v_joao::text, true);
  perform set_config('test.redeem_token', v_token, true);
end;
$$;

-- Everything a redemption may write, to compare before and after.
create function test_redeem_snapshot() returns text
language sql
as $$
  select jsonb_build_object(
    'users',    (select jsonb_agg(to_jsonb(u) order by u.id) from auth.users u),
    'accesses', (select jsonb_agg(to_jsonb(a) order by a.id) from member_access a),
    'links',    (select jsonb_agg(to_jsonb(l) order by l.id) from access_link l),
    'members',  (select count(*) from member),
    'requests', (select count(*) from membership_request)
  )::text;
$$;

-- Redeems as `anon` and checks the answer. A refusal writes nothing.
create function test_redeem(p_case text, p_token text, p_whatsapp text, p_password text, p_outcome text)
returns void
language plpgsql
as $$
declare
  v_before  text := test_redeem_snapshot();
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(p_token, p_whatsapp, p_password);
  reset role;

  if v_outcome is distinct from p_outcome then
    raise exception 'FALHOU: % devolveu %, e não %.', p_case, v_outcome, p_outcome;
  end if;
  if p_outcome <> 'redeemed' and test_redeem_snapshot() is distinct from v_before then
    raise exception 'FALHOU: % recusou, mas gravou alguma coisa.', p_case;
  end if;
end;
$$;

-- Redeems as `anon` with data the database refuses with 23514: nothing is written.
create function test_redeem_invalid(p_case text, p_token text, p_whatsapp text, p_password text)
returns void
language plpgsql
as $$
declare
  v_before text := test_redeem_snapshot();
begin
  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform redeem_access_link(p_token, p_whatsapp, p_password);
    raise exception 'FALHOU: % foi aceito.', p_case;
  exception
    when check_violation then null;
  end;
  reset role;

  if test_redeem_snapshot() is distinct from v_before then
    raise exception 'FALHOU: % recusou, mas gravou alguma coisa.', p_case;
  end if;
end;
$$;

savepoint caso_do_resgate;

-- REQ-015: link of João Silva, with 120 points, saved with (69) 99999-0001 and a password of 8 characters: João gets in and sees 120 points
-- João entra com os pontos dele, sem associado novo
do $$
declare
  v_a       uuid := current_setting('test.club_a')::uuid;
  v_joao    uuid := current_setting('test.redeem_joao')::uuid;
  v_members int;
  v_access  record;
  v_account record;
  v_link    record;
  n         int;
begin
  select count(*) into v_members from member;

  perform test_redeem('link do João', current_setting('test.redeem_token'), '69999990001', 'abcdefgh', 'redeemed');

  select count(*) into n from member_access where member_id = v_joao;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
  select * into strict v_access from member_access where member_id = v_joao;
  if v_access.club_id is distinct from v_a or v_access.whatsapp is distinct from '69999990001' then
    raise exception 'FALHOU: o acesso do João tem clube ou WhatsApp errado.';
  end if;

  select * into strict v_account from auth.users where id = v_access.auth_user_id;
  if v_account.email is distinct from '69999990001@clube.invalid' then
    raise exception 'FALHOU: a conta do João nasceu como %.', v_account.email;
  end if;
  if v_account.encrypted_password is distinct from extensions.crypt('abcdefgh', v_account.encrypted_password) then
    raise exception 'FALHOU: a senha gravada não é a que o João informou.';
  end if;
  if v_account.raw_app_meta_data -> 'member' is distinct from 'true'::jsonb then
    raise exception 'FALHOU: a conta do João não tem a marca de associado.';
  end if;
  if coalesce(v_account.raw_user_meta_data, '{}'::jsonb) ? 'senha_inicial' then
    raise exception 'FALHOU: a conta do João nasceu com senha inicial.';
  end if;

  select count(*) into n from member;
  if n <> v_members then
    raise exception 'FALHOU: o resgate criou % associados.', n - v_members;
  end if;

  select coalesce(sum(a.points), 0) into n
    from member_access m
    join attendance t on t.member_id = m.member_id
    join activity a on a.id = t.activity_id
   where m.auth_user_id = v_account.id;
  if n <> 120 then
    raise exception 'FALHOU: o João vê % pontos, e não 120.', n;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', v_account.id)::text, true);
  set local role authenticated;
  select count(*) into n from my_member_access() where member_id = v_joao and club_id = v_a;
  reset role;
  perform set_config('request.jwt.claims', null, true);
  if n <> 1 then
    raise exception 'FALHOU: o João não lê o próprio acesso.';
  end if;

  select * into strict v_link from access_link where member_id = v_joao;
  if v_link.used_at is null or v_link.used_whatsapp is distinct from '69999990001' or v_link.revoked_at is not null then
    raise exception 'FALHOU: o link não ficou marcado como usado pelo número do João.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: link of João Silva saved: 0 membership requests to approve
-- nenhum pedido de cadastro
do $$
declare
  v_before int;
  n        int;
begin
  select count(*) into v_before from membership_request;

  perform test_redeem('sem pedido', current_setting('test.redeem_token'), '69999990001', 'abcdefgh', 'redeemed');

  select count(*) into n from membership_request;
  if v_before <> 0 or n <> 0 then
    raise exception 'FALHOU: o resgate deixou % pedidos de cadastro.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: the WhatsApp typed as "(69) 99999-0001" is saved with digits only
-- WhatsApp com máscara
do $$
declare
  v_joao uuid := current_setting('test.redeem_joao')::uuid;
  n      int;
begin
  perform test_redeem('máscara', current_setting('test.redeem_token'), '(69) 99999-0001', 'abcdefgh', 'redeemed');

  select count(*) into n
    from member_access a
    join auth.users u on u.id = a.auth_user_id
    join access_link l on l.member_id = a.member_id
   where a.member_id = v_joao
     and a.whatsapp = '69999990001'
     and u.email = '69999990001@clube.invalid'
     and l.used_whatsapp = '69999990001';
  if n <> 1 then
    raise exception 'FALHOU: o número com máscara não foi gravado só com dígitos.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: with the rules of REQ-010, a password of 7 characters "abcdefg" is not saved and the link stays active
-- senha curta e parâmetros nulos
do $$
declare
  v_token text := current_setting('test.redeem_token');
  n       int;
begin
  perform test_redeem_invalid('senha de 7 caracteres', v_token, '69999990001', 'abcdefg');
  perform test_redeem_invalid('token nulo', null, '69999990001', 'abcdefgh');
  perform test_redeem_invalid('WhatsApp nulo', v_token, null, 'abcdefgh');
  perform test_redeem_invalid('senha nula', v_token, '69999990001', null);

  select count(*) into n from access_link
   where member_id = current_setting('test.redeem_joao')::uuid and used_at is null and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: a recusa desativou o link.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: with the rules of REQ-010, a WhatsApp with 9 digits is not saved
-- WhatsApp fora do formato
do $$
declare
  v_token text := current_setting('test.redeem_token');
begin
  perform test_redeem_invalid('WhatsApp de 9 dígitos', v_token, '699999900', 'abcdefgh');
  perform test_redeem_invalid('WhatsApp de 12 dígitos', v_token, '699999900011', 'abcdefgh');
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: with the rules of REQ-012, the number of another access is not saved
-- número de outro acesso
do $$
declare
  v_a     uuid := current_setting('test.club_a')::uuid;
  v_other uuid;
  v_user  uuid;
  n       int;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'Outro', 'Associado', true)
  returning id into v_other;
  v_user := create_member_login('69988880002@clube.invalid',
                                extensions.crypt('abcdefgh', extensions.gen_salt('bf')));
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_a, v_other, v_user, '69988880002');

  perform test_redeem('número de outro acesso', current_setting('test.redeem_token'), '69988880002', 'abcdefgh',
                      'whatsapp_in_use');

  select count(*) into n from member_access where member_id = current_setting('test.redeem_joao')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: with the rules of REQ-012, the number of a request waiting for approval is not saved
-- número de pedido aguardando
do $$
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status)
  values (current_setting('test.club_b')::uuid, 'Carlos Pereira', '69999990004', 'x', 'pending');

  perform test_redeem('número de pedido aguardando', current_setting('test.redeem_token'), '69999990004', 'abcdefgh',
                      'whatsapp_in_use');
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: with the rules of REQ-012, the number of a rejected request is free: 1 access saved
-- número de pedido recusado
do $$
declare
  n int;
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status, decided_at)
  values (current_setting('test.club_a')::uuid, 'Carlos Pereira', '69999990004', 'x', 'rejected', now());

  perform test_redeem('número de pedido recusado', current_setting('test.redeem_token'), '69999990004', 'abcdefgh',
                      'redeemed');

  select count(*) into n from member_access
   where member_id = current_setting('test.redeem_joao')::uuid and whatsapp = '69999990004';
  if n <> 1 then
    raise exception 'FALHOU: o número do pedido recusado deixou % acessos.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: a link already used and opened again with another number saves nothing
-- link já usado
do $$
declare
  v_token text := current_setting('test.redeem_token');
  n       int;
begin
  perform test_redeem('primeiro uso', v_token, '69999990001', 'abcdefgh', 'redeemed');
  perform test_redeem('link já usado', v_token, '69999990005', 'abcdefgh', 'link_not_valid');

  select count(*) into n from member_access where member_id = current_setting('test.redeem_joao')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69999990005@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link usado criou uma conta com o outro número.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: a canceled link saves nothing: 0 accesses, 0 accounts
-- link cancelado
do $$
declare
  n int;
begin
  update access_link set revoked_at = now() where member_id = current_setting('test.redeem_joao')::uuid;

  perform test_redeem('link cancelado', current_setting('test.redeem_token'), '69999990001', 'abcdefgh',
                      'link_not_valid');

  select count(*) into n from member_access where member_id = current_setting('test.redeem_joao')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: o link cancelado criou % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69999990001@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link cancelado criou % contas.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: without sign-in and with a wrong token nothing is saved
-- anônimo sem a chave
do $$
declare
  v_hash text;
begin
  select token_hash into strict v_hash from access_link
   where member_id = current_setting('test.redeem_joao')::uuid;

  perform test_redeem('token errado', repeat('0', 64), '69999990001', 'abcdefgh', 'link_not_valid');
  perform test_redeem('token vazio', '', '69999990001', 'abcdefgh', 'link_not_valid');
  perform test_redeem('hash no lugar do token', v_hash, '69999990001', 'abcdefgh', 'link_not_valid');
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

savepoint caso_do_resgate;

-- REQ-015: after the redemption, without sign-in nobody reads access links or member accesses
-- anônimo continua sem ler
do $$
declare
  v_table text;
  n       int;
begin
  perform test_redeem('antes da leitura', current_setting('test.redeem_token'), '69999990001', 'abcdefgh', 'redeemed');

  foreach v_table in array array['access_link', 'member_access'] loop
    begin
      set local role anon;
      execute format('select count(*) from %I', v_table) into n;
      reset role;
      if n <> 0 then
        raise exception 'FALHOU: anônimo leu % linhas de %.', n, v_table;
      end if;
    exception
      when insufficient_privilege then null;
    end;
    reset role;
  end loop;
end;
$$;

reset role;
rollback to savepoint caso_do_resgate;

rollback to savepoint antes_do_resgate_do_link;

-- ============================================================================
-- Access link expiry (0030)
-- ============================================================================

savepoint antes_da_validade_do_link;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- A new "João Silva" in Club A and the access link the board issued for him.
do $$
declare
  v_joao  uuid;
  v_token text;
begin
  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_a')::uuid, 'João', 'Silva', true)
  returning id into v_joao;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  perform set_config('test.expiry_joao', v_joao::text, true);
  perform set_config('test.expiry_token', v_token, true);
end;
$$;

-- `now()` is fixed inside the transaction, so moving `created_at` back sets the
-- exact age of the link. Redeems as `anon` and returns the answer.
create function test_expiry_redeem(p_age interval, p_whatsapp text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  update access_link set created_at = now() - p_age
   where member_id = current_setting('test.expiry_joao')::uuid;

  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(current_setting('test.expiry_token'), p_whatsapp, 'abcdefgh');
  reset role;
  return v_outcome;
end;
$$;

create function test_expiry_accepted(p_case text, p_age interval) returns void
language plpgsql
as $$
declare
  v_outcome text := test_expiry_redeem(p_age, '69966660481');
  n         int;
begin
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: % devolveu %, e não redeemed.', p_case, v_outcome;
  end if;
  select count(*) into n from member_access where member_id = current_setting('test.expiry_joao')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: % deixou o João com % acessos.', p_case, n;
  end if;
end;
$$;

create function test_expiry_refused(p_case text, p_age interval) returns void
language plpgsql
as $$
declare
  v_joao    uuid := current_setting('test.expiry_joao')::uuid;
  v_outcome text := test_expiry_redeem(p_age, '69966660481');
  n         int;
begin
  if v_outcome is distinct from 'link_not_valid' then
    raise exception 'FALHOU: % devolveu %, e não link_not_valid.', p_case, v_outcome;
  end if;
  select count(*) into n from member_access where member_id = v_joao;
  if n <> 0 then
    raise exception 'FALHOU: % deixou o João com % acessos.', p_case, n;
  end if;
  select count(*) into n from auth.users where email = '69966660481@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: % criou % contas.', p_case, n;
  end if;
  select count(*) into n from access_link where member_id = v_joao and used_at is null;
  if n <> 1 then
    raise exception 'FALHOU: % marcou o link como usado.', p_case;
  end if;
end;
$$;

savepoint caso_da_validade;

-- REQ-048: issued at 10:00 of 03/12 and opened at 9:58 of 04/12: 1 access saved
-- aberto 23h58 depois
do $$
begin
  perform test_expiry_accepted('link com 23h58', interval '23 hours 58 minutes');
end;
$$;

reset role;
rollback to savepoint caso_da_validade;

savepoint caso_da_validade;

-- REQ-048: issued at 10:00 of 03/12 and opened at 9:59 of 04/12: 1 access saved
-- aberto 23h59 depois
do $$
begin
  perform test_expiry_accepted('link com 23h59', interval '23 hours 59 minutes');
end;
$$;

reset role;
rollback to savepoint caso_da_validade;

savepoint caso_da_validade;

-- REQ-048: opened one second before 24 hours: 1 access saved
-- um segundo antes de vencer
do $$
begin
  perform test_expiry_accepted('link com 23h59min59s', interval '23 hours 59 minutes 59 seconds');
end;
$$;

reset role;
rollback to savepoint caso_da_validade;

savepoint caso_da_validade;

-- REQ-048: issued at 10:00 of 03/12 and opened at 10:00 of 04/12: 0 accesses saved, link expired
-- vencido em exatas 24 horas
do $$
begin
  perform test_expiry_refused('link com 24h00', interval '24 hours');
end;
$$;

reset role;
rollback to savepoint caso_da_validade;

savepoint caso_da_validade;

-- REQ-048: issued at 10:00 of 03/12 and opened at 10:01 of 04/12: 0 accesses saved, link expired
-- vencido há um minuto
do $$
begin
  perform test_expiry_refused('link com 24h01', interval '24 hours 1 minute');
end;
$$;

reset role;
rollback to savepoint caso_da_validade;

savepoint caso_da_validade;

-- REQ-048: used at 15:00 of 03/12 and opened again at 15:10 of 03/12: 0 accesses saved, link used
-- link usado e aberto de novo
do $$
declare
  v_outcome text;
  n         int;
begin
  v_outcome := test_expiry_redeem(interval '5 hours 10 minutes', '69966660481');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o primeiro uso devolveu %, e não redeemed.', v_outcome;
  end if;

  v_outcome := test_expiry_redeem(interval '5 hours 10 minutes', '69966660482');
  if v_outcome is distinct from 'link_not_valid' then
    raise exception 'FALHOU: o link usado devolveu %, e não link_not_valid.', v_outcome;
  end if;

  select count(*) into n from member_access where member_id = current_setting('test.expiry_joao')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69966660482@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link usado criou uma conta com o outro número.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_validade;

rollback to savepoint antes_da_validade_do_link;

-- ============================================================================
-- Access link revocation (0031)
-- ============================================================================

savepoint antes_do_cancelamento_do_link;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- A new "João Silva" in Club A and the access link the board issued for him.
do $$
declare
  v_joao  uuid;
  v_id    uuid;
  v_token text;
begin
  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_a')::uuid, 'João', 'Silva', true)
  returning id into v_joao;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select id, token into strict v_id, v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  perform set_config('test.revoke_joao', v_joao::text, true);
  perform set_config('test.revoke_link', v_id::text, true);
  perform set_config('test.revoke_token', v_token, true);
end;
$$;

-- Cancels as the signed-in `p_user` and returns the answer.
create function test_revoke_as(p_user text, p_link uuid) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true);
  set local role authenticated;
  v_outcome := revoke_access_link(p_link);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  return v_outcome;
end;
$$;

-- Redeems as `anon` and returns the answer.
create function test_revoke_redeem(p_token text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(p_token, '69966660491', 'abcdefgh');
  reset role;
  return v_outcome;
end;
$$;

create function test_revoke_by_board(p_case text, p_expected text) returns void
language plpgsql
as $$
declare
  v_outcome text := test_revoke_as(current_setting('test.user_a'), current_setting('test.revoke_link')::uuid);
begin
  if v_outcome is distinct from p_expected then
    raise exception 'FALHOU: % devolveu %, e não %.', p_case, v_outcome, p_expected;
  end if;
end;
$$;

savepoint caso_do_cancelamento;

-- REQ-049: João's link sent to the group by mistake, active, and the board cancels it: link canceled
-- REQ-049: link do João enviado por engano no grupo, ativo, e a Diretoria cancela
-- cancelamento pela Diretoria
do $$
declare
  n int;
begin
  perform test_revoke_by_board('o cancelamento', 'revoked');

  select count(*) into n from access_link
   where id = current_setting('test.revoke_link')::uuid and revoked_at is not null and used_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o link cancelado ficou sem `revoked_at`.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

savepoint caso_do_cancelamento;

-- REQ-049: link canceled, 0 accesses possible through it
-- REQ-049: link cancelado, 0 Acessos possíveis por ele
-- resgate do link cancelado
do $$
declare
  v_outcome text;
  n         int;
begin
  perform test_revoke_by_board('o cancelamento', 'revoked');

  v_outcome := test_revoke_redeem(current_setting('test.revoke_token'));
  if v_outcome is distinct from 'link_not_valid' then
    raise exception 'FALHOU: o link cancelado devolveu %, e não link_not_valid.', v_outcome;
  end if;
  select count(*) into n from member_access where member_id = current_setting('test.revoke_joao')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: o link cancelado criou % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69966660491@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link cancelado criou % contas.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

savepoint caso_do_cancelamento;

-- REQ-049: the board generates another link only for João after canceling: 1 active link of João
-- REQ-049: Diretoria gera outro link só para o João depois de cancelar: 1 link ativo
-- link novo depois de cancelar
do $$
declare
  v_joao    uuid := current_setting('test.revoke_joao')::uuid;
  v_token   text;
  v_outcome text;
  n         int;
begin
  perform test_revoke_by_board('o cancelamento', 'revoked');

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  select count(*) into n from access_link where member_id = v_joao;
  if n <> 2 then
    raise exception 'FALHOU: o João ficou com % links.', n;
  end if;
  select count(*) into n from access_link where member_id = v_joao and used_at is null and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % links ativos.', n;
  end if;

  v_outcome := test_revoke_redeem(v_token);
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o link novo devolveu %, e não redeemed.', v_outcome;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

savepoint caso_do_cancelamento;

-- REQ-049: João's link already used: it is not canceled
-- REQ-049: link do João já usado: não cancela
-- link já usado
do $$
declare
  v_outcome text;
  n         int;
begin
  v_outcome := test_revoke_redeem(current_setting('test.revoke_token'));
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o uso do link devolveu %, e não redeemed.', v_outcome;
  end if;

  perform test_revoke_by_board('o cancelamento do link usado', 'not_active');

  select count(*) into n from access_link
   where id = current_setting('test.revoke_link')::uuid and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o link usado ganhou `revoked_at`.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

savepoint caso_do_cancelamento;

-- REQ-049: a canceled or expired link is not canceled again, nothing is written
-- REQ-049: link cancelado ou vencido não cancela de novo
-- link cancelado ou vencido
do $$
declare
  v_link uuid := current_setting('test.revoke_link')::uuid;
  n      int;
begin
  perform test_revoke_by_board('o primeiro cancelamento', 'revoked');
  -- `now()` is fixed inside the transaction: an older date shows any rewrite.
  update access_link set revoked_at = now() - interval '1 hour' where id = v_link;

  perform test_revoke_by_board('o segundo cancelamento', 'not_active');

  select count(*) into n from access_link where id = v_link and revoked_at = now() - interval '1 hour';
  if n <> 1 then
    raise exception 'FALHOU: cancelar de novo mudou o `revoked_at`.';
  end if;

  update access_link set revoked_at = null, created_at = now() - interval '24 hours' where id = v_link;

  perform test_revoke_by_board('o cancelamento do link vencido', 'not_active');

  select count(*) into n from access_link where id = v_link and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o link vencido ganhou `revoked_at`.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

savepoint caso_do_cancelamento;

-- REQ-049: only the board of the club of the link cancels it
-- Clube B não cancela link do Clube A
-- outra Diretoria, conta sem Diretoria e link inexistente
do $$
declare
  v_link uuid := current_setting('test.revoke_link')::uuid;
  n      int;
begin
  begin
    perform test_revoke_as(current_setting('test.user_b'), v_link);
    raise exception 'FALHOU: a Diretoria do clube B cancelou um link do clube A.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  begin
    perform test_revoke_as(current_setting('test.user_b'), gen_random_uuid());
    raise exception 'FALHOU: cancelar um link que não existe não foi recusado.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  begin
    perform test_revoke_as(gen_random_uuid()::text, v_link);
    raise exception 'FALHOU: uma conta sem Diretoria cancelou um link.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  select count(*) into n from access_link where id = v_link and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: a recusa gravou `revoked_at` no link do clube A.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

savepoint caso_do_cancelamento;

-- REQ-049: without sign-in nobody cancels a link
-- anônimo não cancela link
-- anônimo
do $$
declare
  v_link uuid := current_setting('test.revoke_link')::uuid;
  n      int;
begin
  if has_function_privilege('anon', 'revoke_access_link(uuid)', 'execute') then
    raise exception 'FALHOU: `revoke_access_link` está aberta a anônimo.';
  end if;

  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform revoke_access_link(v_link);
    raise exception 'FALHOU: anônimo cancelou um link de acesso.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  select count(*) into n from access_link where id = v_link and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: a recusa ao anônimo gravou `revoked_at`.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_cancelamento;

rollback to savepoint antes_do_cancelamento_do_link;

savepoint antes_da_previa_do_link;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- A new "João Silva" in Club A and the access link the board issued for him.
do $$
declare
  v_joao  uuid;
  v_id    uuid;
  v_token text;
begin
  insert into member (club_id, first_name, last_name, active)
  values (current_setting('test.club_a')::uuid, 'João', 'Silva', true)
  returning id into v_joao;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select id, token into strict v_id, v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  perform set_config('test.preview_joao', v_joao::text, true);
  perform set_config('test.preview_link', v_id::text, true);
  perform set_config('test.preview_token', v_token, true);
end;
$$;

-- Asks for the status as `anon`.
create function test_preview_as_anon(p_token text) returns text
language plpgsql
as $$
declare
  v_status text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_status := access_link_preview(p_token);
  reset role;
  return v_status;
end;
$$;

-- Redeems the link of the group as `anon` and returns the answer.
create function test_preview_redeem(p_whatsapp text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(current_setting('test.preview_token'), p_whatsapp, 'abcdefgh');
  reset role;
  return v_outcome;
end;
$$;

savepoint caso_da_previa;

-- REQ-017: an active link asks for the data
-- REQ-017: link ativo pede os dados
do $$
declare
  v_status text;
begin
  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'active' then
    raise exception 'FALHOU: o link recém-gerado devolveu %, e não active.', v_status;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: link generated at 10:00 on 03/12, used at 15:00 and opened again at 16:00: 0 accesses saved
-- REQ-017: link usado às 15h00 e aberto de novo às 16h00: 0 Acessos salvos
do $$
declare
  v_status  text;
  v_outcome text;
  n         int;
begin
  v_outcome := test_preview_redeem('69966660501');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o uso do link devolveu %, e não redeemed.', v_outcome;
  end if;
  -- `now()` stands for 16:00: generated six hours and used one hour before.
  update access_link set created_at = now() - interval '6 hours', used_at = now() - interval '1 hour'
   where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'used' then
    raise exception 'FALHOU: o link usado devolveu %, e não used.', v_status;
  end if;

  v_outcome := test_preview_redeem('69966660502');
  if v_outcome is distinct from 'link_not_valid' then
    raise exception 'FALHOU: o resgate do link usado devolveu %, e não link_not_valid.', v_outcome;
  end if;

  -- Only the access of the first use exists.
  select count(*) into n from member_access where member_id = current_setting('test.preview_joao')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: o link usado aberto de novo deixou o João com % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69966660502@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link usado aberto de novo criou % contas.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: link generated at 10:00 on 03/12 and opened at 11:00 on 04/12: 0 accesses saved
-- REQ-017: link vencido aberto às 11h00 de 04/12: 0 Acessos salvos
do $$
declare
  v_status  text;
  v_outcome text;
  n         int;
begin
  update access_link set created_at = now() - interval '25 hours' where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'expired' then
    raise exception 'FALHOU: o link vencido devolveu %, e não expired.', v_status;
  end if;

  v_outcome := test_preview_redeem('69966660502');
  if v_outcome is distinct from 'link_not_valid' then
    raise exception 'FALHOU: o resgate do link vencido devolveu %, e não link_not_valid.', v_outcome;
  end if;

  select count(*) into n from member_access where member_id = current_setting('test.preview_joao')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: o link vencido deixou o João com % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69966660502@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link vencido criou % contas.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-048: at the minute it completes 24 hours the link is already expired
-- REQ-048: no minuto em que completa 24 horas já venceu
do $$
declare
  v_status text;
begin
  update access_link set created_at = now() - interval '24 hours' where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'expired' then
    raise exception 'FALHOU: o link com 24 horas devolveu %, e não expired.', v_status;
  end if;

  update access_link set created_at = now() - interval '23 hours 59 minutes' where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'active' then
    raise exception 'FALHOU: o link com 23h59 devolveu %, e não active.', v_status;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: link canceled by the board and opened 5 minutes later: 0 accesses saved
-- REQ-017: link cancelado e aberto 5 minutos depois: 0 Acessos salvos
do $$
declare
  v_status  text;
  v_outcome text;
  n         int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := revoke_access_link(current_setting('test.preview_link')::uuid);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  if v_outcome is distinct from 'revoked' then
    raise exception 'FALHOU: o cancelamento devolveu %, e não revoked.', v_outcome;
  end if;
  update access_link set revoked_at = now() - interval '5 minutes' where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'revoked' then
    raise exception 'FALHOU: o link cancelado devolveu %, e não revoked.', v_status;
  end if;

  v_outcome := test_preview_redeem('69966660502');
  if v_outcome is distinct from 'link_not_valid' then
    raise exception 'FALHOU: o resgate do link cancelado devolveu %, e não link_not_valid.', v_outcome;
  end if;

  select count(*) into n from member_access where member_id = current_setting('test.preview_joao')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: o link cancelado deixou o João com % acessos.', n;
  end if;
  select count(*) into n from auth.users where email = '69966660502@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o link cancelado criou % contas.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: a link both used and expired is reported as used; canceled wins over expired
-- usado vence as outras situações
do $$
declare
  v_status text;
begin
  update access_link set created_at = now() - interval '25 hours', revoked_at = now() - interval '2 hours'
   where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'revoked' then
    raise exception 'FALHOU: o link cancelado e vencido devolveu %, e não revoked.', v_status;
  end if;

  update access_link set used_at = now() - interval '1 hour', used_whatsapp = '69966660501' where id = current_setting('test.preview_link')::uuid;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'used' then
    raise exception 'FALHOU: o link usado, cancelado e vencido devolveu %, e não used.', v_status;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: without the token an anonymous visitor finds out nothing
-- anônimo sem o token não descobre nada
do $$
declare
  v_token  text;
  v_status text;
begin
  foreach v_token in array array['token-que-nao-existe', '', null]::text[] loop
    v_status := test_preview_as_anon(v_token);
    if v_status is not null then
      raise exception 'FALHOU: o token "%" devolveu %, e não null.', v_token, v_status;
    end if;
  end loop;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: checking a link saves nothing
-- a prévia só lê
do $$
declare
  v_status   text;
  v_before   jsonb;
  v_after    jsonb;
  n_accesses int;
  n_users    int;
  n          int;
begin
  select to_jsonb(l) into strict v_before from access_link l where l.id = current_setting('test.preview_link')::uuid;
  select count(*) into n_accesses from member_access;
  select count(*) into n_users from auth.users;

  v_status := test_preview_as_anon(current_setting('test.preview_token'));
  if v_status is distinct from 'active' then
    raise exception 'FALHOU: a prévia devolveu %, e não active.', v_status;
  end if;

  select to_jsonb(l) into strict v_after from access_link l where l.id = current_setting('test.preview_link')::uuid;
  if v_after is distinct from v_before then
    raise exception 'FALHOU: a prévia mudou o link.';
  end if;
  select count(*) into n from member_access;
  if n <> n_accesses then
    raise exception 'FALHOU: a prévia mudou a quantidade de acessos de % para %.', n_accesses, n;
  end if;
  select count(*) into n from auth.users;
  if n <> n_users then
    raise exception 'FALHOU: a prévia mudou a quantidade de contas de % para %.', n_users, n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

savepoint caso_da_previa;

-- REQ-017: the preview is open to `anon` only through the registered exception
-- access_link_preview aberta a anon só pela exceção registrada
do $$
begin
  if not has_function_privilege('anon', 'access_link_preview(text)', 'execute') then
    raise exception 'FALHOU: `access_link_preview` está fechada a anônimo.';
  end if;
  if not has_function_privilege('authenticated', 'access_link_preview(text)', 'execute') then
    raise exception 'FALHOU: `access_link_preview` está fechada a quem entrou.';
  end if;
  -- Grantee 0 is `PUBLIC`.
  if exists (
    select 1
      from pg_proc p, aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
     where p.oid = 'access_link_preview(text)'::regprocedure
       and a.grantee = 0
       and a.privilege_type = 'EXECUTE'
  ) then
    raise exception 'FALHOU: `access_link_preview` ficou com `execute` para `public`.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_previa;

rollback to savepoint antes_da_previa_do_link;

-- ============================================================================
-- Access link replaces access (0033)
-- ============================================================================

savepoint antes_da_troca_do_acesso;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- "João Silva" in Club A with 120 points, who already has an access saved with
-- (69) 99999-0001, and a second access link the board issued for him.
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid;
  v_type     uuid;
  v_activity uuid;
  v_token    text;
  v_outcome  text;
  v_user     uuid;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'João', 'Silva', true)
  returning id into v_joao;

  select id into strict v_type from activity_type where club_id = v_a and archived_at is null limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, 'Campanha do João', current_date, 120)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id)
  values (v_a, v_activity, v_joao);

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  set local role anon;
  v_outcome := redeem_access_link(v_token, '69999990001', 'senhaantiga');
  reset role;
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o primeiro acesso do João devolveu %.', v_outcome;
  end if;
  select auth_user_id into strict v_user from member_access where member_id = v_joao;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  perform set_config('test.replace_joao', v_joao::text, true);
  perform set_config('test.replace_user', v_user::text, true);
  perform set_config('test.replace_token', v_token, true);
end;
$$;

-- Redeems the second link of João as `anon`.
create function test_replace_redeem(p_whatsapp text, p_password text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(current_setting('test.replace_token'), p_whatsapp, p_password);
  reset role;
  return v_outcome;
end;
$$;

-- Whether an account takes this number and this password.
create function test_replace_signs_in(p_whatsapp text, p_password text) returns boolean
language sql
as $$
  select exists (
    select 1 from auth.users
     where email = p_whatsapp || '@clube.invalid'
       and encrypted_password = extensions.crypt(p_password, encrypted_password)
  );
$$;

-- Everything a redemption may write, to compare before and after.
create function test_replace_snapshot() returns text
language sql
as $$
  select jsonb_build_object(
    'users',      (select jsonb_agg(to_jsonb(u) order by u.id) from auth.users u),
    'identities', (select jsonb_agg(to_jsonb(i) order by i.id) from auth.identities i),
    'accesses',   (select jsonb_agg(to_jsonb(a) order by a.id) from member_access a),
    'links',      (select jsonb_agg(to_jsonb(l) order by l.id) from access_link l),
    'members',    (select count(*) from member),
    'requests',   (select count(*) from membership_request)
  )::text;
$$;

-- Redeems the second link expecting a refusal: nothing is written and João
-- still gets in with the old number and password.
create function test_replace_refused(p_case text, p_whatsapp text, p_password text, p_outcome text)
returns void
language plpgsql
as $$
declare
  v_before  text := test_replace_snapshot();
  v_outcome text;
begin
  v_outcome := test_replace_redeem(p_whatsapp, p_password);

  if v_outcome is distinct from p_outcome then
    raise exception 'FALHOU: % devolveu %, e não %.', p_case, v_outcome, p_outcome;
  end if;
  if test_replace_snapshot() is distinct from v_before then
    raise exception 'FALHOU: % recusou, mas gravou alguma coisa.', p_case;
  end if;
  if not test_replace_signs_in('69999990001', 'senhaantiga') then
    raise exception 'FALHOU: depois de %, a senha antiga deixou de entrar.', p_case;
  end if;
end;
$$;

savepoint caso_da_troca;

-- REQ-016: João forgot the password and uses a new link with the same (69) 99999-0001 and a new password: he gets in with the new password, the old one works 0 times
-- senha esquecida
do $$
declare
  v_joao   uuid := current_setting('test.replace_joao')::uuid;
  v_user   uuid := current_setting('test.replace_user')::uuid;
  v_out    text;
  v_access record;
  n        int;
begin
  v_out := test_replace_redeem('69999990001', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: a senha nova devolveu %, e não redeemed.', v_out;
  end if;

  if not test_replace_signs_in('69999990001', 'abcdefgh') then
    raise exception 'FALHOU: o João não entra com a senha nova.';
  end if;
  if test_replace_signs_in('69999990001', 'senhaantiga') then
    raise exception 'FALHOU: a senha antiga ainda entra.';
  end if;

  select count(*) into n from auth.users where email = '69999990001@clube.invalid' and id = v_user;
  if n <> 1 then
    raise exception 'FALHOU: a senha nova não ficou na mesma conta do João.';
  end if;

  select count(*) into n from member_access where member_id = v_joao;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
  select * into strict v_access from member_access where member_id = v_joao;
  if v_access.whatsapp is distinct from '69999990001' or v_access.auth_user_id is distinct from v_user then
    raise exception 'FALHOU: o acesso do João mudou de número ou de conta.';
  end if;

  select count(*) into n from access_link
   where member_id = v_joao
     and token_hash = encode(extensions.digest(current_setting('test.replace_token'), 'sha256'), 'hex')
     and used_at is not null
     and used_whatsapp = '69999990001'
     and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o novo link não ficou marcado como usado.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: João changes to the number (69) 98888-0001 through the link: he gets in with (69) 98888-0001, and (69) 99999-0001 gets in 0 times
-- troca de número
do $$
declare
  v_joao uuid := current_setting('test.replace_joao')::uuid;
  v_user uuid := current_setting('test.replace_user')::uuid;
  v_out  text;
  n      int;
begin
  v_out := test_replace_redeem('69988880001', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: a troca de número devolveu %, e não redeemed.', v_out;
  end if;

  if not test_replace_signs_in('69988880001', 'abcdefgh') then
    raise exception 'FALHOU: o João não entra com o número novo.';
  end if;
  select count(*) into n from auth.users where email = '69999990001@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o número antigo ainda tem % contas.', n;
  end if;

  select count(*) into n from auth.users where id = v_user and email = '69988880001@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: o número novo não ficou na mesma conta do João.';
  end if;
  select count(*) into n from auth.identities
   where user_id = v_user and provider = 'email' and identity_data ->> 'email' = '69988880001@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: a identidade da conta ficou com o endereço antigo.';
  end if;

  select count(*) into n from member_access
   where member_id = v_joao and auth_user_id = v_user and whatsapp = '69988880001';
  if n <> 1 then
    raise exception 'FALHOU: o acesso do João não ficou com o número novo.';
  end if;

  select count(*) into n from access_link
   where member_id = v_joao
     and token_hash = encode(extensions.digest(current_setting('test.replace_token'), 'sha256'), 'hex')
     and used_at is not null
     and used_whatsapp = '69988880001';
  if n <> 1 then
    raise exception 'FALHOU: o novo link não guardou o número novo.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: changing the number through the link keeps the member, the club, the 120 points and the member mark
-- mesmo associado, mesma conta
do $$
declare
  v_a       uuid := current_setting('test.club_a')::uuid;
  v_joao    uuid := current_setting('test.replace_joao')::uuid;
  v_user    uuid := current_setting('test.replace_user')::uuid;
  v_before  record;
  v_after   record;
  v_account record;
  v_members int;
  v_users   int;
  v_out     text;
  n         int;
begin
  select count(*) into v_members from member;
  select count(*) into v_users from auth.users;
  select * into strict v_before from member_access where member_id = v_joao;

  v_out := test_replace_redeem('69988880001', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: a troca devolveu %, e não redeemed.', v_out;
  end if;

  select count(*) into n from member_access where member_id = v_joao;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
  select * into strict v_after from member_access where member_id = v_joao;
  if v_after.id is distinct from v_before.id
     or v_after.auth_user_id is distinct from v_user
     or v_after.club_id is distinct from v_a
     or v_after.created_at is distinct from v_before.created_at then
    raise exception 'FALHOU: a troca mudou a linha, a conta ou o clube do acesso.';
  end if;

  select * into strict v_account from auth.users where id = v_user;
  if v_account.raw_app_meta_data -> 'member' is distinct from 'true'::jsonb then
    raise exception 'FALHOU: a conta do João perdeu a marca de associado.';
  end if;
  if coalesce(v_account.raw_user_meta_data, '{}'::jsonb) ? 'senha_inicial' then
    raise exception 'FALHOU: a conta do João ficou com senha inicial.';
  end if;

  select count(*) into n from member;
  if n <> v_members then
    raise exception 'FALHOU: a troca criou % associados.', n - v_members;
  end if;
  select count(*) into n from auth.users;
  if n <> v_users then
    raise exception 'FALHOU: a troca criou % contas.', n - v_users;
  end if;

  select coalesce(sum(a.points), 0) into n
    from member_access m
    join attendance t on t.member_id = m.member_id
    join activity a on a.id = t.activity_id
   where m.auth_user_id = v_user;
  if n <> 120 then
    raise exception 'FALHOU: o João vê % pontos, e não 120.', n;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', v_user)::text, true);
  set local role authenticated;
  select count(*) into n from my_member_access()
   where member_id = v_joao and club_id = v_a and whatsapp = '69988880001';
  reset role;
  perform set_config('request.jwt.claims', null, true);
  if n <> 1 then
    raise exception 'FALHOU: o João não lê o próprio acesso depois da troca.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: changing to the number of another access saves nothing and the old number and password still work
-- número de outro acesso
do $$
declare
  v_a     uuid := current_setting('test.club_a')::uuid;
  v_other uuid;
  v_user  uuid;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'Outro', 'Associado', true)
  returning id into v_other;
  v_user := create_member_login('69988880002@clube.invalid',
                                extensions.crypt('abcdefgh', extensions.gen_salt('bf')));
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_a, v_other, v_user, '69988880002');

  perform test_replace_refused('número de outro acesso', '69988880002', 'abcdefgh', 'whatsapp_in_use');
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: changing to the number of a request waiting for approval saves nothing
-- número de pedido aguardando
do $$
begin
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status)
  values (current_setting('test.club_b')::uuid, 'Carlos Pereira', '69999990004', 'x', 'pending');

  perform test_replace_refused('número de pedido aguardando', '69999990004', 'abcdefgh', 'whatsapp_in_use');
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: a new password of 7 characters "abcdefg" is not saved and the old password still works
-- senha nova curta
do $$
declare
  v_before text := test_replace_snapshot();
begin
  begin
    perform test_replace_redeem('69999990001', 'abcdefg');
    raise exception 'FALHOU: a senha de 7 caracteres foi aceita.';
  exception
    when check_violation then null;
  end;
  reset role;

  if test_replace_snapshot() is distinct from v_before then
    raise exception 'FALHOU: a senha curta foi recusada, mas gravou alguma coisa.';
  end if;
  if not test_replace_signs_in('69999990001', 'senhaantiga') then
    raise exception 'FALHOU: depois da senha curta, a senha antiga deixou de entrar.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: the new link used again with another number saves nothing: the number and password of the first use stay
-- link da troca já usado
do $$
declare
  v_before text;
  v_out    text;
begin
  v_out := test_replace_redeem('69999990001', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o primeiro uso do novo link devolveu %.', v_out;
  end if;
  v_before := test_replace_snapshot();

  v_out := test_replace_redeem('69977770001', 'outrasenha');
  if v_out is distinct from 'link_not_valid' then
    raise exception 'FALHOU: o link já usado devolveu %, e não link_not_valid.', v_out;
  end if;
  if test_replace_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o link já usado gravou alguma coisa.';
  end if;
  if not test_replace_signs_in('69999990001', 'abcdefgh') then
    raise exception 'FALHOU: o João perdeu o número ou a senha do primeiro uso.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: a canceled link of a member who has an access saves nothing
-- link cancelado
do $$
begin
  update access_link set revoked_at = now()
   where token_hash = encode(extensions.digest(current_setting('test.replace_token'), 'sha256'), 'hex');

  perform test_replace_refused('link cancelado', '69988880001', 'abcdefgh', 'link_not_valid');
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: an expired link of a member who has an access saves nothing
-- link vencido
do $$
begin
  update access_link set created_at = now() - interval '25 hours'
   where token_hash = encode(extensions.digest(current_setting('test.replace_token'), 'sha256'), 'hex');

  perform test_replace_refused('link vencido', '69988880001', 'abcdefgh', 'link_not_valid');
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

savepoint caso_da_troca;

-- REQ-016: without sign-in and with a wrong token the existing access is not changed
-- anônimo com token errado
do $$
begin
  perform set_config('test.replace_token', repeat('0', 64), true);

  perform test_replace_refused('token errado', '69988880001', 'abcdefgh', 'link_not_valid');
end;
$$;

reset role;
rollback to savepoint caso_da_troca;

rollback to savepoint antes_da_troca_do_acesso;

-- ============================================================================
-- Access link usage and access removal (0034)
-- ============================================================================

savepoint antes_da_retirada_do_acesso;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- "João Silva" in Club A with 120 points, who created his access with
-- (69) 97777-0009 through a link used at 9h00 of 03/12 (Brasília).
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid;
  v_type     uuid;
  v_activity uuid;
  v_link     uuid;
  v_token    text;
  v_outcome  text;
  v_user     uuid;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'João', 'Silva', true)
  returning id into v_joao;

  select id into strict v_type from activity_type where club_id = v_a and archived_at is null limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, 'Campanha do João', current_date, 120)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id)
  values (v_a, v_activity, v_joao);

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select id, token into strict v_link, v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  set local role anon;
  v_outcome := redeem_access_link(v_token, '69977770009', 'senhadoestranho');
  reset role;
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o acesso do João devolveu %.', v_outcome;
  end if;
  select auth_user_id into strict v_user from member_access where member_id = v_joao;

  update access_link set used_at = '2026-12-03 12:00:00+00' where id = v_link;

  perform set_config('test.removal_joao', v_joao::text, true);
  perform set_config('test.removal_link', v_link::text, true);
  perform set_config('test.removal_user', v_user::text, true);
end;
$$;

-- Lists João's links signed in as this account.
create function test_removal_list(p_sub text)
returns table (id uuid, used_at timestamptz, used_whatsapp text, holds_access boolean, whole jsonb)
language plpgsql
as $$
#variable_conflict use_column
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_sub)::text, true);
  set local role authenticated;
  return query
    select l.id, l.used_at, l.used_whatsapp, l.holds_access, to_jsonb(l)
      from member_access_links(current_setting('test.removal_joao')::uuid) l;
  reset role;
  perform set_config('request.jwt.claims', null, true);
end;
$$;

-- Removes the access of a link signed in as this account.
create function test_removal_remove(p_sub text, p_link uuid) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_sub)::text, true);
  set local role authenticated;
  v_outcome := remove_member_access(p_link);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  return v_outcome;
end;
$$;

-- Issues another link for João as the board of Club A.
create function test_removal_issue(out link_id uuid, out link_token text)
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select i.id, i.token into strict link_id, link_token
    from issue_access_link(current_setting('test.removal_joao')::uuid) i;
  reset role;
  perform set_config('request.jwt.claims', null, true);
end;
$$;

-- Redeems a link as `anon`.
create function test_removal_redeem(p_token text, p_whatsapp text, p_password text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(p_token, p_whatsapp, p_password);
  reset role;
  return v_outcome;
end;
$$;

-- Everything a removal may touch, to compare before and after.
create function test_removal_snapshot() returns text
language sql
as $$
  select jsonb_build_object(
    'users',       (select jsonb_agg(to_jsonb(u) order by u.id) from auth.users u),
    'identities',  (select jsonb_agg(to_jsonb(i) order by i.id) from auth.identities i),
    'accesses',    (select jsonb_agg(to_jsonb(a) order by a.id) from member_access a),
    'links',       (select jsonb_agg(to_jsonb(l) order by l.id) from access_link l),
    'members',     (select jsonb_agg(to_jsonb(m) order by m.id) from member m),
    'attendances', (select count(*) from attendance)
  )::text;
$$;

-- Both functions must be refused with 42501 for this account, writing nothing.
create function test_removal_forbidden(p_case text, p_sub text) returns void
language plpgsql
as $$
declare
  v_before text := test_removal_snapshot();
begin
  begin
    perform * from test_removal_list(p_sub);
    raise exception 'FALHOU: % listou os links do João.', p_case;
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  begin
    perform test_removal_remove(p_sub, current_setting('test.removal_link')::uuid);
    raise exception 'FALHOU: % tirou o acesso do João.', p_case;
  exception
    when insufficient_privilege then null;
  end;
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if test_removal_snapshot() is distinct from v_before then
    raise exception 'FALHOU: % foi recusado, mas gravou alguma coisa.', p_case;
  end if;
end;
$$;

savepoint caso_da_retirada;

-- REQ-050: link do João usado às 9h00 de 03/12 com (69) 97777-0009
do $$
declare
  v_row record;
  n     int;
begin
  select count(*) into n from test_removal_list(current_setting('test.user_a'));
  if n <> 1 then
    raise exception 'FALHOU: a Diretoria vê % links do João, e não 1.', n;
  end if;
  select * into strict v_row from test_removal_list(current_setting('test.user_a'));
  if v_row.id is distinct from current_setting('test.removal_link')::uuid
     or v_row.used_at is distinct from '2026-12-03 12:00:00+00'::timestamptz
     or v_row.used_whatsapp is distinct from '69977770009'
     or v_row.holds_access is distinct from true then
    raise exception 'FALHOU: o link usado veio como %.', v_row.whole;
  end if;
  if v_row.whole ? 'token_hash' or v_row.whole ? 'token' then
    raise exception 'FALHOU: a lista entregou o token do link.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: Diretoria tira esse Acesso: 0 entradas com (69) 97777-0009
do $$
declare
  v_joao uuid := current_setting('test.removal_joao')::uuid;
  v_user uuid := current_setting('test.removal_user')::uuid;
  v_link uuid := current_setting('test.removal_link')::uuid;
  v_row  record;
  v_out  text;
  n      int;
begin
  v_out := test_removal_remove(current_setting('test.user_a'), v_link);
  if v_out is distinct from 'removed' then
    raise exception 'FALHOU: tirar o acesso devolveu %, e não removed.', v_out;
  end if;

  select count(*) into n from auth.users where email = '69977770009@clube.invalid' or id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % contas com o número tirado.', n;
  end if;
  select count(*) into n from auth.identities where user_id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % identidades da conta tirada.', n;
  end if;
  select count(*) into n from member_access where member_id = v_joao;
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;

  select count(*) into n from member where id = v_joao and active;
  if n <> 1 then
    raise exception 'FALHOU: o João deixou de ser associado ativo.';
  end if;
  select coalesce(sum(a.points), 0) into n
    from attendance t
    join activity a on a.id = t.activity_id
   where t.member_id = v_joao;
  if n <> 120 then
    raise exception 'FALHOU: o João ficou com % pontos, e não 120.', n;
  end if;

  select * into strict v_row from test_removal_list(current_setting('test.user_a'));
  if v_row.used_at is distinct from '2026-12-03 12:00:00+00'::timestamptz
     or v_row.used_whatsapp is distinct from '69977770009'
     or v_row.holds_access is distinct from false then
    raise exception 'FALHOU: depois da retirada o link veio como %.', v_row.whole;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: Diretoria manda link novo ao João depois de tirar o Acesso: 1 link ativo
do $$
declare
  v_joao  uuid := current_setting('test.removal_joao')::uuid;
  v_new   record;
  v_out   text;
  n       int;
begin
  perform test_removal_remove(current_setting('test.user_a'), current_setting('test.removal_link')::uuid);
  select * into strict v_new from test_removal_issue();

  select count(*) into n from access_link
   where member_id = v_joao
     and used_at is null
     and revoked_at is null
     and now() < created_at + interval '24 hours';
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % links ativos, e não 1.', n;
  end if;

  if whatsapp_in_use('69977770009') then
    raise exception 'FALHOU: o número tirado continua em uso.';
  end if;

  v_out := test_removal_redeem(v_new.link_token, '69977770010', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o link novo devolveu %, e não redeemed.', v_out;
  end if;
  select count(*) into n from member_access where member_id = v_joao and whatsapp = '69977770010';
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos novos.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: tirar de novo não apaga nada
do $$
declare
  v_before text;
  v_out    text;
begin
  perform test_removal_remove(current_setting('test.user_a'), current_setting('test.removal_link')::uuid);
  v_before := test_removal_snapshot();

  v_out := test_removal_remove(current_setting('test.user_a'), current_setting('test.removal_link')::uuid);
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: tirar de novo devolveu %, e não no_access.', v_out;
  end if;
  if test_removal_snapshot() is distinct from v_before then
    raise exception 'FALHOU: tirar de novo gravou alguma coisa.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: só o último link usado segura o Acesso
do $$
declare
  v_old    uuid := current_setting('test.removal_link')::uuid;
  v_new    record;
  v_before text;
  v_out    text;
  n        int;
begin
  select * into strict v_new from test_removal_issue();
  v_out := test_removal_redeem(v_new.link_token, '69977770010', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o resgate mais novo devolveu %.', v_out;
  end if;

  select count(*) into n from test_removal_list(current_setting('test.user_a')) l
   where (l.id = v_old and not l.holds_access) or (l.id = v_new.link_id and l.holds_access);
  if n <> 2 then
    raise exception 'FALHOU: o acesso não ficou só no último link usado.';
  end if;

  v_before := test_removal_snapshot();
  v_out := test_removal_remove(current_setting('test.user_a'), v_old);
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: o link antigo devolveu %, e não no_access.', v_out;
  end if;
  if test_removal_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o link antigo mexeu no acesso novo.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: link não usado não tira acesso
do $$
declare
  v_new    record;
  v_before text;
  v_out    text;
begin
  select * into strict v_new from test_removal_issue();
  v_before := test_removal_snapshot();

  v_out := test_removal_remove(current_setting('test.user_a'), v_new.link_id);
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: o link não usado devolveu %, e não no_access.', v_out;
  end if;
  if test_removal_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o link não usado gravou alguma coisa.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: Clube B não vê nem tira acesso do Clube A
do $$
begin
  perform test_removal_forbidden('a Diretoria do Clube B', current_setting('test.user_b'));

  begin
    perform test_removal_remove(current_setting('test.user_b'), gen_random_uuid());
    raise exception 'FALHOU: um link que não existe não foi recusado.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: Associado não lista nem tira acesso
do $$
begin
  perform test_removal_forbidden('o próprio João', current_setting('test.removal_user'));
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: anônimo não executa as funções do histórico
do $$
declare
  v_joao   uuid := current_setting('test.removal_joao')::uuid;
  v_link   uuid := current_setting('test.removal_link')::uuid;
  v_before text := test_removal_snapshot();
begin
  begin
    set local role anon;
    perform * from member_access_links(v_joao);
    raise exception 'FALHOU: o anônimo listou os links do João.';
  exception
    when insufficient_privilege then
      if sqlerrm not like 'permission denied%' then
        raise exception 'FALHOU: o anônimo executou a lista: %.', sqlerrm;
      end if;
  end;
  reset role;

  begin
    set local role anon;
    perform remove_member_access(v_link);
    raise exception 'FALHOU: o anônimo tirou o acesso do João.';
  exception
    when insufficient_privilege then
      if sqlerrm not like 'permission denied%' then
        raise exception 'FALHOU: o anônimo executou a retirada: %.', sqlerrm;
      end if;
  end;
  reset role;

  if test_removal_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o anônimo gravou alguma coisa.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

-- Marks the own attendance signed in as this account.
create function test_removal_mark(p_sub text, p_activity uuid, p_day date) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_sub)::text, true);
  set local role authenticated;
  v_outcome := mark_my_attendance(p_activity, p_day);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  return v_outcome;
end;
$$;

-- An activity of Club A on this day.
create function test_removal_activity(p_name text, p_day date, p_points int) returns uuid
language plpgsql
as $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_type     uuid;
  v_activity uuid;
begin
  select id into strict v_type from activity_type where club_id = v_a and archived_at is null
   order by name limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, p_name, p_day, p_points)
  returning id into v_activity;
  return v_activity;
end;
$$;

savepoint caso_da_retirada;

-- REQ-050 C2: the board removes this access, which had marked 2 pending attendances and had the one of 05/08 approved:
-- 0 pending, 1 approved, 0 sign-ins with (69) 97777-0009
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid := current_setting('test.removal_joao')::uuid;
  v_user     uuid := current_setting('test.removal_user')::uuid;
  v_today    date;
  v_august   date;
  v_approved uuid;
  v_first    uuid;
  v_second   uuid;
  v_out      text;
  n          int;
begin
  delete from attendance where member_id = v_joao;

  v_today := club_today(v_a);
  -- 05/08 of the current Lions year, which starts in July.
  v_august := make_date(
    extract(year from v_today)::int - case when extract(month from v_today) >= 7 then 0 else 1 end, 8, 5);
  v_approved := test_removal_activity('Reunião de 05/08', v_august, 10);
  insert into attendance (club_id, activity_id, member_id, status, created_by)
  values (v_a, v_approved, v_joao, 'approved', v_user);

  v_first := test_removal_activity('Reunião de hoje', v_today, 10);
  v_second := test_removal_activity('Campanha de hoje', v_today, 10);
  v_out := test_removal_mark(v_user::text, v_first, v_today);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar a primeira presença.', v_out;
  end if;
  v_out := test_removal_mark(v_user::text, v_second, v_today);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar a segunda presença.', v_out;
  end if;
  select count(*) into n from attendance where member_id = v_joao and status = 'pending' and created_by = v_user;
  if n <> 2 then
    raise exception 'FALHOU: o João começou com % presenças pendentes, e não 2.', n;
  end if;

  v_out := test_removal_remove(current_setting('test.user_a'), current_setting('test.removal_link')::uuid);
  if v_out is distinct from 'removed' then
    raise exception 'FALHOU: tirar o acesso devolveu %, e não removed.', v_out;
  end if;

  select count(*) into n from attendance where member_id = v_joao and status = 'pending';
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % presenças pendentes, e não 0.', n;
  end if;
  select count(*) into n from attendance where member_id = v_joao and status = 'approved';
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % presenças aprovadas, e não 1.', n;
  end if;
  select count(*) into n from attendance
   where member_id = v_joao and activity_id = v_approved and status = 'approved' and created_by is null;
  if n <> 1 then
    raise exception 'FALHOU: há % presenças aprovadas de 05/08 sem autor, e não 1.', n;
  end if;
  select count(*) into n from auth.users where email = '69977770009@clube.invalid' or id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % contas com o número tirado.', n;
  end if;
  select count(*) into n from member_access where member_id = v_joao;
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: the pending attendance of another member stays
do $$
declare
  v_a          uuid := current_setting('test.club_a')::uuid;
  v_joao       uuid := current_setting('test.removal_joao')::uuid;
  v_user       uuid := current_setting('test.removal_user')::uuid;
  v_maria      uuid;
  v_maria_user uuid;
  v_token      text;
  v_today      date;
  v_activity   uuid;
  v_out        text;
  n            int;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'Maria', 'Souza', true)
  returning id into v_maria;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select i.token into strict v_token from issue_access_link(v_maria) i;
  reset role;
  perform set_config('request.jwt.claims', null, true);

  v_out := test_removal_redeem(v_token, '69977770014', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o acesso da Maria devolveu %.', v_out;
  end if;
  select auth_user_id into strict v_maria_user from member_access where member_id = v_maria;

  v_today := club_today(v_a);
  v_activity := test_removal_activity('Reunião de hoje', v_today, 10);
  v_out := test_removal_mark(v_user::text, v_activity, v_today);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar presença.', v_out;
  end if;
  v_out := test_removal_mark(v_maria_user::text, v_activity, v_today);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: a Maria recebeu % ao marcar presença.', v_out;
  end if;

  v_out := test_removal_remove(current_setting('test.user_a'), current_setting('test.removal_link')::uuid);
  if v_out is distinct from 'removed' then
    raise exception 'FALHOU: tirar o acesso devolveu %, e não removed.', v_out;
  end if;

  select count(*) into n from attendance
   where member_id = v_maria and activity_id = v_activity and status = 'pending' and created_by = v_maria_user;
  if n <> 1 then
    raise exception 'FALHOU: a Maria ficou com % presenças pendentes, e não 1.', n;
  end if;
  select count(*) into n from attendance where member_id = v_joao and status = 'pending';
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % presenças pendentes, e não 0.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: an old link does not undo pending attendances
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid := current_setting('test.removal_joao')::uuid;
  v_old      uuid := current_setting('test.removal_link')::uuid;
  v_new      record;
  v_new_user uuid;
  v_today    date;
  v_activity uuid;
  v_before   text;
  v_out      text;
  n          int;
begin
  select * into strict v_new from test_removal_issue();
  v_out := test_removal_redeem(v_new.link_token, '69977770010', 'abcdefgh');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o resgate mais novo devolveu %.', v_out;
  end if;
  select auth_user_id into strict v_new_user from member_access where member_id = v_joao;

  v_today := club_today(v_a);
  v_activity := test_removal_activity('Reunião de hoje', v_today, 10);
  v_out := test_removal_mark(v_new_user::text, v_activity, v_today);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar presença.', v_out;
  end if;

  v_before := test_removal_snapshot();
  v_out := test_removal_remove(current_setting('test.user_a'), v_old);
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: o link antigo devolveu %, e não no_access.', v_out;
  end if;
  if test_removal_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o link antigo gravou alguma coisa.';
  end if;
  select count(*) into n from attendance
   where member_id = v_joao and activity_id = v_activity and status = 'pending' and created_by = v_new_user;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % presenças pendentes, e não 1.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

savepoint caso_da_retirada;

-- REQ-050: Club B does not undo pending attendances of Club A
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid := current_setting('test.removal_joao')::uuid;
  v_user     uuid := current_setting('test.removal_user')::uuid;
  v_today    date;
  v_activity uuid;
  v_out      text;
  n          int;
begin
  v_today := club_today(v_a);
  v_activity := test_removal_activity('Reunião de hoje', v_today, 10);
  v_out := test_removal_mark(v_user::text, v_activity, v_today);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar presença.', v_out;
  end if;

  perform test_removal_forbidden('a Diretoria do Clube B', current_setting('test.user_b'));

  select count(*) into n from attendance
   where member_id = v_joao and activity_id = v_activity and status = 'pending' and created_by = v_user;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % presenças pendentes, e não 1.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_retirada;

rollback to savepoint antes_da_retirada_do_acesso;

-- ============================================================================
-- Own access deletion (0035)
-- ============================================================================

savepoint antes_do_acesso_apagado;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- "João Silva" in Club A with 120 points, whose access is (69) 97777-0011, and
-- "Maria Souza", of the same club, whose access is (69) 97777-0012.
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid;
  v_maria    uuid;
  v_type     uuid;
  v_activity uuid;
  v_link     uuid;
  v_token    text;
  v_outcome  text;
  v_user     uuid;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'João', 'Silva', true)
  returning id into v_joao;
  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'Maria', 'Souza', true)
  returning id into v_maria;

  select id into strict v_type from activity_type where club_id = v_a and archived_at is null limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, 'Campanha do João', current_date, 120)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id)
  values (v_a, v_activity, v_joao);

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select id, token into strict v_link, v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  set local role anon;
  v_outcome := redeem_access_link(v_token, '69977770011', 'senhadojoao');
  reset role;
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o acesso do João devolveu %.', v_outcome;
  end if;
  select auth_user_id into strict v_user from member_access where member_id = v_joao;

  perform set_config('test.own_joao', v_joao::text, true);
  perform set_config('test.own_joao_user', v_user::text, true);
  perform set_config('test.own_link', v_link::text, true);

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_maria);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  set local role anon;
  v_outcome := redeem_access_link(v_token, '69977770012', 'senhadamaria');
  reset role;
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o acesso da Maria devolveu %.', v_outcome;
  end if;
  select auth_user_id into strict v_user from member_access where member_id = v_maria;

  perform set_config('test.own_maria', v_maria::text, true);
  perform set_config('test.own_maria_user', v_user::text, true);
end;
$$;

-- Deletes the own access signed in as this account; null means no `sub`.
create function test_own_delete(p_sub text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_sub)::text, true);
  set local role authenticated;
  v_outcome := delete_my_member_access();
  reset role;
  perform set_config('request.jwt.claims', null, true);
  return v_outcome;
end;
$$;

-- Issues another link for João as the board of Club A.
create function test_own_issue(out link_id uuid, out link_token text)
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select i.id, i.token into strict link_id, link_token
    from issue_access_link(current_setting('test.own_joao')::uuid) i;
  reset role;
  perform set_config('request.jwt.claims', null, true);
end;
$$;

-- Redeems a link as `anon`.
create function test_own_redeem(p_token text, p_whatsapp text, p_password text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(p_token, p_whatsapp, p_password);
  reset role;
  return v_outcome;
end;
$$;

-- João's points on the ranking.
create function test_own_points() returns int
language sql
as $$
  select coalesce(sum(a.points), 0)::int
    from attendance t
    join activity a on a.id = t.activity_id
   where t.member_id = current_setting('test.own_joao')::uuid;
$$;

-- Everything a deletion may touch, to compare before and after.
create function test_own_snapshot() returns text
language sql
as $$
  select jsonb_build_object(
    'users',       (select jsonb_agg(to_jsonb(u) order by u.id) from auth.users u),
    'identities',  (select jsonb_agg(to_jsonb(i) order by i.id) from auth.identities i),
    'accesses',    (select jsonb_agg(to_jsonb(a) order by a.id) from member_access a),
    'club_access', (select jsonb_agg(to_jsonb(c) order by to_jsonb(c)::text) from club_access c),
    'links',       (select jsonb_agg(to_jsonb(l) order by l.id) from access_link l),
    'members',     (select jsonb_agg(to_jsonb(m) order by m.id) from member m),
    'attendances', (select jsonb_agg(to_jsonb(t) order by to_jsonb(t)::text) from attendance t)
  )::text;
$$;

-- Maria's account, identities and access.
create function test_own_maria_snapshot() returns text
language sql
as $$
  select jsonb_build_object(
    'users',      (select jsonb_agg(to_jsonb(u)) from auth.users u
                    where u.id = current_setting('test.own_maria_user')::uuid),
    'identities', (select jsonb_agg(to_jsonb(i) order by i.id) from auth.identities i
                    where i.user_id = current_setting('test.own_maria_user')::uuid),
    'accesses',   (select jsonb_agg(to_jsonb(a)) from member_access a
                    where a.member_id = current_setting('test.own_maria')::uuid
                      and a.whatsapp = '69977770012')
  )::text;
$$;

savepoint caso_do_acesso_apagado;

-- REQ-033: João com 120 pontos apaga o Acesso: 120 pontos, 0 entradas com o número
do $$
declare
  v_joao   uuid := current_setting('test.own_joao')::uuid;
  v_user   uuid := current_setting('test.own_joao_user')::uuid;
  v_link   uuid := current_setting('test.own_link')::uuid;
  v_before access_link%rowtype;
  v_after  access_link%rowtype;
  v_out    text;
  n        int;
begin
  select * into strict v_before from access_link where id = v_link;

  v_out := test_own_delete(v_user::text);
  if v_out is distinct from 'deleted' then
    raise exception 'FALHOU: apagar o acesso devolveu %, e não deleted.', v_out;
  end if;

  select count(*) into n from auth.users where email = '69977770011@clube.invalid' or id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % contas com o número apagado.', n;
  end if;
  select count(*) into n from auth.identities where user_id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % identidades da conta apagada.', n;
  end if;
  select count(*) into n from member_access where member_id = v_joao;
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;

  select count(*) into n from member where id = v_joao and active;
  if n <> 1 then
    raise exception 'FALHOU: o João deixou de ser associado ativo.';
  end if;
  if test_own_points() <> 120 then
    raise exception 'FALHOU: o João ficou com % pontos, e não 120.', test_own_points();
  end if;

  select * into strict v_after from access_link where id = v_link;
  if v_after.used_at is null
     or v_after.used_at is distinct from v_before.used_at
     or v_after.used_whatsapp is distinct from v_before.used_whatsapp then
    raise exception 'FALHOU: o link usado mudou depois de apagar o acesso.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- REQ-033: João não confirma: Acesso mantido, 1 forma de entrar
do $$
declare
  n int;
begin
  -- Nothing is called: without the confirmation the app asks nothing.
  select count(*) into n from auth.users where email = '69977770011@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: há % contas com o número do João, e não 1.', n;
  end if;
  select count(*) into n from member_access
   where member_id = current_setting('test.own_joao')::uuid
     and auth_user_id = current_setting('test.own_joao_user')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos, e não 1.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- REQ-033: João pede link e cria o Acesso de novo: 1 Acesso, 120 pontos
do $$
declare
  v_joao uuid := current_setting('test.own_joao')::uuid;
  v_new  record;
  v_out  text;
  n      int;
begin
  v_out := test_own_delete(current_setting('test.own_joao_user'));
  if v_out is distinct from 'deleted' then
    raise exception 'FALHOU: apagar o acesso devolveu %, e não deleted.', v_out;
  end if;

  select * into strict v_new from test_own_issue();
  select count(*) into n from access_link
   where id = v_new.link_id
     and used_at is null
     and revoked_at is null
     and now() < created_at + interval '24 hours';
  if n <> 1 then
    raise exception 'FALHOU: o link novo do João não está ativo.';
  end if;

  v_out := test_own_redeem(v_new.link_token, '69977770011', 'senhanovadojoao');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o link novo devolveu %, e não redeemed.', v_out;
  end if;
  select count(*) into n from member_access where member_id = v_joao and whatsapp = '69977770011';
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % acessos, e não 1.', n;
  end if;
  if test_own_points() <> 120 then
    raise exception 'FALHOU: o João ficou com % pontos, e não 120.', test_own_points();
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- apagar o próprio acesso não toca no de outro associado
do $$
declare
  v_before text := test_own_maria_snapshot();
begin
  perform test_own_delete(current_setting('test.own_joao_user'));

  if test_own_maria_snapshot() is distinct from v_before then
    raise exception 'FALHOU: apagar o acesso do João mexeu no acesso da Maria.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- conta sem acesso de associado não apaga nada
do $$
declare
  v_before text := test_own_snapshot();
  v_out    text;
begin
  v_out := test_own_delete(current_setting('test.user_a'));
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: a Diretoria recebeu %, e não no_access.', v_out;
  end if;

  v_out := test_own_delete(null);
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: a conta sem sub recebeu %, e não no_access.', v_out;
  end if;

  if test_own_snapshot() is distinct from v_before then
    raise exception 'FALHOU: uma conta sem acesso gravou alguma coisa.';
  end if;

  perform test_own_delete(current_setting('test.own_joao_user'));
  v_before := test_own_snapshot();

  v_out := test_own_delete(current_setting('test.own_joao_user'));
  if v_out is distinct from 'no_access' then
    raise exception 'FALHOU: apagar de novo devolveu %, e não no_access.', v_out;
  end if;
  if test_own_snapshot() is distinct from v_before then
    raise exception 'FALHOU: apagar de novo gravou alguma coisa.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- anônimo não apaga acesso
do $$
declare
  v_before text := test_own_snapshot();
begin
  begin
    set local role anon;
    perform delete_my_member_access();
    raise exception 'FALHOU: o anônimo executou a exclusão do acesso.';
  exception
    when insufficient_privilege then
      if sqlerrm not like 'permission denied%' then
        raise exception 'FALHOU: o anônimo executou a exclusão: %.', sqlerrm;
      end if;
  end;
  reset role;

  if test_own_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o anônimo gravou alguma coisa.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

-- Marks the own attendance signed in as this account.
create function test_own_mark(p_sub text, p_activity uuid, p_day date) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_sub)::text, true);
  set local role authenticated;
  v_outcome := mark_my_attendance(p_activity, p_day);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  return v_outcome;
end;
$$;

-- An activity of Club A on this day.
create function test_own_activity(p_name text, p_day date, p_points int) returns uuid
language plpgsql
as $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_type     uuid;
  v_activity uuid;
begin
  select id into strict v_type from activity_type where club_id = v_a and archived_at is null
   order by name limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, p_name, p_day, p_points)
  returning id into v_activity;
  return v_activity;
end;
$$;

savepoint caso_do_acesso_apagado;

-- REQ-033 C1: João with 120 points and 1 pending attendance deletes the access and confirms: 120 points on the ranking,
-- 0 pending attendances, 0 sign-ins with his number
do $$
declare
  v_a         uuid := current_setting('test.club_a')::uuid;
  v_joao      uuid := current_setting('test.own_joao')::uuid;
  v_user      uuid := current_setting('test.own_joao_user')::uuid;
  v_maria     uuid := current_setting('test.own_maria')::uuid;
  v_maria_usr uuid := current_setting('test.own_maria_user')::uuid;
  v_day       date;
  v_activity  uuid;
  v_slug      text;
  v_points    int;
  v_out       text;
  n           int;
begin
  -- The approved attendance of 120 points becomes one marked by his account.
  update attendance set created_by = v_user where member_id = v_joao;

  v_day := club_today(v_a);
  v_activity := test_own_activity('Reunião de hoje', v_day, 10);

  v_out := test_own_mark(v_user::text, v_activity, v_day);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar presença.', v_out;
  end if;
  v_out := test_own_mark(v_maria_usr::text, v_activity, v_day);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: a Maria recebeu % ao marcar presença.', v_out;
  end if;

  v_out := test_own_delete(v_user::text);
  if v_out is distinct from 'deleted' then
    raise exception 'FALHOU: apagar o acesso devolveu %, e não deleted.', v_out;
  end if;

  select count(*) into n from attendance where member_id = v_joao and status = 'pending';
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % presenças pendentes, e não 0.', n;
  end if;
  select count(*) into n from attendance where member_id = v_joao;
  if n <> 1 then
    raise exception 'FALHOU: o João ficou com % presenças, e não 1.', n;
  end if;
  select count(*) into n from attendance
   where member_id = v_joao and status = 'approved' and created_by is null;
  if n <> 1 then
    raise exception 'FALHOU: há % presenças aprovadas do João sem autor, e não 1.', n;
  end if;
  select count(*) into n from attendance
   where member_id = v_maria and activity_id = v_activity and status = 'pending' and created_by = v_maria_usr;
  if n <> 1 then
    raise exception 'FALHOU: a Maria ficou com % presenças pendentes, e não 1.', n;
  end if;

  select slug into strict v_slug from club where id = v_a;
  set local role anon;
  select r.points into v_points from public_ranking(v_slug) r where r.member_id = v_joao;
  reset role;
  if v_points is distinct from 120 then
    raise exception 'FALHOU: o ranking mostra o João com % pontos, e não 120.', v_points;
  end if;

  select count(*) into n from auth.users where email = '69977770011@clube.invalid' or id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % contas com o número apagado.', n;
  end if;
  select count(*) into n from member_access where member_id = v_joao;
  if n <> 0 then
    raise exception 'FALHOU: o João ficou com % acessos.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- REQ-033: an approved attendance of a closed year does not block the deletion
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid := current_setting('test.own_joao')::uuid;
  v_user     uuid := current_setting('test.own_joao_user')::uuid;
  v_day      date;
  v_activity uuid;
  v_out      text;
  n          int;
begin
  v_day := (club_today(v_a) - interval '1 year')::date;
  v_activity := test_own_activity('Campanha do ano passado', v_day, 50);
  insert into attendance (club_id, activity_id, member_id, status, created_by)
  values (v_a, v_activity, v_joao, 'approved', v_user);
  insert into lions_year_status (club_id, lions_year, closed_at)
  values (v_a, lions_year(v_day), now())
  on conflict (club_id, lions_year) do update set closed_at = excluded.closed_at, reopened_at = null;

  v_out := test_own_delete(v_user::text);
  if v_out is distinct from 'deleted' then
    raise exception 'FALHOU: apagar o acesso devolveu %, e não deleted.', v_out;
  end if;

  select count(*) into n from attendance
   where activity_id = v_activity and member_id = v_joao and status = 'approved' and created_by is null;
  if n <> 1 then
    raise exception 'FALHOU: há % presenças aprovadas no ano encerrado sem autor, e não 1.', n;
  end if;
  select count(*) into n from auth.users where email = '69977770011@clube.invalid' or id = v_user;
  if n <> 0 then
    raise exception 'FALHOU: ainda há % contas com o número apagado.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- REQ-033: rejected and canceled attendances stay
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_joao     uuid := current_setting('test.own_joao')::uuid;
  v_user     uuid := current_setting('test.own_joao_user')::uuid;
  v_day      date;
  v_rejected uuid;
  v_canceled uuid;
  v_out      text;
  n          int;
begin
  v_day := club_today(v_a);
  v_rejected := test_own_activity('Reunião recusada', v_day, 10);
  v_canceled := test_own_activity('Reunião cancelada', v_day, 10);

  v_out := test_own_mark(v_user::text, v_rejected, v_day);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar presença.', v_out;
  end if;
  update attendance set status = 'rejected' where activity_id = v_rejected and member_id = v_joao;
  insert into attendance (club_id, activity_id, member_id, status, created_by)
  values (v_a, v_canceled, v_joao, 'canceled', v_user);

  v_out := test_own_delete(v_user::text);
  if v_out is distinct from 'deleted' then
    raise exception 'FALHOU: apagar o acesso devolveu %, e não deleted.', v_out;
  end if;

  select count(*) into n from attendance
   where activity_id = v_rejected and member_id = v_joao and status = 'rejected' and created_by is null;
  if n <> 1 then
    raise exception 'FALHOU: há % presenças recusadas sem autor, e não 1.', n;
  end if;
  select count(*) into n from attendance
   where activity_id = v_canceled and member_id = v_joao and status = 'canceled' and created_by is null;
  if n <> 1 then
    raise exception 'FALHOU: há % presenças canceladas sem autor, e não 1.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

savepoint caso_do_acesso_apagado;

-- REQ-033: a member of Club B deletes the own access and nothing of Club A changes
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_b        uuid := current_setting('test.club_b')::uuid;
  v_user     uuid := current_setting('test.own_joao_user')::uuid;
  v_maria    uuid := current_setting('test.own_maria_user')::uuid;
  v_pedro    uuid;
  v_pedro_us uuid;
  v_token    text;
  v_day      date;
  v_activity uuid;
  v_before   text;
  v_after    text;
  v_query    text;
  v_out      text;
  n          int;
begin
  insert into member (club_id, first_name, last_name, active)
  values (v_b, 'Pedro', 'Lima', true)
  returning id into v_pedro;

  -- Earlier groups leave Club B without its board: give it back for this case.
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_b, 'president', current_setting('test.mem_b')::uuid, current_setting('test.user_b')::uuid);

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_b'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_pedro);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  v_out := test_own_redeem(v_token, '69977770013', 'senhadopedro');
  if v_out is distinct from 'redeemed' then
    raise exception 'FALHOU: o acesso do Pedro devolveu %.', v_out;
  end if;
  select auth_user_id into strict v_pedro_us from member_access where member_id = v_pedro;

  v_day := club_today(v_a);
  v_activity := test_own_activity('Reunião de hoje', v_day, 10);
  v_out := test_own_mark(v_user::text, v_activity, v_day);
  if v_out is distinct from 'marked' then
    raise exception 'FALHOU: o João recebeu % ao marcar presença.', v_out;
  end if;

  -- Attendances and accesses of Club A, and the accounts of João and Maria.
  v_query := $q$
    select jsonb_build_object(
      'attendances', (select jsonb_agg(to_jsonb(t) order by t.id) from attendance t where t.club_id = $1),
      'accesses',    (select jsonb_agg(to_jsonb(a) order by a.id) from member_access a where a.club_id = $1),
      'users',       (select jsonb_agg(to_jsonb(u) order by u.id) from auth.users u where u.id in ($2, $3))
    )::text
  $q$;
  execute v_query into v_before using v_a, v_user, v_maria;

  v_out := test_own_delete(v_pedro_us::text);
  if v_out is distinct from 'deleted' then
    raise exception 'FALHOU: o Pedro recebeu %, e não deleted.', v_out;
  end if;

  execute v_query into v_after using v_a, v_user, v_maria;
  if v_after is distinct from v_before then
    raise exception 'FALHOU: apagar o acesso do Pedro, do Clube B, mexeu no Clube A.';
  end if;
  select count(*) into n from auth.users where id in (v_user, v_maria);
  if n <> 2 then
    raise exception 'FALHOU: há % contas do Clube A, e não 2.', n;
  end if;
  select count(*) into n from attendance where activity_id = v_activity and status = 'pending';
  if n <> 1 then
    raise exception 'FALHOU: há % presenças pendentes do João, e não 1.', n;
  end if;
  select count(*) into n from auth.users where id = v_pedro_us;
  if n <> 0 then
    raise exception 'FALHOU: a conta do Pedro não foi apagada.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acesso_apagado;

rollback to savepoint antes_do_acesso_apagado;

-- ============================================================================
-- Officer WhatsApp sign in (0036)
-- ============================================================================

savepoint antes_do_link_da_diretoria;

reset role;
select set_config('request.jwt.claims', null, true);

delete from membership_request;

-- "José Prado", secretary of Club A, who signs in today as "secretario.jp", and
-- "João Silva", a member who already has an access with (69) 99999-0001.
do $$
declare
  v_a        uuid := current_setting('test.club_a')::uuid;
  v_jose     uuid;
  v_joao     uuid;
  v_officer  uuid := gen_random_uuid();
  v_token    text;
  v_outcome  text;
begin
  delete from club_access where club_id = v_a and role = 'secretary';

  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'José', 'Prado', true)
  returning id into v_jose;

  insert into auth.users (id, email, encrypted_password, raw_user_meta_data)
  values (
    v_officer,
    'secretario.jp@clube.invalid',
    extensions.crypt('senhaantiga', extensions.gen_salt('bf')),
    '{"senha_inicial": true}'::jsonb
  );
  insert into auth.identities (provider_id, user_id, identity_data, provider)
  values (
    v_officer::text,
    v_officer,
    jsonb_build_object('sub', v_officer::text, 'email', 'secretario.jp@clube.invalid'),
    'email'
  );
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_a, 'secretary', v_jose, v_officer);

  insert into member (club_id, first_name, last_name, active)
  values (v_a, 'João', 'Silva', true)
  returning id into v_joao;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(v_joao);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  set local role anon;
  v_outcome := redeem_access_link(v_token, '69999990001', 'senhaantiga');
  reset role;
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o primeiro acesso do João devolveu %.', v_outcome;
  end if;

  insert into platform_admin (user_id) values (current_setting('test.admin')::uuid)
  on conflict do nothing;

  perform set_config('test.officer_jose', v_jose::text, true);
  perform set_config('test.officer_user', v_officer::text, true);
  perform set_config('test.officer_joao', v_joao::text, true);
end;
$$;

-- The link the president of Club A issues for the secretary.
create function test_officer_president_link() returns text
language plpgsql
as $$
declare
  v_token text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  select token into strict v_token from issue_access_link(current_setting('test.officer_jose')::uuid);
  reset role;
  perform set_config('request.jwt.claims', null, true);
  return v_token;
end;
$$;

-- Redeems a link as `anon`.
create function test_officer_redeem(p_token text, p_whatsapp text, p_password text) returns text
language plpgsql
as $$
declare
  v_outcome text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  v_outcome := redeem_access_link(p_token, p_whatsapp, p_password);
  reset role;
  return v_outcome;
end;
$$;

-- Whether an account takes this username (or number) and this password.
create function test_officer_signs_in(p_username text, p_password text) returns boolean
language sql
as $$
  select exists (
    select 1 from auth.users
     where email = p_username || '@clube.invalid'
       and encrypted_password = extensions.crypt(p_password, encrypted_password)
  );
$$;

-- Everything a redemption may write, to compare before and after.
create function test_officer_snapshot() returns text
language sql
as $$
  select jsonb_build_object(
    'users',      (select jsonb_agg(to_jsonb(u) order by u.id) from auth.users u),
    'identities', (select jsonb_agg(to_jsonb(i) order by i.id) from auth.identities i),
    'accesses',   (select jsonb_agg(to_jsonb(a) order by a.id) from member_access a),
    'officers',   (select jsonb_agg(to_jsonb(c) order by c.id) from club_access c),
    'links',      (select jsonb_agg(to_jsonb(l) order by l.id) from access_link l)
  )::text;
$$;

-- Everything REQ-072 expects after José saves (69) 99999-0003 with a new password.
create function test_officer_assert_swapped(p_token text, p_password text) returns void
language plpgsql
as $$
declare
  v_jose uuid := current_setting('test.officer_jose')::uuid;
  v_user uuid := current_setting('test.officer_user')::uuid;
  n      int;
begin
  select count(*) into n
    from club_access c
    join auth.users u on u.id = c.auth_user_id
   where c.member_id = v_jose;
  if n <> 1 then
    raise exception 'FALHOU: o José ficou com % contas na Diretoria.', n;
  end if;

  select count(*) into n from auth.users where id = v_user and email = '69999990003@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: a conta da Diretoria não passou a usar o 69999990003.';
  end if;
  if not test_officer_signs_in('69999990003', p_password) then
    raise exception 'FALHOU: o José não entra com o número e a senha nova.';
  end if;

  select count(*) into n from auth.identities
   where user_id = v_user and provider = 'email' and identity_data ->> 'email' = '69999990003@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: a identidade da conta não foi atualizada.';
  end if;

  select count(*) into n from auth.users where id = v_user and raw_user_meta_data ->> 'senha_inicial' = 'false';
  if n <> 1 then
    raise exception 'FALHOU: a conta continua marcada com a senha inicial.';
  end if;

  select count(*) into n from member_access where member_id = v_jose;
  if n <> 0 then
    raise exception 'FALHOU: o José ganhou % acessos de associado.', n;
  end if;

  select count(*) into n from access_link
   where token_hash = encode(extensions.digest(p_token, 'sha256'), 'hex')
     and used_at is not null
     and used_whatsapp = '69999990003';
  if n <> 1 then
    raise exception 'FALHOU: o link não ficou marcado como usado com o 69999990003.';
  end if;
end;
$$;

-- Issues by the platform admin function, as this user, expecting 42501 and no link.
create function test_officer_admin_refused(p_case text, p_user text, p_member uuid) returns void
language plpgsql
as $$
declare
  v_before text := test_officer_snapshot();
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true);
    set local role authenticated;
    perform admin_issue_access_link(current_setting('test.club_a')::uuid, p_member);
    raise exception 'FALHOU: % gerou o link.', p_case;
  exception
    when insufficient_privilege then
      -- The function itself refuses; a missing grant would be another reason.
      if sqlerrm like 'permission denied%' then
        raise exception 'FALHOU: % foi recusado pelo motivo errado: %.', p_case, sqlerrm;
      end if;
  end;
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if test_officer_snapshot() is distinct from v_before then
    raise exception 'FALHOU: % recusou, mas gravou alguma coisa.', p_case;
  end if;
end;
$$;

savepoint caso_do_link_da_diretoria;

-- REQ-072: the secretary signs in today as "secretario.jp", gets the president's link and saves (69) 99999-0003 with a new password: signs in with (69) 99999-0003, 1 way to sign in
-- REQ-072: secretário salva o WhatsApp pelo link do presidente
do $$
declare
  v_token   text := test_officer_president_link();
  v_outcome text;
begin
  v_outcome := test_officer_redeem(v_token, '69999990003', 'senhanova1');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o link do secretário devolveu %, e não redeemed.', v_outcome;
  end if;
  perform test_officer_assert_swapped(v_token, 'senhanova1');
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: after that, the secretary tries to sign in with "secretario.jp": rejected, 0 sign-ins
-- REQ-072: nome de usuário antigo não entra
do $$
declare
  v_outcome text;
  n         int;
begin
  v_outcome := test_officer_redeem(test_officer_president_link(), '69999990003', 'senhanova1');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o link do secretário devolveu %, e não redeemed.', v_outcome;
  end if;

  select count(*) into n from auth.users where email = 'secretario.jp@clube.invalid';
  if n <> 0 then
    raise exception 'FALHOU: o nome de usuário antigo ainda existe em % contas.', n;
  end if;
  if test_officer_signs_in('secretario.jp', 'senhaantiga') or test_officer_signs_in('69999990003', 'senhaantiga') then
    raise exception 'FALHOU: a senha antiga ainda entra.';
  end if;
  select count(*) into n from auth.users
   where id = current_setting('test.officer_user')::uuid
     and encrypted_password = extensions.crypt('senhaantiga', encrypted_password);
  if n <> 0 then
    raise exception 'FALHOU: a conta da Diretoria ficou com a senha antiga.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: the secretary with no WhatsApp saved yet signs in with "secretario.jp": gets in, 1 accepted sign in
-- REQ-072: link gerado e não usado mantém o nome de usuário
do $$
declare
  n int;
begin
  perform test_officer_president_link();

  if not test_officer_signs_in('secretario.jp', 'senhaantiga') then
    raise exception 'FALHOU: gerar o link derrubou o nome de usuário.';
  end if;
  select count(*) into n
    from club_access c
    join auth.users u on u.id = c.auth_user_id
   where c.member_id = current_setting('test.officer_jose')::uuid
     and u.email = 'secretario.jp@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: a conta da Diretoria mudou sem o link ser usado.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: the platform admin generates the secretary's link: 1 active link, and redeeming it swaps the account
-- REQ-072: administrador gera o link do dirigente
do $$
declare
  v_a       uuid := current_setting('test.club_a')::uuid;
  v_jose    uuid := current_setting('test.officer_jose')::uuid;
  v_admin   uuid := current_setting('test.admin')::uuid;
  v_issued  record;
  v_outcome text;
  n         int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin)::text, true);
  set local role authenticated;
  select * into strict v_issued from admin_issue_access_link(v_a, v_jose);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if v_issued.token is null or v_issued.club_id is distinct from v_a or v_issued.member_id is distinct from v_jose then
    raise exception 'FALHOU: o link do administrador voltou sem token ou para outra pessoa.';
  end if;
  select count(*) into n from access_link
   where member_id = v_jose and used_at is null and revoked_at is null;
  if n <> 1 then
    raise exception 'FALHOU: o José ficou com % links ativos.', n;
  end if;
  select count(*) into n from access_link
   where id = v_issued.id
     and club_id = v_a
     and created_by = v_admin
     and token_hash = encode(extensions.digest(v_issued.token, 'sha256'), 'hex');
  if n <> 1 then
    raise exception 'FALHOU: o link não ficou gravado pelo administrador, com o resumo do token.';
  end if;

  v_outcome := test_officer_redeem(v_issued.token, '69999990003', 'senhanova1');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o link do administrador devolveu %, e não redeemed.', v_outcome;
  end if;
  perform test_officer_assert_swapped(v_issued.token, 'senhanova1');
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: the secretary saves João's (69) 99999-0001 on the board link: number in use, nothing written
-- REQ-072: número de outro Acesso recusado no link da Diretoria
do $$
declare
  v_token   text := test_officer_president_link();
  v_before  text := test_officer_snapshot();
  v_outcome text;
begin
  v_outcome := test_officer_redeem(v_token, '69999990001', 'senhanova1');
  if v_outcome is distinct from 'whatsapp_in_use' then
    raise exception 'FALHOU: o número do João devolveu %, e não whatsapp_in_use.', v_outcome;
  end if;
  if test_officer_snapshot() is distinct from v_before then
    raise exception 'FALHOU: a recusa do número gravou alguma coisa.';
  end if;
  if not test_officer_signs_in('secretario.jp', 'senhaantiga') then
    raise exception 'FALHOU: depois da recusa, o nome de usuário deixou de entrar.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: the board member who already signs in with the WhatsApp uses a link with the same number and a new password: same account
-- REQ-072: próprio número da Diretoria não conta como em uso
do $$
declare
  v_user    uuid := current_setting('test.officer_user')::uuid;
  v_outcome text;
  n         int;
begin
  v_outcome := test_officer_redeem(test_officer_president_link(), '69999990003', 'senhanova1');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o primeiro link do secretário devolveu %.', v_outcome;
  end if;

  v_outcome := test_officer_redeem(test_officer_president_link(), '69999990003', 'outrasenha2');
  if v_outcome is distinct from 'redeemed' then
    raise exception 'FALHOU: o próprio número devolveu %, e não redeemed.', v_outcome;
  end if;

  select count(*) into n from auth.users where email = '69999990003@clube.invalid' and id = v_user;
  if n <> 1 then
    raise exception 'FALHOU: a senha nova não ficou na mesma conta da Diretoria.';
  end if;
  if not test_officer_signs_in('69999990003', 'outrasenha2') then
    raise exception 'FALHOU: o José não entra com a senha nova.';
  end if;
  if test_officer_signs_in('69999990003', 'senhanova1') then
    raise exception 'FALHOU: a senha anterior ainda entra.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: permission: the president, who is not the platform admin, calls the admin function: 42501, 0 links
-- não administrador não gera pelo admin
do $$
begin
  perform test_officer_admin_refused(
    'o presidente', current_setting('test.user_a'), current_setting('test.officer_jose')::uuid
  );
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: permission: anonymous calls the admin function: no execute
-- anônimo não gera pelo admin
do $$
declare
  v_before text := test_officer_snapshot();
begin
  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform admin_issue_access_link(
      current_setting('test.club_a')::uuid, current_setting('test.officer_jose')::uuid
    );
    raise exception 'FALHOU: o anônimo gerou o link pelo administrador.';
  exception
    when insufficient_privilege then
      if sqlerrm not like 'permission denied%' then
        raise exception 'FALHOU: o anônimo executou a função: %.', sqlerrm;
      end if;
  end;
  reset role;

  if test_officer_snapshot() is distinct from v_before then
    raise exception 'FALHOU: o anônimo gravou alguma coisa.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

savepoint caso_do_link_da_diretoria;

-- REQ-072: permission: the platform admin asks for someone outside the board of the club: 42501, 0 links
-- administrador só gera para a Diretoria do clube
do $$
begin
  perform test_officer_admin_refused(
    'o pedido para um associado comum', current_setting('test.admin'), current_setting('test.officer_joao')::uuid
  );
  perform test_officer_admin_refused(
    'o pedido para o presidente de outro clube', current_setting('test.admin'), current_setting('test.mem_b')::uuid
  );
end;
$$;

reset role;
rollback to savepoint caso_do_link_da_diretoria;

rollback to savepoint antes_do_link_da_diretoria;

-- ============================================================================
-- Who sees the WhatsApp of a member
-- ============================================================================

savepoint antes_da_visibilidade_do_whatsapp;

reset role;
select set_config('request.jwt.claims', null, true);

-- Two clubs of their own: "João" (69) 99999-0001 and "Maria" (69) 99999-0021 in
-- Club A, with the board of each club.
do $$
declare
  v_a       uuid;
  v_b       uuid;
  v_joao    uuid;
  v_maria   uuid;
  v_board_a uuid;
  v_board_b uuid;
  v_type    uuid;
  v_activity uuid;
  v_joao_user    uuid := gen_random_uuid();
  v_maria_user   uuid := gen_random_uuid();
  v_board_a_user uuid := gen_random_uuid();
  v_board_b_user uuid := gen_random_uuid();
begin
  delete from member_access where whatsapp in ('69999990001', '69999990021');
  delete from auth.users where email in ('69999990001@clube.invalid', '69999990021@clube.invalid');

  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'test.wa_club_a', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '66555444000101', 'Rua Um, 1',
    'Rosa Dias', '69999990031', 'Caio Nunes', '69999990032', 'test-wa-club-a'
  ) returning id into v_a;

  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'test.wa_club_b', 'Vila Exemplo', 'RO', 'A', 'LD-4', '66555444000202', 'Rua Dois, 2',
    'Lia Moura', '69999990033', 'Davi Rocha', '69999990034', 'test-wa-club-b'
  ) returning id into v_b;

  insert into member (club_id, first_name, last_name) values (v_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_a, 'Maria', 'Souza') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_a, 'Rosa', 'Dias') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_b, 'Lia', 'Moura') returning id into v_board_b;

  insert into auth.users (id, email) values
    (v_joao_user,    '69999990001@clube.invalid'),
    (v_maria_user,   '69999990021@clube.invalid'),
    (v_board_a_user, 'diretoria.wa.a@exemplo.test'),
    (v_board_b_user, 'diretoria.wa.b@exemplo.test');

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_a, v_joao,  v_joao_user,  '69999990001'),
    (v_a, v_maria, v_maria_user, '69999990021');

  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_a, 'president', v_board_a, v_board_a_user),
    (v_b, 'president', v_board_b, v_board_b_user);

  -- João has points, so that he shows up on the public ranking.
  select id into strict v_type from activity_type where club_id = v_a and archived_at is null limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_a, v_type, 'Campanha do João', current_date, 120)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id) values (v_a, v_activity, v_joao);

  perform set_config('test.wa_joao', v_joao::text, true);
  perform set_config('test.wa_maria', v_maria::text, true);
  perform set_config('test.wa_maria_user', v_maria_user::text, true);
  perform set_config('test.wa_board_a', v_board_a_user::text, true);
  perform set_config('test.wa_board_b', v_board_b_user::text, true);
end;
$$;

-- Signs the transaction in as this account.
create function test_wa_session(p_user uuid) returns void
language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true);
end;
$$;

savepoint caso_do_whatsapp;

-- REQ-041: permission: anonymous reads member_access: refused
do $$
begin
  perform set_config('request.jwt.claims', null, true);
  begin
    set local role anon;
    perform whatsapp from member_access;
    raise exception 'FALHOU: o anônimo leu member_access.';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: no function open to anonymous returns a WhatsApp column
do $$
declare
  v_leaks text;
  n       int;
begin
  -- Positive control: the search does find an output column named after WhatsApp.
  select count(*) into n
    from pg_proc p
    cross join lateral unnest(p.proargnames, p.proargmodes) as arg(name, mode)
   where p.pronamespace = 'public'::regnamespace
     and p.proname = 'my_member_access'
     and arg.mode in ('o', 't')
     and arg.name ilike '%whatsapp%';
  if n <> 1 then
    raise exception 'FALHOU: a busca por colunas de saída não achou o WhatsApp de my_member_access.';
  end if;

  select string_agg(distinct p.proname, ', ') into v_leaks
    from pg_proc p
    cross join lateral unnest(p.proargnames, p.proargmodes) as arg(name, mode)
   where p.pronamespace = 'public'::regnamespace
     and has_function_privilege('anon', p.oid, 'execute')
     and arg.mode in ('o', 't')
     and arg.name ilike '%whatsapp%';
  if v_leaks is not null then
    raise exception 'FALHOU: funções abertas ao anônimo devolvem WhatsApp: %.', v_leaks;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041 C1: Maria, a member of the same club, opens the ranking and the statement of João by the club link: 0 WhatsApp
do $$
declare
  v_joao      uuid := current_setting('test.wa_joao')::uuid;
  v_ranking   text;
  v_statement text;
begin
  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  select jsonb_agg(to_jsonb(r))::text into v_ranking from public_ranking('test-wa-club-a') r;
  select jsonb_agg(to_jsonb(r))::text into v_statement
    from public_statement_header('test-wa-club-a', lions_year(current_date), v_joao) r;
  reset role;

  -- Positive control: João is in both answers.
  if v_ranking is null or position(v_joao::text in v_ranking) = 0 then
    raise exception 'FALHOU: o João não apareceu no ranking público.';
  end if;
  if v_statement is null or position(v_joao::text in v_statement) = 0 then
    raise exception 'FALHOU: o extrato público do João veio vazio.';
  end if;

  if position('69999990001' in v_ranking) > 0 then
    raise exception 'FALHOU: o ranking público mostra o WhatsApp do João.';
  end if;
  if position('69999990001' in v_statement) > 0 then
    raise exception 'FALHOU: o extrato público mostra o WhatsApp do João.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: Maria, signed in, asks the API for the access of João: 0 rows; her own access only
do $$
declare
  v_joao uuid := current_setting('test.wa_joao')::uuid;
  n      int;
  v_rows text;
begin
  perform test_wa_session(current_setting('test.wa_maria_user')::uuid);
  set local role authenticated;
  select count(*) into n from member_access where member_id = v_joao;
  if n <> 0 then
    raise exception 'FALHOU: a Maria leu % acessos do João.', n;
  end if;
  select string_agg(format('%s=%s', member_id, whatsapp), ',') into v_rows from my_member_access();
  reset role;

  if v_rows is distinct from format('%s=%s', current_setting('test.wa_maria'), '69999990021') then
    raise exception 'FALHOU: o acesso próprio da Maria devolveu %.', v_rows;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041 C2: the board of the club of João opens his record: 1 WhatsApp, (69) 99999-0001
do $$
declare
  v_rows text;
begin
  perform test_wa_session(current_setting('test.wa_board_a')::uuid);
  set local role authenticated;
  select string_agg(whatsapp, ',') into v_rows
    from member_access where member_id = current_setting('test.wa_joao')::uuid;
  reset role;

  if v_rows is distinct from '69999990001' then
    raise exception 'FALHOU: a Diretoria do clube do João viu %.', v_rows;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041 C3: the board of another club looks for João: 0 WhatsApp
do $$
declare
  n int;
begin
  perform test_wa_session(current_setting('test.wa_board_b')::uuid);
  set local role authenticated;
  select count(*) into n from member_access where member_id = current_setting('test.wa_joao')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria de outro clube viu % acessos do João.', n;
  end if;
  select count(*) into n from member_access;
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria de outro clube viu % acessos.', n;
  end if;
  reset role;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

-- REQ-041 (exception): the WhatsApp of the board of the year is seen by the members of the same club (REQ-087),
-- only through club_board_contacts(); never on the public ranking or statement, never the WhatsApp of a member.

-- Gives the presidents of both clubs a login by WhatsApp. Each case calls it inside its own savepoint.
create function test_wa_board_whatsapp() returns void
language plpgsql as $$
begin
  update auth.users set email = '69999990031@clube.invalid' where id = current_setting('test.wa_board_a')::uuid;
  update auth.users set email = '69999990033@clube.invalid' where id = current_setting('test.wa_board_b')::uuid;
end;
$$;

savepoint caso_do_whatsapp;

-- REQ-041: Maria reads the WhatsApp of the president of her club
do $$
declare
  v_president uuid;
  v_rows      text[];
begin
  perform test_wa_board_whatsapp();
  select member_id into strict v_president
    from club_access where auth_user_id = current_setting('test.wa_board_a')::uuid;

  perform test_wa_session(current_setting('test.wa_maria_user')::uuid);
  set local role authenticated;
  select array_agg(member_id::text || '|' || role || '|' || whatsapp) into v_rows from club_board_contacts();
  reset role;

  if v_rows is distinct from array[v_president::text || '|president|69999990031'] then
    raise exception 'FALHOU: a Maria recebeu % em vez de só o presidente do clube dela.', v_rows;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: club_board_contacts never gives the WhatsApp of a member
do $$
declare
  v_total int;
  v_joao  int;
  v_maria int;
begin
  perform test_wa_board_whatsapp();

  perform test_wa_session(current_setting('test.wa_maria_user')::uuid);
  set local role authenticated;
  select count(*),
         count(*) filter (where member_id = current_setting('test.wa_joao')::uuid or whatsapp = '69999990001'),
         count(*) filter (where whatsapp = '69999990021')
    into v_total, v_joao, v_maria
    from club_board_contacts();
  reset role;

  -- Positive control: the list is not empty.
  if v_total = 0 then
    raise exception 'FALHOU: a lista da Diretoria veio vazia para a Maria.';
  end if;
  if v_joao <> 0 then
    raise exception 'FALHOU: a lista da Diretoria trouxe % linhas do João.', v_joao;
  end if;
  if v_maria <> 0 then
    raise exception 'FALHOU: a lista da Diretoria trouxe % linhas com o WhatsApp da Maria.', v_maria;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: a member of club B does not get the president of club A
do $$
declare
  v_club_b      uuid;
  v_davi        uuid;
  v_davi_user   uuid := gen_random_uuid();
  v_president_a uuid;
  v_president_b uuid;
  v_leaks       int;
  v_rows        text[];
begin
  perform test_wa_board_whatsapp();
  select id into strict v_club_b from club where slug = 'test-wa-club-b';
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Davi', 'Rocha') returning id into v_davi;
  insert into auth.users (id, email) values (v_davi_user, '69999990041@clube.invalid');
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_b, v_davi, v_davi_user, '69999990041');
  select member_id into strict v_president_a
    from club_access where auth_user_id = current_setting('test.wa_board_a')::uuid;
  select member_id into strict v_president_b
    from club_access where auth_user_id = current_setting('test.wa_board_b')::uuid;

  perform test_wa_session(v_davi_user);
  set local role authenticated;
  select count(*) into v_leaks
    from club_board_contacts()
   where member_id = v_president_a or whatsapp = '69999990031';
  select array_agg(member_id::text || '|' || whatsapp) into v_rows from club_board_contacts();
  reset role;

  if v_leaks <> 0 then
    raise exception 'FALHOU: um associado do Clube B recebeu % linhas do presidente do Clube A.', v_leaks;
  end if;
  if v_rows is distinct from array[v_president_b::text || '|69999990033'] then
    raise exception 'FALHOU: um associado do Clube B recebeu % em vez de só o presidente do Clube B.', v_rows;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: public ranking and statement without the WhatsApp of the board
do $$
declare
  v_joao      uuid := current_setting('test.wa_joao')::uuid;
  v_president uuid;
  v_ranking   text;
  v_statement text;
begin
  perform test_wa_board_whatsapp();
  select member_id into strict v_president
    from club_access where auth_user_id = current_setting('test.wa_board_a')::uuid;

  perform set_config('request.jwt.claims', null, true);
  set local role anon;
  select jsonb_agg(to_jsonb(r))::text into v_ranking from public_ranking('test-wa-club-a') r;
  select coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb)::text into v_statement
    from public_statement_header('test-wa-club-a', lions_year(current_date), v_president) r;
  reset role;

  -- Positive control: João is on the ranking.
  if v_ranking is null or position(v_joao::text in v_ranking) = 0 then
    raise exception 'FALHOU: o João não apareceu no ranking público.';
  end if;
  if position('69999990031' in v_ranking) > 0 or position('69999990001' in v_ranking) > 0 then
    raise exception 'FALHOU: o ranking público mostra um WhatsApp.';
  end if;
  if position('69999990031' in v_statement) > 0 or position('69999990001' in v_statement) > 0 then
    raise exception 'FALHOU: o extrato público do presidente mostra um WhatsApp.';
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: a member does not read the club row with the board WhatsApp
do $$
declare
  n int;
begin
  perform test_wa_board_whatsapp();

  -- Positive control: the row with the WhatsApp of the president exists.
  select count(*) into n from club where slug = 'test-wa-club-a' and president_whatsapp = '69999990031';
  if n <> 1 then
    raise exception 'FALHOU: a massa não tem o clube com o WhatsApp do presidente.';
  end if;

  perform test_wa_session(current_setting('test.wa_maria_user')::uuid);
  set local role authenticated;
  select count(*) into n from club;
  reset role;

  if n <> 0 then
    raise exception 'FALHOU: a Maria leu % linhas de clube.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

savepoint caso_do_whatsapp;

-- REQ-041: anonymous does not execute club_board_contacts
do $$
begin
  perform test_wa_board_whatsapp();
  perform set_config('request.jwt.claims', null, true);

  if has_function_privilege('anon', 'club_board_contacts()', 'execute') then
    raise exception 'FALHOU: o anônimo tem permissão de executar club_board_contacts().';
  end if;

  begin
    set local role anon;
    perform club_board_contacts();
    raise exception 'FALHOU: o anônimo executou club_board_contacts().';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end;
$$;

reset role;
rollback to savepoint caso_do_whatsapp;

rollback to savepoint antes_da_visibilidade_do_whatsapp;

-- ============================================================================
-- Club time zone
-- ============================================================================

savepoint antes_do_horario_do_clube;

reset role;
select set_config('request.jwt.claims', null, true);

-- Inserts a club of this group, with no session, and returns its id.
create function test_tz_club(p_slug text, p_cnpj text, p_state text, p_city_ibge_code text) returns uuid
language sql as $$
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug, city_ibge_code
  ) values (
    replace(p_slug, '-', '_'), 'Cidade Exemplo', p_state, 'A', 'LD-4', p_cnpj, 'Rua Um, 1',
    'Rosa Dias', '69999990041', 'Caio Nunes', '69999990042', p_slug, p_city_ibge_code
  ) returning id;
$$;

savepoint caso_de_rondonia;

-- REQ-073: a club of Rondônia with no city counts the time of Rondônia
do $$
declare
  v_club uuid := test_tz_club('test-tz-ro', '55444333000101', 'RO', null);
  v_zone text;
begin
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Porto_Velho' then
    raise exception 'FALHOU: o clube ficou com o fuso %, e não America/Porto_Velho.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_de_rondonia;

savepoint caso_de_sao_paulo;

-- REQ-073: a club of São Paulo counts the time of Brasília
do $$
declare
  v_club uuid := test_tz_club('test-tz-sp', '55444333000102', 'SP', null);
  v_zone text;
begin
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Sao_Paulo' then
    raise exception 'FALHOU: o clube ficou com o fuso %, e não America/Sao_Paulo.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_de_sao_paulo;

savepoint caso_do_acre;

-- REQ-073: a club of Acre counts the time of Acre
do $$
declare
  v_club uuid := test_tz_club('test-tz-ac', '55444333000103', 'AC', null);
  v_zone text;
begin
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Rio_Branco' then
    raise exception 'FALHOU: o clube ficou com o fuso %, e não America/Rio_Branco.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_acre;

savepoint caso_de_noronha;

-- REQ-073: a club of Fernando de Noronha (PE) counts the time of the island
do $$
declare
  v_club uuid := test_tz_club('test-tz-noronha', '55444333000104', 'PE', '2605459');
  v_zone text;
begin
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Noronha' then
    raise exception 'FALHOU: o clube ficou com o fuso %, e não America/Noronha.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_de_noronha;

savepoint caso_da_cidade_vence_a_uf;

-- REQ-073: a club with state SP and the city Ji-Paraná: the city wins
do $$
declare
  v_club uuid := test_tz_club('test-tz-city', '55444333000105', 'SP', '1100122');
  v_zone text;
begin
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Porto_Velho' then
    raise exception 'FALHOU: o clube ficou com o fuso %, e não America/Porto_Velho.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_cidade_vence_a_uf;

savepoint caso_da_troca_de_uf;

-- REQ-073: a club of São Paulo with no city moves to Mato Grosso: the time follows
do $$
declare
  v_club uuid := test_tz_club('test-tz-move', '55444333000106', 'SP', null);
  v_zone text;
begin
  update club set state = 'MT' where id = v_club;
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Cuiaba' then
    raise exception 'FALHOU: depois da troca para MT o fuso ficou %.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_troca_de_uf;

savepoint caso_da_diretoria_nao_escolhe_o_fuso;

-- REQ-073: permission: the board of a club of São Paulo writes the time of Acre: the time does not change
do $$
declare
  v_club   uuid := test_tz_club('test-tz-board', '55444333000107', 'SP', null);
  v_member uuid;
  v_user   uuid := gen_random_uuid();
  v_zone   text;
  n        int;
begin
  insert into member (club_id, first_name, last_name) values (v_club, 'Rosa', 'Dias') returning id into v_member;
  insert into auth.users (id, email) values (v_user, 'diretoria.tz@exemplo.test');
  insert into club_access (club_id, role, member_id, auth_user_id) values (v_club, 'president', v_member, v_user);

  perform set_config('request.jwt.claims', json_build_object('sub', v_user)::text, true);
  set local role authenticated;
  update club set time_zone = 'America/Rio_Branco' where id = v_club;
  get diagnostics n = row_count;
  reset role;

  -- Positive control: the board did reach the row of its club.
  if n <> 1 then
    raise exception 'FALHOU: a Diretoria alterou % linhas do próprio clube.', n;
  end if;
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Sao_Paulo' then
    raise exception 'FALHOU: a Diretoria escolheu o fuso %.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_da_diretoria_nao_escolhe_o_fuso;

savepoint caso_do_fuso_fora_da_lista;

-- REQ-073: a time zone outside the list, written with no session, is overwritten
do $$
declare
  v_club uuid := test_tz_club('test-tz-unknown', '55444333000108', 'SP', null);
  v_zone text;
begin
  update club set time_zone = 'Europe/Lisbon' where id = v_club;
  select time_zone into strict v_zone from club where id = v_club;
  if v_zone is distinct from 'America/Sao_Paulo' then
    raise exception 'FALHOU: o fuso fora da lista ficou %.', v_zone;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_do_fuso_fora_da_lista;

savepoint caso_das_funcoes_fechadas;

-- REQ-073: permission: neither anonymous nor a signed-in account runs the time zone functions
do $$
declare
  v_role     text;
  v_function text;
begin
  foreach v_role in array array['anon', 'authenticated'] loop
    foreach v_function in array array['club_time_zone_of(text, text)', 'set_club_time_zone()'] loop
      if has_function_privilege(v_role, v_function, 'execute') then
        raise exception 'FALHOU: o papel % executa %.', v_role, v_function;
      end if;
    end loop;
  end loop;
end;
$$;

reset role;
rollback to savepoint caso_das_funcoes_fechadas;

rollback to savepoint antes_do_horario_do_clube;

-- ============================================================================
-- Activity end date
-- ============================================================================

savepoint antes_da_data_de_fim;

reset role;
select set_config('request.jwt.claims', null, true);

-- Own data of this group: one club, its president and the first default activity type.
do $$
declare
  v_club   uuid;
  v_member uuid;
  v_type   uuid;
  v_user   uuid := gen_random_uuid();
begin
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'test.end_date_club', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '44333222000101', 'Rua Um, 1',
    'Rosa Dias', '69999990051', 'Caio Nunes', '69999990052', 'test-end-date'
  ) returning id into v_club;

  insert into member (club_id, first_name, last_name) values (v_club, 'Rosa', 'Dias') returning id into v_member;
  insert into auth.users (id, email) values (v_user, 'diretoria.ed@exemplo.test');
  insert into club_access (club_id, role, member_id, auth_user_id) values (v_club, 'president', v_member, v_user);
  select id into strict v_type from activity_type where club_id = v_club and archived_at is null limit 1;

  perform set_config('test.ed_club', v_club::text, true);
  perform set_config('test.ed_type', v_type::text, true);
  perform set_config('test.ed_board', v_user::text, true);
end;
$$;

savepoint caso_sem_data_de_fim;

-- REQ-051: a meeting of 05/08 inserted without end_date is saved with end_date = date (1 day)
do $$
declare
  v_activity uuid;
  v_end      date;
begin
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.ed_club')::uuid, current_setting('test.ed_type')::uuid, 'Reunião de agosto',
          date '2026-08-05', 10)
  returning id into v_activity;

  select end_date into strict v_end from activity where id = v_activity;
  if v_end is distinct from date '2026-08-05' then
    raise exception 'FALHOU: a reunião sem data de fim ficou com o fim em %.', v_end;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_sem_data_de_fim;

savepoint caso_campanha_de_tres_dias;

-- REQ-051: a campaign from 20/12 to 22/12 inserted by the board is saved as 1 activity
do $$
declare
  v_club uuid := current_setting('test.ed_club')::uuid;
  n      int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ed_board'))::text, true);
  set local role authenticated;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, current_setting('test.ed_type')::uuid, 'Campanha de dezembro', date '2026-12-20',
          date '2026-12-22', 10);
  reset role;

  select count(*) into n from activity
   where club_id = v_club and name = 'Campanha de dezembro'
     and date = date '2026-12-20' and end_date = date '2026-12-22';
  if n <> 1 then
    raise exception 'FALHOU: a campanha de 20/12 a 22/12 ficou salva % vezes.', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_campanha_de_tres_dias;

savepoint caso_inicio_igual_ao_fim;

-- REQ-051: a meeting with start and end on 05/08 is saved as 1 activity
do $$
declare
  v_club uuid := current_setting('test.ed_club')::uuid;
  n      int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, current_setting('test.ed_type')::uuid, 'Reunião de um dia', date '2026-08-05',
          date '2026-08-05', 10);

  select count(*) into n from activity
   where club_id = v_club and name = 'Reunião de um dia'
     and date = date '2026-08-05' and end_date = date '2026-08-05';
  if n <> 1 then
    raise exception 'FALHOU: a reunião com início e fim em 05/08 ficou salva % vezes.', n;
  end if;
end;
$$;

reset role;
rollback to savepoint caso_inicio_igual_ao_fim;

savepoint caso_fim_antes_do_inicio;

-- REQ-051: start 22/12 and end 20/12 inserted by the board: refused, 0 activities saved
do $$
declare
  v_club uuid := current_setting('test.ed_club')::uuid;
  n      int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ed_board'))::text, true);
  begin
    set local role authenticated;
    insert into activity (club_id, activity_type_id, name, date, end_date, points)
    values (v_club, current_setting('test.ed_type')::uuid, 'Campanha invertida', date '2026-12-22',
            date '2026-12-20', 10);
    raise exception 'FALHOU: o banco aceitou a data de fim antes da data de início.';
  exception
    when check_violation then null;
  end;
  reset role;

  select count(*) into n from activity where club_id = v_club and name = 'Campanha invertida';
  if n <> 0 then
    raise exception 'FALHOU: ficaram % eventos com a data de fim antes do início.', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_fim_antes_do_inicio;

savepoint caso_alteracao_com_fim_antes_do_inicio;

-- REQ-051: an activity from 20/12 to 22/12 changed to end on 19/12: refused, the end stays 22/12
do $$
declare
  v_activity uuid;
  v_end      date;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ed_board'))::text, true);
  set local role authenticated;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ed_club')::uuid, current_setting('test.ed_type')::uuid, 'Campanha alterada',
          date '2026-12-20', date '2026-12-22', 10)
  returning id into v_activity;
  begin
    update activity set end_date = date '2026-12-19' where id = v_activity;
    raise exception 'FALHOU: o banco aceitou alterar a data de fim para antes do início.';
  exception
    when check_violation then null;
  end;
  reset role;

  select end_date into strict v_end from activity where id = v_activity;
  if v_end is distinct from date '2026-12-22' then
    raise exception 'FALHOU: depois da recusa a data de fim ficou %.', v_end;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_alteracao_com_fim_antes_do_inicio;

savepoint caso_coluna_e_funcao_fechada;

-- REQ-051: the end_date column takes no nulls, and neither anonymous nor a signed-in account runs its trigger function
do $$
declare
  v_nullable text;
  v_role     text;
begin
  select is_nullable into v_nullable
    from information_schema.columns
   where table_schema = 'public' and table_name = 'activity' and column_name = 'end_date';
  if v_nullable is distinct from 'NO' then
    raise exception 'FALHOU: a coluna end_date não existe ou aceita nulo (%).', v_nullable;
  end if;

  foreach v_role in array array['anon', 'authenticated'] loop
    if has_function_privilege(v_role, 'fill_activity_end_date()', 'execute') then
      raise exception 'FALHOU: o papel % executa fill_activity_end_date().', v_role;
    end if;
  end loop;
end;
$$;

reset role;
rollback to savepoint caso_coluna_e_funcao_fechada;

rollback to savepoint antes_da_data_de_fim;

savepoint antes_da_data_travada;

reset role;
select set_config('request.jwt.claims', null, true);

-- Own data of this group: one club, its president and the first default activity type.
do $$
declare
  v_club   uuid;
  v_member uuid;
  v_type   uuid;
  v_user   uuid := gen_random_uuid();
begin
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
  ) values (
    'test.dates_locked_club', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '33222111000101', 'Rua Um, 1',
    'Lia Rocha', '69999990061', 'Davi Melo', '69999990062', 'test-dates-locked'
  ) returning id into v_club;

  insert into member (club_id, first_name, last_name) values (v_club, 'Lia', 'Rocha') returning id into v_member;
  insert into auth.users (id, email) values (v_user, 'diretoria.dl@exemplo.test');
  insert into club_access (club_id, role, member_id, auth_user_id) values (v_club, 'president', v_member, v_user);
  select id into strict v_type from activity_type where club_id = v_club and archived_at is null limit 1;

  perform set_config('test.dl_club', v_club::text, true);
  perform set_config('test.dl_type', v_type::text, true);
  perform set_config('test.dl_board', v_user::text, true);
end;
$$;

-- The meeting of 05/08 with 20 attendances, shared by the cases below.
do $$
declare
  v_club     uuid := current_setting('test.dl_club')::uuid;
  v_activity uuid;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, current_setting('test.dl_type')::uuid, 'Reunião com presenças', date '2026-08-05',
          date '2026-08-05', 10)
  returning id into v_activity;

  with present as (
    insert into member (club_id, first_name, last_name)
    select v_club, 'Presente', 'Número ' || i from generate_series(1, 20) as i
    returning id
  )
  insert into attendance (club_id, activity_id, member_id)
  select v_club, v_activity, id from present;

  perform set_config('test.dl_activity', v_activity::text, true);
end;
$$;

savepoint caso_com_vinte_presencas;

-- REQ-075: meeting of 05/08 with 20 attendances changed to 06/08: refused, 0 changes
do $$
declare
  v_activity uuid := current_setting('test.dl_activity')::uuid;
  v_date     date;
  v_end      date;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dl_board'))::text, true);
  begin
    set local role authenticated;
    update activity set date = date '2026-08-06', end_date = date '2026-08-06' where id = v_activity;
    raise exception 'FALHOU: o banco mudou a data de um evento com 20 presenças.';
  exception
    when check_violation then null;
  end;
  reset role;

  select date, end_date into strict v_date, v_end from activity where id = v_activity;
  if v_date <> date '2026-08-05' or v_end <> date '2026-08-05' then
    raise exception 'FALHOU: depois da recusa o evento ficou de % a %.', v_date, v_end;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_com_vinte_presencas;

savepoint caso_so_a_data_de_fim;

-- REQ-075: with attendance, changing only the end date to 06/08: refused
do $$
declare
  v_activity uuid := current_setting('test.dl_activity')::uuid;
  v_date     date;
  v_end      date;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dl_board'))::text, true);
  begin
    set local role authenticated;
    update activity set end_date = date '2026-08-06' where id = v_activity;
    raise exception 'FALHOU: o banco mudou a data de fim de um evento com presenças.';
  exception
    when check_violation then null;
  end;
  reset role;

  select date, end_date into strict v_date, v_end from activity where id = v_activity;
  if v_date <> date '2026-08-05' or v_end <> date '2026-08-05' then
    raise exception 'FALHOU: depois da recusa o evento ficou de % a %.', v_date, v_end;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_so_a_data_de_fim;

savepoint caso_mesmas_datas_com_presencas;

-- REQ-075: with attendance, resending the same dates with a new name is saved
do $$
declare
  v_activity uuid := current_setting('test.dl_activity')::uuid;
  n          int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dl_board'))::text, true);
  set local role authenticated;
  update activity set date = date '2026-08-05', end_date = date '2026-08-05', name = 'Reunião festiva'
   where id = v_activity;
  reset role;

  select count(*) into n from activity
   where id = v_activity and name = 'Reunião festiva' and date = date '2026-08-05' and end_date = date '2026-08-05';
  if n <> 1 then
    raise exception 'FALHOU: o nome do evento com presenças não mudou com as mesmas datas.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_mesmas_datas_com_presencas;

savepoint caso_sem_presencas;

-- REQ-075: meeting of 05/08 with 0 attendances changed to 06/08: 1 activity saved on 06/08
do $$
declare
  v_activity uuid;
  n          int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dl_board'))::text, true);
  set local role authenticated;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dl_club')::uuid, current_setting('test.dl_type')::uuid, 'Reunião sem presenças',
          date '2026-08-05', date '2026-08-05', 10)
  returning id into v_activity;
  update activity set date = date '2026-08-06', end_date = date '2026-08-06' where id = v_activity;
  reset role;

  select count(*) into n from activity
   where id = v_activity and date = date '2026-08-06' and end_date = date '2026-08-06';
  if n <> 1 then
    raise exception 'FALHOU: o evento sem presenças não mudou para 06/08.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_presencas;

savepoint caso_funcao_fechada;

-- REQ-075: neither anonymous nor a signed-in account runs the lock trigger function
do $$
declare
  v_role text;
begin
  foreach v_role in array array['anon', 'authenticated'] loop
    if has_function_privilege(v_role, 'assert_activity_dates_unlocked()', 'execute') then
      raise exception 'FALHOU: o papel % executa assert_activity_dates_unlocked().', v_role;
    end if;
  end loop;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_funcao_fechada;

rollback to savepoint antes_da_data_travada;

savepoint antes_da_enquete_do_evento;

reset role;
select set_config('request.jwt.claims', null, true);

-- Own data of this group: two clubs with their presidents, one account without club and, in club A, one dinner
-- with a poll plus one activity without a poll.
do $$
declare
  v_club     uuid;
  v_member   uuid;
  v_type     uuid;
  v_user     uuid;
  v_activity uuid;
  v_poll     uuid;
  v_key      text;
begin
  foreach v_key in array array['a', 'b'] loop
    v_user := gen_random_uuid();
    insert into club (
      name, city, state, division, district, cnpj, address,
      president_name, president_whatsapp, secretary_name, secretary_whatsapp, slug
    ) values (
      'test.poll_club_' || v_key, 'Cidade Exemplo', 'RO', 'A', 'LD-4',
      case v_key when 'a' then '33222111000201' else '33222111000202' end, 'Rua Um, 1',
      'Lia Rocha', case v_key when 'a' then '69999990071' else '69999990073' end,
      'Davi Melo', case v_key when 'a' then '69999990072' else '69999990074' end, 'test-poll-' || v_key
    ) returning id into v_club;

    insert into member (club_id, first_name, last_name) values (v_club, 'Lia', 'Rocha') returning id into v_member;
    insert into auth.users (id, email) values (v_user, 'diretoria.ap.' || v_key || '@exemplo.test');
    insert into club_access (club_id, role, member_id, auth_user_id) values (v_club, 'president', v_member, v_user);
    select id into strict v_type from activity_type where club_id = v_club and archived_at is null limit 1;

    perform set_config('test.ap_club_' || v_key, v_club::text, true);
    perform set_config('test.ap_type_' || v_key, v_type::text, true);
    perform set_config('test.ap_board_' || v_key, v_user::text, true);
  end loop;

  v_user := gen_random_uuid();
  insert into auth.users (id, email) values (v_user, 'sem.clube.ap@exemplo.test');
  perform set_config('test.ap_outsider', v_user::text, true);

  v_club := current_setting('test.ap_club_a')::uuid;
  v_type := current_setting('test.ap_type_a')::uuid;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, v_type, 'Jantar com enquete', date '2026-12-20', date '2026-12-20', 10)
  returning id into v_activity;
  insert into activity_poll (club_id, activity_id, deadline, updated_at)
  values (v_club, v_activity, timestamptz '2026-12-19 18:00 America/Porto_Velho', timestamptz '2026-01-01 00:00+00')
  returning id into v_poll;
  perform set_config('test.ap_activity', v_activity::text, true);
  perform set_config('test.ap_poll', v_poll::text, true);

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, v_type, 'Evento sem enquete', date '2026-12-22', date '2026-12-22', 10)
  returning id into v_activity;
  perform set_config('test.ap_free', v_activity::text, true);
end;
$$;

savepoint caso_prazo_da_enquete;

-- REQ-058: dinner of 12/20 with a poll and deadline 12/19 at 18:00: 1 activity with a poll
do $$
declare
  v_club     uuid := current_setting('test.ap_club_a')::uuid;
  v_activity uuid;
  n          int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_a'))::text, true);
  set local role authenticated;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, current_setting('test.ap_type_a')::uuid, 'Jantar', date '2026-12-20', date '2026-12-20', 10)
  returning id into v_activity;
  insert into activity_poll (club_id, activity_id, deadline)
  values (v_club, v_activity, timestamptz '2026-12-19 18:00 America/Porto_Velho');

  select count(*) into n from activity_poll
   where activity_id = v_activity and deadline = timestamptz '2026-12-19 22:00+00';
  if n <> 1 then
    raise exception 'FALHOU: a enquete com prazo 2026-12-19 18:00 não foi gravada (% linhas).', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_prazo_da_enquete;

savepoint caso_prazo_depois_do_evento;

-- REQ-058: dinner of 12/20 with a poll and deadline 12/21 at 10:00, after the activity: 1 activity saved
do $$
declare
  v_club     uuid := current_setting('test.ap_club_a')::uuid;
  v_activity uuid;
  n          int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_a'))::text, true);
  set local role authenticated;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, current_setting('test.ap_type_a')::uuid, 'Jantar', date '2026-12-20', date '2026-12-20', 10)
  returning id into v_activity;
  insert into activity_poll (club_id, activity_id, deadline)
  values (v_club, v_activity, timestamptz '2026-12-21 10:00 America/Porto_Velho');

  select count(*) into n from activity_poll
   where activity_id = v_activity and deadline = timestamptz '2026-12-21 14:00+00';
  if n <> 1 then
    raise exception 'FALHOU: a enquete com prazo 2026-12-21 10:00 não foi gravada (% linhas).', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_prazo_depois_do_evento;

savepoint caso_reuniao_sem_enquete;

-- REQ-058: regular meeting of 08/05 without a poll: 1 activity saved, 0 polls
do $$
declare
  v_activity uuid;
  n          int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_a'))::text, true);
  set local role authenticated;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ap_club_a')::uuid, current_setting('test.ap_type_a')::uuid, 'Reunião ordinária',
          date '2026-08-05', date '2026-08-05', 10)
  returning id into v_activity;

  select count(*) into n from activity where id = v_activity;
  if n <> 1 then
    raise exception 'FALHOU: a reunião sem enquete não foi gravada.';
  end if;
  select count(*) into n from activity_poll where activity_id = v_activity;
  if n <> 0 then
    raise exception 'FALHOU: a reunião sem enquete ganhou % enquetes.', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_reuniao_sem_enquete;

savepoint caso_prazo_em_branco;

-- REQ-058: a poll without deadline is refused
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_a'))::text, true);
  set local role authenticated;
  begin
    insert into activity_poll (club_id, activity_id, deadline)
    values (current_setting('test.ap_club_a')::uuid, current_setting('test.ap_free')::uuid, null);
    raise exception 'FALHOU: o banco gravou uma enquete sem prazo.';
  exception
    when not_null_violation then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_prazo_em_branco;

savepoint caso_segunda_enquete;

-- REQ-058: a double tap does not create a second poll for the same activity
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_a'))::text, true);
  set local role authenticated;
  begin
    insert into activity_poll (club_id, activity_id, deadline)
    values (current_setting('test.ap_club_a')::uuid, current_setting('test.ap_activity')::uuid, now());
    raise exception 'FALHOU: o evento ganhou uma segunda enquete.';
  exception
    when unique_violation then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_segunda_enquete;

savepoint caso_enquete_anonimo;

-- REQ-058: without sign in, the poll is neither read nor created
do $$
declare
  n int;
begin
  set local role anon;
  begin
    select count(*) into n from activity_poll;
    if n <> 0 then
      raise exception 'FALHOU: sem login leu % enquetes.', n;
    end if;
  exception
    when insufficient_privilege then null;
  end;
  begin
    insert into activity_poll (club_id, activity_id, deadline)
    values (current_setting('test.ap_club_a')::uuid, current_setting('test.ap_free')::uuid, now());
    raise exception 'FALHOU: sem login criou uma enquete.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_anonimo;

savepoint caso_enquete_sem_clube;

-- REQ-058: a signed-in account without club neither reads nor creates polls
do $$
declare
  n int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_outsider'))::text, true);
  set local role authenticated;
  select count(*) into n from activity_poll;
  if n <> 0 then
    raise exception 'FALHOU: uma conta sem clube leu % enquetes.', n;
  end if;
  begin
    insert into activity_poll (club_id, activity_id, deadline)
    values (current_setting('test.ap_club_a')::uuid, current_setting('test.ap_free')::uuid, now());
    raise exception 'FALHOU: uma conta sem clube criou uma enquete.';
  exception
    when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_sem_clube;

savepoint caso_enquete_de_outro_clube;

-- REQ-058: the board of club B does not read, create, change, delete or link to polls of club A
do $$
declare
  v_poll uuid := current_setting('test.ap_poll')::uuid;
  n      int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_b'))::text, true);
  set local role authenticated;
  select count(*) into n from activity_poll where id = v_poll;
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria B leu a enquete de A.';
  end if;

  update activity_poll set deadline = timestamptz '2027-01-01 00:00+00' where id = v_poll;
  get diagnostics n = row_count;
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria B alterou a enquete de A.';
  end if;

  delete from activity_poll where id = v_poll;
  get diagnostics n = row_count;
  if n <> 0 then
    raise exception 'FALHOU: a Diretoria B apagou a enquete de A.';
  end if;

  begin
    insert into activity_poll (club_id, activity_id, deadline)
    values (current_setting('test.ap_club_a')::uuid, current_setting('test.ap_free')::uuid, now());
    raise exception 'FALHOU: a Diretoria B criou uma enquete no clube A.';
  exception
    when insufficient_privilege then null;
  end;
  begin
    insert into activity_poll (club_id, activity_id, deadline)
    values (current_setting('test.ap_club_b')::uuid, current_setting('test.ap_free')::uuid, now());
    raise exception 'FALHOU: a Diretoria B ligou uma enquete a um evento de A.';
  exception
    when foreign_key_violation then null;
  end;

  reset role;
  select count(*) into n from activity_poll
   where id = v_poll and deadline = timestamptz '2026-12-19 22:00+00';
  if n <> 1 then
    raise exception 'FALHOU: a enquete de A mudou ou sumiu depois das tentativas da Diretoria B.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_de_outro_clube;

savepoint caso_enquete_presa_ao_evento;

-- REQ-058: the board changes only the deadline; the activity and the club of the poll are fixed
do $$
declare
  v_poll uuid := current_setting('test.ap_poll')::uuid;
  n      int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap_board_a'))::text, true);
  set local role authenticated;
  begin
    update activity_poll set activity_id = current_setting('test.ap_free')::uuid where id = v_poll;
    raise exception 'FALHOU: a enquete mudou de evento.';
  exception
    when check_violation then null;
  end;
  begin
    update activity_poll set club_id = current_setting('test.ap_club_b')::uuid where id = v_poll;
    raise exception 'FALHOU: a enquete mudou de clube.';
  exception
    when check_violation then null;
  end;

  update activity_poll set deadline = timestamptz '2026-12-18 22:00+00' where id = v_poll;
  select count(*) into n from activity_poll
   where id = v_poll and deadline = timestamptz '2026-12-18 22:00+00'
     and updated_at <> timestamptz '2026-01-01 00:00+00';
  if n <> 1 then
    raise exception 'FALHOU: o prazo não mudou ou updated_at ficou parado.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_presa_ao_evento;

savepoint caso_enquete_apagada_com_evento;

-- REQ-058: deleting the activity deletes its poll
do $$
declare
  n int;
begin
  delete from activity where id = current_setting('test.ap_activity')::uuid;

  select count(*) into n from activity_poll where id = current_setting('test.ap_poll')::uuid;
  if n <> 0 then
    raise exception 'FALHOU: a enquete ficou depois de apagar o evento.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_apagada_com_evento;

savepoint caso_funcao_da_enquete_fechada;

-- REQ-058: neither anonymous nor a signed-in account runs the poll trigger function
do $$
declare
  v_role text;
begin
  foreach v_role in array array['anon', 'authenticated'] loop
    if has_function_privilege(v_role, 'guard_activity_poll_update()', 'execute') then
      raise exception 'FALHOU: o papel % executa guard_activity_poll_update().', v_role;
    end if;
  end loop;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_funcao_da_enquete_fechada;

rollback to savepoint antes_da_enquete_do_evento;

-- ---------------------------------------------------------------------------
-- New poll deadline when the date of the activity changes (REQ-059)
-- ---------------------------------------------------------------------------

savepoint antes_do_novo_prazo_da_enquete;

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_key text;
  v_club uuid;
  v_member uuid;
  v_user uuid;
  v_type uuid;
  v_activity uuid;
begin
  foreach v_key in array array['a', 'b'] loop
    v_user := gen_random_uuid();
    insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                      secretary_name, secretary_whatsapp, slug)
    values ('test.restart_club_' || v_key, 'Cidade Exemplo', 'RO', 'A', 'LD-4',
            case v_key when 'a' then '33222111000301' else '33222111000302' end, 'Rua Um, 1',
            'Lia Rocha', case v_key when 'a' then '69999990081' else '69999990083' end,
            'Davi Melo', case v_key when 'a' then '69999990082' else '69999990084' end,
            'test-poll-restart-' || v_key)
    returning id into v_club;
    insert into member (club_id, first_name, last_name) values (v_club, 'Lia', 'Rocha') returning id into v_member;
    insert into auth.users (id, email) values (v_user, 'diretoria.rp.' || v_key || '@exemplo.test');
    insert into club_access (club_id, role, member_id, auth_user_id) values (v_club, 'president', v_member, v_user);
    perform set_config('test.rp_club_' || v_key, v_club::text, true);
    perform set_config('test.rp_board_' || v_key, v_user::text, true);
  end loop;

  v_user := gen_random_uuid();
  insert into auth.users (id, email) values (v_user, 'sem.clube.rp@exemplo.test');
  perform set_config('test.rp_outsider', v_user::text, true);

  v_club := current_setting('test.rp_club_a')::uuid;
  select id into strict v_type from activity_type where club_id = v_club and archived_at is null limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, v_type, 'Jantar', date '2026-12-20', date '2026-12-20', 10)
  returning id into v_activity;
  perform set_config('test.rp_dinner_a', v_activity::text, true);

  insert into activity_poll (club_id, activity_id, deadline, updated_at)
  values (v_club, v_activity, timestamptz '2026-12-19 18:00 America/Porto_Velho', timestamptz '2026-01-01 00:00+00');
  perform set_config('test.rp_poll_a', (select id::text from activity_poll where activity_id = v_activity), true);

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, v_type, 'Reunião ordinária', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_activity;
  perform set_config('test.rp_without_poll', v_activity::text, true);
end
$$;

savepoint caso_novo_prazo_da_enquete;
-- REQ-059: the dinner moved to 27/12 gets the new deadline of 26/12 at 18h00 in Rondonia
do $$
declare
  v_returned activity_poll;
  v_stored activity_poll;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rp_board_a'))::text, true);
  set local role authenticated;
  select * into v_returned from restart_activity_poll(
    current_setting('test.rp_dinner_a')::uuid, timestamptz '2026-12-26 18:00 America/Porto_Velho');
  reset role;

  select * into strict v_stored from activity_poll where activity_id = current_setting('test.rp_dinner_a')::uuid;
  if v_stored.deadline is distinct from timestamptz '2026-12-26 22:00+00' then
    raise exception 'FALHOU: new deadline stored as %', v_stored.deadline;
  end if;
  if v_stored.id::text is distinct from current_setting('test.rp_poll_a') then
    raise exception 'FALHOU: the poll was replaced by another one';
  end if;
  if v_stored.updated_at = timestamptz '2026-01-01 00:00+00' then
    raise exception 'FALHOU: updated_at did not change';
  end if;
  if v_returned.id is distinct from v_stored.id or v_returned.deadline is distinct from v_stored.deadline then
    raise exception 'FALHOU: the function did not return the restarted poll';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_novo_prazo_da_enquete;

savepoint caso_novo_prazo_de_outro_clube;
-- REQ-059: the board of another club cannot restart the poll
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rp_board_b'))::text, true);
  set local role authenticated;
  begin
    perform restart_activity_poll(
      current_setting('test.rp_dinner_a')::uuid, timestamptz '2026-12-26 18:00 America/Porto_Velho');
    raise exception 'FALHOU: the board of club B restarted the poll';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
  if (select deadline from activity_poll where activity_id = current_setting('test.rp_dinner_a')::uuid)
     is distinct from timestamptz '2026-12-19 18:00 America/Porto_Velho' then
    raise exception 'FALHOU: the deadline of club A changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_novo_prazo_de_outro_clube;

savepoint caso_novo_prazo_sem_clube;
-- REQ-059: an account without a club cannot restart the poll
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rp_outsider'))::text, true);
  set local role authenticated;
  begin
    perform restart_activity_poll(
      current_setting('test.rp_dinner_a')::uuid, timestamptz '2026-12-26 18:00 America/Porto_Velho');
    raise exception 'FALHOU: an account without a club restarted the poll';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
  if (select deadline from activity_poll where activity_id = current_setting('test.rp_dinner_a')::uuid)
     is distinct from timestamptz '2026-12-19 18:00 America/Porto_Velho' then
    raise exception 'FALHOU: the deadline of club A changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_novo_prazo_sem_clube;

savepoint caso_novo_prazo_anonimo;
-- REQ-059: nobody restarts a poll without login
do $$
begin
  set local role anon;
  begin
    perform restart_activity_poll(
      current_setting('test.rp_dinner_a')::uuid, timestamptz '2026-12-26 18:00 America/Porto_Velho');
    raise exception 'FALHOU: an anonymous visitor restarted the poll';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
  if (select deadline from activity_poll where activity_id = current_setting('test.rp_dinner_a')::uuid)
     is distinct from timestamptz '2026-12-19 18:00 America/Porto_Velho' then
    raise exception 'FALHOU: the deadline of club A changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_novo_prazo_anonimo;

savepoint caso_novo_prazo_sem_enquete;
-- REQ-059: restarting an activity without a poll is refused and creates none
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rp_board_a'))::text, true);
  set local role authenticated;
  begin
    perform restart_activity_poll(
      current_setting('test.rp_without_poll')::uuid, timestamptz '2026-12-26 18:00 America/Porto_Velho');
    raise exception 'FALHOU: restarted an activity without a poll';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
  if exists (select 1 from activity_poll where activity_id = current_setting('test.rp_without_poll')::uuid) then
    raise exception 'FALHOU: a poll was created';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_novo_prazo_sem_enquete;

savepoint caso_novo_prazo_em_branco;
-- REQ-059: a blank new deadline is refused and the old one is kept
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rp_board_a'))::text, true);
  set local role authenticated;
  begin
    perform restart_activity_poll(current_setting('test.rp_dinner_a')::uuid, null);
    raise exception 'FALHOU: restarted the poll without a deadline';
  exception
    when check_violation then null;
  end;
  reset role;
  if (select deadline from activity_poll where activity_id = current_setting('test.rp_dinner_a')::uuid)
     is distinct from timestamptz '2026-12-19 18:00 America/Porto_Velho' then
    raise exception 'FALHOU: the deadline of club A changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_novo_prazo_em_branco;

savepoint caso_funcao_do_novo_prazo;
-- REQ-059: only a logged in user may execute the restart function
do $$
begin
  if has_function_privilege('anon', 'restart_activity_poll(uuid, timestamptz)', 'execute') then
    raise exception 'FALHOU: anon may execute restart_activity_poll';
  end if;
  if not has_function_privilege('authenticated', 'restart_activity_poll(uuid, timestamptz)', 'execute') then
    raise exception 'FALHOU: authenticated may not execute restart_activity_poll';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_funcao_do_novo_prazo;

rollback to savepoint antes_do_novo_prazo_da_enquete;

savepoint antes_dos_eventos_do_associado;

-- ═════ member activities (REQ-018) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_member_a uuid;
  v_member_b uuid;
  v_board    uuid;
  v_type_a   uuid;
  v_type_b   uuid;
  v_activity uuid;
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
  v_user_n   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'ma-joao@example.test'),
    (v_user_b, 'ma-ana@example.test'),
    (v_user_p, 'ma-board@example.test'),
    (v_user_n, 'ma-no-club@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Eventos A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '77111000000101', 'Rua Um, 1',
          'Pedro Lima', '69955550001', 'Maria Costa', '69955550002', 'test-member-activities-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Eventos B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '77111000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955550003', 'Rita Alves', '69955550004', 'test-member-activities-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_member_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_member_b;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_member_a, v_user_a, '69955550005'),
    (v_club_b, v_member_b, v_user_b, '69955550006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;
  select id into strict v_type_b from activity_type where club_id = v_club_b and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', club_today(v_club_a) - 2, 10)
  returning id into v_activity;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_b, v_type_b, 'Reunião do clube B', club_today(v_club_b) - 2, 10);

  perform set_config('test.ma_club', v_club_a::text, true);
  perform set_config('test.ma_member', v_member_a::text, true);
  perform set_config('test.ma_board_member', v_board::text, true);
  perform set_config('test.ma_type', v_type_a::text, true);
  perform set_config('test.ma_activity', v_activity::text, true);
  perform set_config('test.ma_day', (club_today(v_club_a) - 2)::text, true);
  perform set_config('test.ma_user_a', v_user_a::text, true);
  perform set_config('test.ma_user_b', v_user_b::text, true);
  perform set_config('test.ma_user_p', v_user_p::text, true);
  perform set_config('test.ma_user_n', v_user_n::text, true);
end
$$;

savepoint caso_evento_do_clube;
-- REQ-018: the board registers the "Reunião de 5 de agosto" on 08/05: 1 Activity in João's list on 08/05
do $$
declare
  v_count     int;
  v_type_name text;
begin
  select name into strict v_type_name from activity_type where id = current_setting('test.ma_type')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities();
  if v_count <> 1 then
    raise exception 'FALHOU: member sees % activities instead of 1', v_count;
  end if;
  select count(*) into v_count
    from member_activities() m
   where m.id = current_setting('test.ma_activity')::uuid
     and m.name = 'Reunião de 5 de agosto'
     and m.date = current_setting('test.ma_day')::date
     and m.points = 10
     and m.canceled_at is null
     and m.type_name = v_type_name;
  if v_count <> 1 then
    raise exception 'FALHOU: the activity of 08/05 does not come with its values';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_evento_do_clube;

savepoint caso_evento_de_outro_clube;
-- REQ-018: an activity of another club on 08/05: 0 of its activities in João's list
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities() where name = 'Reunião do clube B';
  if v_count <> 0 then
    raise exception 'FALHOU: member sees the activity of another club';
  end if;

  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_b'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities();
  if v_count <> 1 or exists (select 1 from member_activities() where name = 'Reunião de 5 de agosto') then
    raise exception 'FALHOU: member of club B sees the activities of club A';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_evento_de_outro_clube;

savepoint caso_ordem_dos_eventos;
insert into activity (club_id, activity_type_id, name, date, points)
values (current_setting('test.ma_club')::uuid, current_setting('test.ma_type')::uuid,
        'Reunião de 12 de agosto', club_today(current_setting('test.ma_club')::uuid) - 1, 10);
-- REQ-018: the member's list shows the newest activity first
do $$
declare
  v_names text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  select array_agg(m.name order by m.ordinality) into v_names
    from member_activities() with ordinality as m;
  if v_names is distinct from array['Reunião de 12 de agosto', 'Reunião de 5 de agosto'] then
    raise exception 'FALHOU: wrong order: %', v_names;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_ordem_dos_eventos;

savepoint caso_periodo_e_cancelado;
insert into activity (club_id, activity_type_id, name, date, end_date, points)
values (current_setting('test.ma_club')::uuid, current_setting('test.ma_type')::uuid,
        'Campanha de dezembro', club_today(current_setting('test.ma_club')::uuid) - 1,
        club_today(current_setting('test.ma_club')::uuid) + 1, 10);
update activity set canceled_at = now() where id = current_setting('test.ma_activity')::uuid;
-- REQ-018: an activity of several days keeps both dates, and a canceled activity stays in the member's list
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  if not exists (select 1 from member_activities()
                  where name = 'Campanha de dezembro' and end_date - date = 2) then
    raise exception 'FALHOU: the activity of several days lost its dates';
  end if;
  if not exists (select 1 from member_activities()
                  where name = 'Reunião de 5 de agosto' and canceled_at is not null) then
    raise exception 'FALHOU: the canceled activity left the list';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_periodo_e_cancelado;

savepoint caso_associado_nao_altera_evento;
-- REQ-018: João tries to change the name of the meeting of 08/05: 0 changes saved
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  begin
    update activity set name = 'Nome trocado' where id = current_setting('test.ma_activity')::uuid;
    get diagnostics v_count = row_count;
    if v_count <> 0 then
      raise exception 'FALHOU: member changed % activities', v_count;
    end if;
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  if (select name from activity where id = current_setting('test.ma_activity')::uuid)
     is distinct from 'Reunião de 5 de agosto' then
    raise exception 'FALHOU: the name of the meeting changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_altera_evento;

savepoint caso_associado_nao_apaga_evento;
-- REQ-018: João tries to delete the meeting of 08/05: nothing is deleted
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  begin
    delete from activity where id = current_setting('test.ma_activity')::uuid;
    get diagnostics v_count = row_count;
    if v_count <> 0 then
      raise exception 'FALHOU: member deleted % activities', v_count;
    end if;
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  if not exists (select 1 from activity where id = current_setting('test.ma_activity')::uuid) then
    raise exception 'FALHOU: the meeting is gone';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_apaga_evento;

savepoint caso_associado_nao_cria_evento;
-- REQ-018: João tries to register an activity: nothing is saved
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  begin
    insert into activity (club_id, activity_type_id, name, date, points)
    values (current_setting('test.ma_club')::uuid, current_setting('test.ma_type')::uuid,
            'Evento do associado', date '2026-08-06', 10);
    raise exception 'FALHOU: member created an activity';
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  if exists (select 1 from activity where name = 'Evento do associado') then
    raise exception 'FALHOU: the activity of the member was saved';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_cria_evento;

savepoint caso_associado_nao_cria_presenca;
-- REQ-018: João tries to register his own attendance: nothing is saved
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  begin
    insert into attendance (club_id, activity_id, member_id)
    values (current_setting('test.ma_club')::uuid, current_setting('test.ma_activity')::uuid,
            current_setting('test.ma_member')::uuid);
    raise exception 'FALHOU: member created an attendance';
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  if exists (select 1 from attendance where activity_id = current_setting('test.ma_activity')::uuid) then
    raise exception 'FALHOU: the attendance of the member was saved';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_cria_presenca;

savepoint caso_associado_nao_mexe_em_presenca;
insert into attendance (club_id, activity_id, member_id)
values (current_setting('test.ma_club')::uuid, current_setting('test.ma_activity')::uuid,
        current_setting('test.ma_board_member')::uuid);
-- REQ-018: João tries to change or delete an attendance: nothing changes
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_a'))::text, true);
  set local role authenticated;

  begin
    update attendance set member_id = current_setting('test.ma_member')::uuid
     where activity_id = current_setting('test.ma_activity')::uuid;
    get diagnostics v_count = row_count;
    if v_count <> 0 then
      raise exception 'FALHOU: member changed % attendances', v_count;
    end if;
  exception when insufficient_privilege then
    null;
  end;

  begin
    delete from attendance where activity_id = current_setting('test.ma_activity')::uuid;
    get diagnostics v_count = row_count;
    if v_count <> 0 then
      raise exception 'FALHOU: member deleted % attendances', v_count;
    end if;
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ma_activity')::uuid
     and member_id = current_setting('test.ma_board_member')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_mexe_em_presenca;

savepoint caso_diretoria_sem_acesso_de_associado;
-- REQ-018: a board account without member access gets 0 rows from the member function
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_p'))::text, true);
  set local role authenticated;

  if exists (select 1 from member_activities()) then
    raise exception 'FALHOU: board account sees activities';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_sem_acesso_de_associado;

savepoint caso_conta_sem_clube;
-- REQ-018: an account without a club gets 0 rows
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ma_user_n'))::text, true);
  set local role authenticated;

  if exists (select 1 from member_activities()) then
    raise exception 'FALHOU: account without club sees activities';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_conta_sem_clube;

savepoint caso_anonimo_sem_eventos;
-- REQ-018: without login the member function is refused
do $$
begin
  set local role anon;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon executed member_activities';
  exception when insufficient_privilege then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_sem_eventos;

savepoint caso_funcao_dos_eventos_do_associado;
-- REQ-018: only a logged in user may execute the member function
do $$
begin
  if has_function_privilege('anon', 'member_activities()', 'execute') then
    raise exception 'FALHOU: anon may execute member_activities';
  end if;
  if not has_function_privilege('authenticated', 'member_activities()', 'execute') then
    raise exception 'FALHOU: authenticated may not execute member_activities';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_funcao_dos_eventos_do_associado;

rollback to savepoint antes_dos_eventos_do_associado;

savepoint antes_da_presenca_pendente;

-- ═════ self check-in stays pending (REQ-022) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_ana      uuid;
  v_maria    uuid;
  v_board    uuid;
  v_type_a   uuid;
  v_activity uuid;
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
  v_user_n   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'pp-joao@example.test'),
    (v_user_b, 'pp-ana@example.test'),
    (v_user_p, 'pp-board@example.test'),
    (v_user_n, 'pp-no-club@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Pendente A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '78111000000101', 'Rua Um, 1',
          'Pedro Lima', '69955560001', 'Marta Costa', '69955560002', 'test-pending-attendance-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Pendente B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '78111000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955560003', 'Rita Alves', '69955560004', 'test-pending-attendance-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955560005'),
    (v_club_b, v_ana, v_user_b, '69955560006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', club_today(v_club_a) - 2, 10)
  returning id into v_activity;

  perform set_config('test.pp_club', v_club_a::text, true);
  perform set_config('test.pp_joao', v_joao::text, true);
  perform set_config('test.pp_maria', v_maria::text, true);
  perform set_config('test.pp_type', v_type_a::text, true);
  perform set_config('test.pp_activity', v_activity::text, true);
  perform set_config('test.pp_day', (club_today(v_club_a) - 2)::text, true);
  perform set_config('test.pp_user_a', v_user_a::text, true);
  perform set_config('test.pp_user_b', v_user_b::text, true);
  perform set_config('test.pp_user_p', v_user_p::text, true);
  perform set_config('test.pp_user_n', v_user_n::text, true);
end
$$;

savepoint caso_marca_pendente;
-- REQ-022: João marks the meeting of 08/05 worth 10 points: 1 pending attendance, 0 points in the ranking
do $$
declare
  v_result         text;
  v_count          int;
  v_points         int;
  v_participations int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid
     and member_id = current_setting('test.pp_joao')::uuid
     and club_id = current_setting('test.pp_club')::uuid
     and status = 'pending'
     and day = current_setting('test.pp_day')::date
     and created_by = current_setting('test.pp_user_a')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance does not come with its values';
  end if;
  select r.points, r.participations into strict v_points, v_participations
    from club_ranking(current_setting('test.pp_club')::uuid, lions_year(current_setting('test.pp_day')::date)) r
   where r.member_id = current_setting('test.pp_joao')::uuid;
  if v_points <> 0 or v_participations <> 0 then
    raise exception 'FALHOU: pending attendance counts % points and % participations', v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marca_pendente;

savepoint caso_aprovada_conta_pontos;
-- REQ-022: the board approves the attendance: 1 approved attendance, 10 points in the ranking
do $$
declare
  v_count          int;
  v_points         int;
  v_participations int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_a'))::text, true);
  set local role authenticated;
  perform mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);

  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_p'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where activity_id = current_setting('test.pp_activity')::uuid;
  get diagnostics v_count = row_count;
  if v_count <> 1 then
    raise exception 'FALHOU: the board approved % attendances instead of 1', v_count;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid
     and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: % approved attendances instead of 1', v_count;
  end if;
  select r.points, r.participations into strict v_points, v_participations
    from club_ranking(current_setting('test.pp_club')::uuid, lions_year(current_setting('test.pp_day')::date)) r
   where r.member_id = current_setting('test.pp_joao')::uuid;
  if v_points <> 10 or v_participations <> 1 then
    raise exception 'FALHOU: approved attendance counts % points and % participations', v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovada_conta_pontos;

savepoint caso_outro_clube_nao_marca;
-- REQ-022: Ana of club B tries to mark an activity of club A: refused, 0 new attendances
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_b'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: member of another club got %', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: member of another club saved % attendances', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube_nao_marca;

savepoint caso_sem_acesso_de_associado;
-- REQ-022: a board account without member access and an account without club cannot mark: 0 attendances
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_p'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: board account without member access got %', v_result;
  end if;

  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_n'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: account without club got %', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances saved without member access', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_acesso_de_associado;

savepoint caso_evento_inexistente;
-- REQ-022: João tries to mark an activity that does not exist: refused
do $$
declare
  v_result text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(gen_random_uuid(), current_setting('test.pp_day')::date);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: unknown activity answered %', v_result;
  end if;

  reset role;
  if exists (select 1 from attendance where member_id = current_setting('test.pp_joao')::uuid) then
    raise exception 'FALHOU: attendance saved for an unknown activity';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_evento_inexistente;

savepoint caso_anonimo_nao_marca;
-- REQ-022: without login both member functions are refused
do $$
begin
  set local role anon;
  begin
    perform mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);
    raise exception 'FALHOU: anon executed mark_my_attendance';
  exception when insufficient_privilege then
    null;
  end;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon executed member_activities';
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  if has_function_privilege('anon', 'mark_my_attendance(uuid, date)', 'execute')
     or has_function_privilege('anon', 'member_activities()', 'execute') then
    raise exception 'FALHOU: anon may execute a member function';
  end if;
  if not has_function_privilege('authenticated', 'mark_my_attendance(uuid, date)', 'execute')
     or not has_function_privilege('authenticated', 'member_activities()', 'execute') then
    raise exception 'FALHOU: authenticated may not execute a member function';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_nao_marca;

savepoint caso_associado_nao_grava_na_tabela;
-- REQ-022: João cannot write the table directly to skip the approval
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_a'))::text, true);
  set local role authenticated;

  begin
    insert into attendance (club_id, activity_id, member_id, day, status)
    values (current_setting('test.pp_club')::uuid, current_setting('test.pp_activity')::uuid,
            current_setting('test.pp_joao')::uuid, current_setting('test.pp_day')::date, 'approved');
    raise exception 'FALHOU: member inserted an approved attendance';
  exception when insufficient_privilege then
    null;
  end;

  perform mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);

  begin
    update attendance set status = 'approved' where activity_id = current_setting('test.pp_activity')::uuid;
    get diagnostics v_count = row_count;
    if v_count <> 0 then
      raise exception 'FALHOU: member approved % attendances', v_count;
    end if;
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid
     and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: the pending attendance changed';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_grava_na_tabela;

savepoint caso_lancamento_sem_dia_e_situacao;
-- REQ-022: an attendance registered by the board without day and status is approved on the activity date and counts 10 points
do $$
declare
  v_count          int;
  v_points         int;
  v_participations int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id)
  values (current_setting('test.pp_club')::uuid, current_setting('test.pp_activity')::uuid,
          current_setting('test.pp_joao')::uuid);

  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.pp_activity')::uuid
     and day = current_setting('test.pp_day')::date
     and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: attendance of the board without the default day and status';
  end if;
  select r.points, r.participations into strict v_points, v_participations
    from club_ranking(current_setting('test.pp_club')::uuid, lions_year(current_setting('test.pp_day')::date)) r
   where r.member_id = current_setting('test.pp_joao')::uuid;
  if v_points <> 10 or v_participations <> 1 then
    raise exception 'FALHOU: attendance of the board counts % points and % participations', v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_lancamento_sem_dia_e_situacao;

savepoint caso_situacao_invalida;
-- REQ-022: an unknown attendance status is refused by the database
do $$
begin
  begin
    insert into attendance (club_id, activity_id, member_id, status)
    values (current_setting('test.pp_club')::uuid, current_setting('test.pp_activity')::uuid,
            current_setting('test.pp_joao')::uuid, 'unknown');
    raise exception 'FALHOU: unknown status was saved';
  exception when check_violation then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_situacao_invalida;

savepoint caso_lista_com_as_minhas_presencas;
insert into activity (club_id, activity_type_id, name, date, points)
values (current_setting('test.pp_club')::uuid, current_setting('test.pp_type')::uuid,
        'Reunião de 12 de agosto', club_today(current_setting('test.pp_club')::uuid) - 1, 10);
-- REQ-022: João's list brings only his own attendances in each activity
do $$
declare
  v_id   uuid;
  v_list jsonb;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_a'))::text, true);
  set local role authenticated;
  perform mark_my_attendance(current_setting('test.pp_activity')::uuid, current_setting('test.pp_day')::date);

  reset role;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.pp_club')::uuid, current_setting('test.pp_activity')::uuid,
          current_setting('test.pp_maria')::uuid, current_setting('test.pp_day')::date, 'approved');
  select id into strict v_id from attendance
   where activity_id = current_setting('test.pp_activity')::uuid
     and member_id = current_setting('test.pp_joao')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pp_user_a'))::text, true);
  set local role authenticated;

  select m.attendances into strict v_list from member_activities() m
   where m.id = current_setting('test.pp_activity')::uuid;
  if jsonb_array_length(v_list) <> 1 then
    raise exception 'FALHOU: % attendances in the list instead of 1', jsonb_array_length(v_list);
  end if;
  if (v_list -> 0 ->> 'id')::uuid is distinct from v_id
     or (v_list -> 0 ->> 'activity_id')::uuid is distinct from current_setting('test.pp_activity')::uuid
     or (v_list -> 0 ->> 'member_id')::uuid is distinct from current_setting('test.pp_joao')::uuid
     or v_list -> 0 ->> 'day' is distinct from current_setting('test.pp_day')
     or v_list -> 0 ->> 'status' is distinct from 'pending' then
    raise exception 'FALHOU: wrong attendance in the list: %', v_list;
  end if;

  select m.attendances into strict v_list from member_activities() m where m.name = 'Reunião de 12 de agosto';
  if v_list is distinct from '[]'::jsonb then
    raise exception 'FALHOU: activity without attendance brings %', v_list;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_lista_com_as_minhas_presencas;

rollback to savepoint antes_da_presenca_pendente;

savepoint antes_do_dia_do_evento;

-- ═════ self check-in opens on the activity day (REQ-019) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
  v_user_n uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'od-joao@example.test'),
    (v_user_b, 'od-ana@example.test'),
    (v_user_p, 'od-board@example.test'),
    (v_user_n, 'od-no-club@example.test');

  -- The time zone of a Club comes from its state: RO is America/Porto_Velho, AM is America/Manaus.
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Dia A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '79111000000101', 'Rua Um, 1',
          'Pedro Lima', '69955570001', 'Marta Costa', '69955570002', 'test-activity-day-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Dia B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '79111000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955570003', 'Rita Alves', '92955570004', 'test-activity-day-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955570005'),
    (v_club_b, v_ana, v_user_b, '92955570006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.od_club', v_club_a::text, true);
  perform set_config('test.od_joao', v_joao::text, true);
  perform set_config('test.od_type', v_type_a::text, true);
  perform set_config('test.od_user_a', v_user_a::text, true);
  perform set_config('test.od_user_b', v_user_b::text, true);
  perform set_config('test.od_user_n', v_user_n::text, true);
end
$$;

savepoint caso_campanha_do_agasalho;
-- REQ-019: "Campanha do agasalho" of 20/12 registered on 02/12 (18 days ahead): João tries to mark: 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.od_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Campanha do agasalho', v_today + 18, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_activity, v_today + 18);
  if v_result is distinct from 'not_open_yet' then
    raise exception 'FALHOU: mark before the day answered % instead of not_open_yet', v_result;
  end if;
  if exists (select 1 from member_activities() where name = 'Campanha do agasalho') then
    raise exception 'FALHOU: the member list shows an activity that has not come';
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_campanha_do_agasalho;

savepoint caso_virada_do_dia;
-- REQ-019: the day of the Club turns at midnight on the club clock (Rondônia), 04/08 23h59 and 05/08 0h00
do $$
declare
  v_club uuid := current_setting('test.od_club')::uuid;
  v_day  date;
begin
  v_day := club_today(v_club, timestamptz '2026-08-04 23:59 America/Porto_Velho');
  if v_day is distinct from date '2026-08-04' then
    raise exception 'FALHOU: at 23h59 of 04/08 the club day is %', v_day;
  end if;
  v_day := club_today(v_club, timestamptz '2026-08-05 00:00 America/Porto_Velho');
  if v_day is distinct from date '2026-08-05' then
    raise exception 'FALHOU: at 0h00 of 05/08 the club day is %', v_day;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_virada_do_dia;

savepoint caso_vespera;
-- REQ-019: on the eve of the meeting João cannot mark: 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.od_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Reunião de amanhã', v_today + 1, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_activity, v_today + 1);
  if v_result is distinct from 'not_open_yet' then
    raise exception 'FALHOU: mark before the day answered % instead of not_open_yet', v_result;
  end if;
  if exists (select 1 from member_activities() where name = 'Reunião de amanhã') then
    raise exception 'FALHOU: the member list shows an activity that has not come';
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_vespera;

savepoint caso_dia_do_evento;
-- REQ-019: on the meeting day João marks: 1 pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.od_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
  v_pending  int;
begin
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Reunião de hoje', v_today, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_a'))::text, true);
  set local role authenticated;

  if not exists (select 1 from member_activities() where name = 'Reunião de hoje') then
    raise exception 'FALHOU: the activity of the day is not in the member list';
  end if;
  v_result := mark_my_attendance(v_activity, v_today);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark on the day answered % instead of marked', v_result;
  end if;

  reset role;
  select count(*), count(*) filter (where status = 'pending' and day = v_today
                                      and member_id = current_setting('test.od_joao')::uuid)
    into v_count, v_pending
    from attendance where activity_id = v_activity;
  if v_count <> 1 or v_pending <> 1 then
    raise exception 'FALHOU: % attendances and % pending instead of 1 and 1', v_count, v_pending;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_do_evento;

savepoint caso_dia_pedido_no_futuro;
-- REQ-019: asking for tomorrow on an activity of today is refused: 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.od_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Campanha de dois dias', v_today, v_today + 1, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_activity, v_today + 1);
  if v_result is distinct from 'not_open_yet' then
    raise exception 'FALHOU: mark of a future day answered % instead of not_open_yet', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_pedido_no_futuro;

savepoint caso_dia_nulo;
-- REQ-019: without a day the mark is of the activity day, and it also opens only on that day
do $$
declare
  v_today    date := club_today(current_setting('test.od_club')::uuid);
  v_current  uuid;
  v_future   uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Reunião de hoje', v_today, 10)
  returning id into v_current;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Reunião de amanhã', v_today + 1, 10)
  returning id into v_future;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_current, null);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark without day answered % instead of marked', v_result;
  end if;
  v_result := mark_my_attendance(v_future, null);
  if v_result is distinct from 'not_open_yet' then
    raise exception 'FALHOU: mark without day of tomorrow answered % instead of not_open_yet', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_current and day = v_today;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances on the activity day instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance where activity_id = v_future;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances on the future activity instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_nulo;

savepoint caso_outro_clube;
-- REQ-019: a member of another Club does not learn that the future activity exists: 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.od_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, points)
  values (current_setting('test.od_club')::uuid, current_setting('test.od_type')::uuid,
          'Reunião de amanhã', v_today + 1, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_b'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_activity, v_today + 1);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: mark of another club answered % instead of activity_not_found', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_permissoes;
-- REQ-019: without login nothing runs, and nobody calls club_today directly
do $$
begin
  if has_function_privilege('anon', 'club_today(uuid, timestamptz)', 'execute') then
    raise exception 'FALHOU: anon may execute club_today';
  end if;
  if has_function_privilege('authenticated', 'club_today(uuid, timestamptz)', 'execute') then
    raise exception 'FALHOU: authenticated may execute club_today';
  end if;
  if not has_function_privilege('authenticated', 'my_member_access()', 'execute') then
    raise exception 'FALHOU: authenticated may not execute my_member_access';
  end if;

  set local role anon;
  begin
    perform mark_my_attendance(gen_random_uuid(), date '2026-08-05');
    raise exception 'FALHOU: anon executed mark_my_attendance';
  exception when insufficient_privilege then
    null;
  end;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon executed member_activities';
  exception when insufficient_privilege then
    null;
  end;
  begin
    perform my_member_access();
    raise exception 'FALHOU: anon executed my_member_access';
  exception when insufficient_privilege then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_permissoes;

savepoint caso_horario_no_acesso;
-- REQ-019: the own access brings the clock of the own Club, and only the own access
do $$
declare
  v_count int;
  v_zone  text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_a'))::text, true);
  set local role authenticated;

  select count(*), min(club_time_zone) into v_count, v_zone from my_member_access();
  if v_count <> 1 or v_zone is distinct from 'America/Porto_Velho' then
    raise exception 'FALHOU: João reads % accesses with time zone %', v_count, v_zone;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_b'))::text, true);
  set local role authenticated;

  select count(*), min(club_time_zone) into v_count, v_zone from my_member_access();
  if v_count <> 1 or v_zone is distinct from 'America/Manaus' then
    raise exception 'FALHOU: Ana reads % accesses with time zone %', v_count, v_zone;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.od_user_n'))::text, true);
  set local role authenticated;

  if exists (select 1 from my_member_access()) then
    raise exception 'FALHOU: account without member access reads an access';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_horario_no_acesso;

rollback to savepoint antes_do_dia_do_evento;

savepoint antes_do_prazo_para_marcar;

-- ═════ self check-in deadline (REQ-020) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
  v_user_n uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'pd-joao@example.test'),
    (v_user_b, 'pd-ana@example.test'),
    (v_user_p, 'pd-board@example.test'),
    (v_user_n, 'pd-no-club@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Prazo A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80111000000101', 'Rua Um, 1',
          'Pedro Lima', '69955580001', 'Marta Costa', '69955580002', 'test-check-in-deadline-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Prazo B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80111000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955580003', 'Rita Alves', '92955580004', 'test-check-in-deadline-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955580005'),
    (v_club_b, v_ana, v_user_b, '92955580006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.pd_club', v_club_a::text, true);
  perform set_config('test.pd_joao', v_joao::text, true);
  perform set_config('test.pd_type', v_type_a::text, true);
  perform set_config('test.pd_user_a', v_user_a::text, true);
  perform set_config('test.pd_user_b', v_user_b::text, true);
  perform set_config('test.pd_user_p', v_user_p::text, true);
end
$$;

savepoint caso_vinte_e_nove_dias;
-- REQ-020: meeting of 08/05, João marks on 09/03 (29 days later): 1 pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.pd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.pd_club')::uuid, current_setting('test.pd_type')::uuid,
          'Reunião do prazo', v_today - 29, v_today - 29, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_a'))::text, true);
  set local role authenticated;

  if not exists (select 1 from member_activities() where id = v_activity) then
    raise exception 'FALHOU: the open activity is not in the member list';
  end if;
  v_result := mark_my_attendance(v_activity, v_today - 29);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark within the deadline answered % instead of marked', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 29 and status = 'pending'
     and member_id = current_setting('test.pd_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % pending attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_vinte_e_nove_dias;

savepoint caso_ultimo_dia_do_prazo;
-- REQ-020: on the 30th day after the activity João still marks: 1 pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.pd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.pd_club')::uuid, current_setting('test.pd_type')::uuid,
          'Reunião do prazo', v_today - 30, v_today - 30, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_a'))::text, true);
  set local role authenticated;

  if not exists (select 1 from member_activities() where id = v_activity) then
    raise exception 'FALHOU: the open activity is not in the member list';
  end if;
  v_result := mark_my_attendance(v_activity, v_today - 30);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark within the deadline answered % instead of marked', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 30 and status = 'pending'
     and member_id = current_setting('test.pd_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % pending attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_ultimo_dia_do_prazo;

savepoint caso_trinta_e_um_dias;
-- REQ-020: meeting of 08/05, on 09/05 (31 days later): refused and out of the member list
do $$
declare
  v_today    date := club_today(current_setting('test.pd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.pd_club')::uuid, current_setting('test.pd_type')::uuid,
          'Reunião vencida', v_today - 31, v_today - 31, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_a'))::text, true);
  set local role authenticated;

  if exists (select 1 from member_activities() where id = v_activity) then
    raise exception 'FALHOU: the member list shows an activity after the deadline';
  end if;
  v_result := mark_my_attendance(v_activity, v_today - 31);
  if v_result is distinct from 'deadline_passed' then
    raise exception 'FALHOU: mark answered % instead of deadline_passed', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_trinta_e_um_dias;

savepoint caso_virada_do_prazo;
-- REQ-020: meeting of 08/05: open at 23h59 of 09/04 and closed at 0h00 of 09/05 on the club clock
do $$
declare
  v_club uuid := current_setting('test.pd_club')::uuid;
begin
  if self_check_in_deadline(date '2026-08-05') is distinct from date '2026-09-04' then
    raise exception 'FALHOU: wrong deadline: %', self_check_in_deadline(date '2026-08-05');
  end if;
  if not (club_today(v_club, timestamptz '2026-09-04 23:59 America/Porto_Velho')
          <= self_check_in_deadline(date '2026-08-05')) then
    raise exception 'FALHOU: the deadline is closed at 23h59 of 04/09';
  end if;
  if not (club_today(v_club, timestamptz '2026-09-05 00:00 America/Porto_Velho')
          > self_check_in_deadline(date '2026-08-05')) then
    raise exception 'FALHOU: the deadline is open at 0h00 of 05/09';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_virada_do_prazo;

savepoint caso_prazo_conta_da_data_de_fim;
-- REQ-020: the deadline counts from the end date of an activity of several days
do $$
declare
  v_today    date := club_today(current_setting('test.pd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.pd_club')::uuid, current_setting('test.pd_type')::uuid,
          'Reunião do prazo', v_today - 40, v_today - 10, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_a'))::text, true);
  set local role authenticated;

  if not exists (select 1 from member_activities() where id = v_activity) then
    raise exception 'FALHOU: the open activity is not in the member list';
  end if;
  v_result := mark_my_attendance(v_activity, v_today - 40);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark within the deadline answered % instead of marked', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 40 and status = 'pending'
     and member_id = current_setting('test.pd_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % pending attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_prazo_conta_da_data_de_fim;

savepoint caso_diretoria_lanca_depois_do_prazo;
-- REQ-020: João remembers 76 days later: he is refused, and the board still registers an approved attendance
do $$
declare
  v_today    date := club_today(current_setting('test.pd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.pd_club')::uuid, current_setting('test.pd_type')::uuid,
          'Reunião antiga', v_today - 76, v_today - 76, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_activity, v_today - 76);
  if v_result is distinct from 'deadline_passed' then
    raise exception 'FALHOU: mark answered % instead of deadline_passed', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id)
  values (current_setting('test.pd_club')::uuid, v_activity, current_setting('test.pd_joao')::uuid);

  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.pd_joao')::uuid
     and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: % approved attendances of the board instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_lanca_depois_do_prazo;

savepoint caso_outro_clube_depois_do_prazo;
-- REQ-020: a member of another Club does not learn that the expired activity exists
do $$
declare
  v_today    date := club_today(current_setting('test.pd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.pd_club')::uuid, current_setting('test.pd_type')::uuid,
          'Reunião vencida', v_today - 31, v_today - 31, 10)
  returning id into v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pd_user_b'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_activity, v_today - 31);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: mark answered % instead of activity_not_found', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube_depois_do_prazo;

savepoint caso_permissoes_do_prazo;
-- REQ-020: without login nothing runs, and nobody calls the deadline function directly
do $$
begin
  if has_function_privilege('anon', 'self_check_in_deadline(date)', 'execute') then
    raise exception 'FALHOU: anon may execute self_check_in_deadline';
  end if;
  if has_function_privilege('authenticated', 'self_check_in_deadline(date)', 'execute') then
    raise exception 'FALHOU: authenticated may execute self_check_in_deadline';
  end if;
  if not has_function_privilege('authenticated', 'mark_my_attendance(uuid, date)', 'execute') then
    raise exception 'FALHOU: authenticated may not execute mark_my_attendance';
  end if;
  if not has_function_privilege('authenticated', 'member_activities()', 'execute') then
    raise exception 'FALHOU: authenticated may not execute member_activities';
  end if;

  set local role anon;
  begin
    perform mark_my_attendance(gen_random_uuid(), date '2026-08-05');
    raise exception 'FALHOU: anon executed mark_my_attendance';
  exception when insufficient_privilege then
    null;
  end;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon executed member_activities';
  exception when insufficient_privilege then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_permissoes_do_prazo;

rollback to savepoint antes_do_prazo_para_marcar;

savepoint antes_do_evento_de_varios_dias;

-- ═════ multi-day activity (REQ-021) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'vd-joao@example.test'),
    (v_user_b, 'vd-ana@example.test'),
    (v_user_p, 'vd-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Vários Dias A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80211000000101', 'Rua Um, 1',
          'Pedro Lima', '69955580001', 'Marta Costa', '69955580002', 'test-multi-day-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Vários Dias B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80211000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955580003', 'Rita Alves', '92955580004', 'test-multi-day-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955580005'),
    (v_club_b, v_ana, v_user_b, '92955580006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.vd_club', v_club_a::text, true);
  perform set_config('test.vd_joao', v_joao::text, true);
  perform set_config('test.vd_type', v_type_a::text, true);
  perform set_config('test.vd_user_a', v_user_a::text, true);
  perform set_config('test.vd_user_b', v_user_b::text, true);
  perform set_config('test.vd_user_p', v_user_p::text, true);
end
$$;

savepoint caso_tres_dias_aprovados;
-- REQ-021: campaign of 3 days worth 10 points, João marks the 3 days and the board approves: 3 attendances, 30 points
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
  v_points   int;
  v_participations int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 2);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark of % answered % instead of marked', v_today - 2, v_result;
  end if;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark of % answered % instead of marked', v_today - 1, v_result;
  end if;
  v_result := mark_my_attendance(v_activity, v_today);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark of % answered % instead of marked', v_today, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and status = 'pending';
  if v_count <> 3 then
    raise exception 'FALHOU: % attendances instead of 3', v_count;
  end if;
  select count(distinct day) into v_count from attendance
   where activity_id = v_activity and day between v_today - 2 and v_today;
  if v_count <> 3 then
    raise exception 'FALHOU: attendances on % days instead of 3', v_count;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_p'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved' where activity_id = v_activity;
  get diagnostics v_count = row_count;
  if v_count <> 3 then
    raise exception 'FALHOU: the board approved % attendances instead of 3', v_count;
  end if;

  reset role;
  -- Sums both Lions years: the relative dates may cross 07/01.
  select sum(r.points), sum(r.participations) into v_points, v_participations
    from (select distinct lions_year(d) as year
            from unnest(array[v_today - 2, v_today - 1, v_today]) d) y
   cross join lateral club_ranking(current_setting('test.vd_club')::uuid, y.year) r
   where r.member_id = current_setting('test.vd_joao')::uuid;
  if v_points is distinct from 30 or v_participations is distinct from 3 then
    raise exception 'FALHOU: % points and % participations instead of 30 and 3', v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_tres_dias_aprovados;

savepoint caso_dia_seguinte_fechado;
-- REQ-021: on the first day João tries to mark the second one: 0 attendances on that day
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today, v_today + 2, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today + 1);
  if v_result is distinct from 'not_open_yet' then
    raise exception 'FALHOU: mark of % answered % instead of not_open_yet', v_today + 1, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and day = v_today + 1;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_seguinte_fechado;

savepoint caso_dia_de_hoje_abre;
-- REQ-021: on the second day João marks it: 1 pending attendance on that day
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 1, v_today + 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark of % answered % instead of marked', v_today, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and day = v_today and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_de_hoje_abre;

savepoint caso_primeiro_dia_no_ultimo_dia_do_prazo;
-- REQ-021: João marks the first day 30 days after the last one: 1 pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 32, v_today - 30, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 32);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark of % answered % instead of marked', v_today - 32, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and day = v_today - 32 and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_primeiro_dia_no_ultimo_dia_do_prazo;

savepoint caso_depois_do_prazo;
-- REQ-021: 31 days after the last day the campaign leaves the member list and no day may be marked
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 33, v_today - 31, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_a'))::text, true);
  set local role authenticated;
  if exists (select 1 from member_activities() where id = v_activity) then
    raise exception 'FALHOU: the member list shows a campaign after the deadline';
  end if;
  v_result := mark_my_attendance(v_activity, v_today - 33);
  if v_result is distinct from 'deadline_passed' then
    raise exception 'FALHOU: mark of % answered % instead of deadline_passed', v_today - 33, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_depois_do_prazo;

savepoint caso_dia_fora_do_evento;
-- REQ-021: the day before the first and the day after the last one are refused: 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 3);
  if v_result is distinct from 'not_activity_day' then
    raise exception 'FALHOU: mark of % answered % instead of not_activity_day', v_today - 3, v_result;
  end if;
  v_result := mark_my_attendance(v_activity, v_today + 1);
  if v_result is distinct from 'not_activity_day' then
    raise exception 'FALHOU: mark of % answered % instead of not_activity_day', v_today + 1, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_fora_do_evento;

savepoint caso_gatilho_do_dia;
-- REQ-021: the database refuses a day outside the activity, and an attendance without day takes the start date
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  begin
    insert into attendance (club_id, activity_id, member_id, day)
    values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today - 3);
    raise exception 'FALHOU: the superuser inserted a day outside the activity';
  exception when check_violation then
    null;
  end;
  begin
    insert into attendance (club_id, activity_id, member_id, day)
    values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today + 1);
    raise exception 'FALHOU: the superuser inserted a day outside the activity';
  exception when check_violation then
    null;
  end;
  insert into attendance (club_id, activity_id, member_id)
  values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid);
  select count(*) into v_count from attendance where activity_id = v_activity and day = v_today - 2;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
  begin
    update attendance set day = v_today - 3 where activity_id = v_activity;
    raise exception 'FALHOU: the superuser moved an attendance outside the activity';
  exception when check_violation then
    null;
  end;
  begin
    update attendance set day = v_today + 1 where activity_id = v_activity;
    raise exception 'FALHOU: the superuser moved an attendance outside the activity';
  exception when check_violation then
    null;
  end;
  delete from attendance where activity_id = v_activity;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_p'))::text, true);
  set local role authenticated;
  begin
    insert into attendance (club_id, activity_id, member_id, day)
    values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today - 3);
    raise exception 'FALHOU: the board inserted a day outside the activity';
  exception when check_violation then
    null;
  end;
  begin
    insert into attendance (club_id, activity_id, member_id, day)
    values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today + 1);
    raise exception 'FALHOU: the board inserted a day outside the activity';
  exception when check_violation then
    null;
  end;
  insert into attendance (club_id, activity_id, member_id)
  values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid);
  select count(*) into v_count from attendance where activity_id = v_activity and day = v_today - 2;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
  begin
    update attendance set day = v_today - 3 where activity_id = v_activity;
    raise exception 'FALHOU: the board moved an attendance outside the activity';
  exception when check_violation then
    null;
  end;
  begin
    update attendance set day = v_today + 1 where activity_id = v_activity;
    raise exception 'FALHOU: the board moved an attendance outside the activity';
  exception when check_violation then
    null;
  end;
  delete from attendance where activity_id = v_activity;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_gatilho_do_dia;

savepoint caso_um_por_dia;
-- REQ-021: one attendance for each day: two different days are accepted, the same day twice is not
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day)
  values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today - 2);
  insert into attendance (club_id, activity_id, member_id, day)
  values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today - 1);
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 2 then
    raise exception 'FALHOU: % attendances instead of 2', v_count;
  end if;
  begin
    insert into attendance (club_id, activity_id, member_id, day)
    values (current_setting('test.vd_club')::uuid, v_activity, current_setting('test.vd_joao')::uuid, v_today - 1);
    raise exception 'FALHOU: two attendances on the same day';
  exception when unique_violation then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_um_por_dia;

savepoint caso_outro_clube;
-- REQ-021: a member of another Club cannot mark a day of the campaign: 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.vd_user_b'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: mark of % answered % instead of activity_not_found', v_today - 1, v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_anonimo;
-- REQ-021: without login no day may be marked
do $$
declare
  v_today    date := club_today(current_setting('test.vd_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.vd_club')::uuid, current_setting('test.vd_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;

  set local role anon;
  begin
    perform mark_my_attendance(v_activity, v_today - 1);
    raise exception 'FALHOU: anon executed mark_my_attendance';
  exception when insufficient_privilege then
    null;
  end;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

rollback to savepoint antes_do_evento_de_varios_dias;

savepoint antes_do_desfazer_presenca;

-- ═════ undo a pending attendance (REQ-023) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_maria  uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_m uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'dp-joao@example.test'),
    (v_user_m, 'dp-maria@example.test'),
    (v_user_b, 'dp-ana@example.test'),
    (v_user_p, 'dp-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Desfazer A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80231000000101', 'Rua Um, 1',
          'Pedro Lima', '69955590001', 'Marta Costa', '69955590002', 'test-undo-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Desfazer B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80231000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955590003', 'Rita Alves', '92955590004', 'test-undo-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955590005'),
    (v_club_a, v_maria, v_user_m, '69955590006'),
    (v_club_b, v_ana, v_user_b, '92955590007');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.dp_club', v_club_a::text, true);
  perform set_config('test.dp_joao', v_joao::text, true);
  perform set_config('test.dp_type', v_type_a::text, true);
  perform set_config('test.dp_user_a', v_user_a::text, true);
  perform set_config('test.dp_user_m', v_user_m::text, true);
  perform set_config('test.dp_user_b', v_user_b::text, true);
  perform set_config('test.dp_user_p', v_user_p::text, true);
end
$$;

savepoint caso_desfaz_pendente;
-- REQ-023: João marks the meeting by mistake and undoes it: 0 attendances on that day
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  select id into strict v_id from attendance
   where activity_id = v_activity and member_id = current_setting('test.dp_joao')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'undone' then
    raise exception 'FALHOU: undo answered % instead of undone', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and day = v_today - 1;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_desfaz_pendente;

savepoint caso_marca_de_novo;
-- REQ-023: João undoes the attendance and marks it again the next day: 1 pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  select id into strict v_id from attendance
   where activity_id = v_activity and member_id = current_setting('test.dp_joao')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'undone' then
    raise exception 'FALHOU: undo answered % instead of undone', v_result;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: second mark answered % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marca_de_novo;

savepoint caso_aprovada_fica;
-- REQ-023: João's attendance is already approved: it cannot be undone
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          'approved')
  returning id into v_id;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'not_pending' then
    raise exception 'FALHOU: undo answered % instead of not_pending', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and id = v_id and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovada_fica;

savepoint caso_recusada_e_cancelada_ficam;
-- REQ-023: a rejected or canceled attendance is not pending and cannot be undone
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
  v_status   text;
begin
  foreach v_status in array array['rejected', 'canceled'] loop
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          v_status)
  returning id into v_id;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'not_pending' then
    raise exception 'FALHOU: undo answered % instead of not_pending', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and id = v_id and status = v_status;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
  end loop;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusada_e_cancelada_ficam;

savepoint caso_outro_associado;
-- REQ-023: Maria, of the same Club, cannot undo João's pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          'pending')
  returning id into v_id;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_m'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'not_pending' then
    raise exception 'FALHOU: undo answered % instead of not_pending', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and id = v_id and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_associado;

savepoint caso_outro_clube;
-- REQ-023: a member of another Club cannot undo the pending attendance
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          'pending')
  returning id into v_id;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_b'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'not_pending' then
    raise exception 'FALHOU: undo answered % instead of not_pending', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and id = v_id and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_diretoria_sem_acesso;
-- REQ-023: a board user without member access cannot undo through the member function
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          'pending')
  returning id into v_id;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_p'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(v_id);
  if v_result is distinct from 'not_pending' then
    raise exception 'FALHOU: undo answered % instead of not_pending', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity and id = v_id and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_sem_acesso;

savepoint caso_id_inexistente;
-- REQ-023: a missing attendance gets the same answer
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          'pending')
  returning id into v_id;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dp_user_a'))::text, true);
  set local role authenticated;
  v_result := undo_my_attendance(gen_random_uuid());
  if v_result is distinct from 'not_pending' then
    raise exception 'FALHOU: undo answered % instead of not_pending', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_id_inexistente;

savepoint caso_anonimo;
-- REQ-023: without login no attendance may be undone
do $$
declare
  v_today    date := club_today(current_setting('test.dp_club')::uuid);
  v_activity uuid;
  v_id       uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.dp_club')::uuid, current_setting('test.dp_type')::uuid,
          'Reunião marcada por engano', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.dp_club')::uuid, v_activity, current_setting('test.dp_joao')::uuid, v_today - 1,
          'pending')
  returning id into v_id;
  set local role anon;
  begin
    perform undo_my_attendance(v_id);
    raise exception 'FALHOU: anon executed undo_my_attendance';
  exception when insufficient_privilege then
    null;
  end;
  reset role;
  select count(*) into v_count from attendance where activity_id = v_activity;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendances instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

rollback to savepoint antes_do_desfazer_presenca;

savepoint antes_da_presenca_por_dia;

-- ═════ one attendance per activity day (REQ-024) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_maria  uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_m uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'ud-joao@example.test'),
    (v_user_m, 'ud-maria@example.test'),
    (v_user_b, 'ud-ana@example.test'),
    (v_user_p, 'ud-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Um Por Dia A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80241000000101', 'Rua Um, 1',
          'Pedro Lima', '69955660001', 'Marta Costa', '69955660002', 'test-one-day-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Um Por Dia B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80241000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955660003', 'Rita Alves', '92955660004', 'test-one-day-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955660005'),
    (v_club_a, v_maria, v_user_m, '69955660006'),
    (v_club_b, v_ana, v_user_b, '92955660007');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.ud_club', v_club_a::text, true);
  perform set_config('test.ud_joao', v_joao::text, true);
  perform set_config('test.ud_ana', v_ana::text, true);
  perform set_config('test.ud_type', v_type_a::text, true);
  perform set_config('test.ud_user_a', v_user_a::text, true);
  perform set_config('test.ud_user_m', v_user_m::text, true);
  perform set_config('test.ud_user_b', v_user_b::text, true);
  perform set_config('test.ud_user_p', v_user_p::text, true);
end
$$;

savepoint caso_diretoria_ja_lancou;
-- REQ-024: the board already registered João in the meeting, João tries to mark it: 1 attendance, no new one
do $$
declare
  v_today    date := club_today(current_setting('test.ud_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ud_club')::uuid, current_setting('test.ud_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.ud_club')::uuid, v_activity, current_setting('test.ud_joao')::uuid, v_today - 1,
          'approved');
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'already_marked' then
    raise exception 'FALHOU: mark answered % instead of already_marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 1 and member_id = current_setting('test.ud_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 1 and member_id = current_setting('test.ud_joao')::uuid and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_ja_lancou;

savepoint caso_um_por_dia_da_campanha;
-- REQ-024: three-day campaign, the board registered João on the first day, João marks the other two: 3 attendances, 1 per day
do $$
declare
  v_today    date := club_today(current_setting('test.ud_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ud_club')::uuid, current_setting('test.ud_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.ud_club')::uuid, v_activity, current_setting('test.ud_joao')::uuid, v_today - 2,
          'approved');
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.ud_joao')::uuid;
  if v_count <> 3 then
    raise exception 'FALHOU: % instead of 3', v_count;
  end if;
  select count(distinct day) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.ud_joao')::uuid;
  if v_count <> 3 then
    raise exception 'FALHOU: % instead of 3', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_um_por_dia_da_campanha;

savepoint caso_pendente_repetida;
-- REQ-024: João already marked the day and it is pending, he tries to mark it again: 1 attendance
do $$
declare
  v_today    date := club_today(current_setting('test.ud_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ud_club')::uuid, current_setting('test.ud_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'already_marked' then
    raise exception 'FALHOU: mark answered % instead of already_marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.ud_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.ud_joao')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendente_repetida;

savepoint caso_outro_associado;
-- REQ-024: João's attendance does not stop Maria, of the same Club, from marking the same day
do $$
declare
  v_today    date := club_today(current_setting('test.ud_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ud_club')::uuid, current_setting('test.ud_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.ud_club')::uuid, v_activity, current_setting('test.ud_joao')::uuid, v_today - 1,
          'approved');
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_m'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 1;
  if v_count <> 2 then
    raise exception 'FALHOU: % instead of 2', v_count;
  end if;
  select count(distinct member_id) into v_count from attendance
   where activity_id = v_activity and day = v_today - 1;
  if v_count <> 2 then
    raise exception 'FALHOU: % instead of 2', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_associado;

savepoint caso_outro_clube;
-- REQ-024: a member of another Club gets no hint of João's attendance and saves nothing
do $$
declare
  v_today    date := club_today(current_setting('test.ud_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ud_club')::uuid, current_setting('test.ud_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.ud_club')::uuid, v_activity, current_setting('test.ud_joao')::uuid, v_today - 1,
          'approved');
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ud_user_b'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: mark answered % instead of activity_not_found', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.ud_ana')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_anonimo;
-- REQ-024: without login no attendance may be marked
do $$
declare
  v_today    date := club_today(current_setting('test.ud_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.ud_club')::uuid, current_setting('test.ud_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  set local role anon;
  begin
    perform mark_my_attendance(v_activity, v_today - 1);
    raise exception 'FALHOU: anon executed mark_my_attendance';
  exception when insufficient_privilege then
    null;
  end;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

rollback to savepoint antes_da_presenca_por_dia;

savepoint antes_da_presenca_recusada;

-- ═════ a rejected attendance stays rejected (REQ-025) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_maria  uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_m uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'rc-joao@example.test'),
    (v_user_m, 'rc-maria@example.test'),
    (v_user_b, 'rc-ana@example.test'),
    (v_user_p, 'rc-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Presença Recusada A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80251000000101', 'Rua Um, 1',
          'Pedro Lima', '69955771001', 'Marta Costa', '69955771002', 'test-rejected-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Presença Recusada B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80251000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955771003', 'Rita Alves', '92955771004', 'test-rejected-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955771005'),
    (v_club_a, v_maria, v_user_m, '69955771006'),
    (v_club_b, v_ana, v_user_b, '92955771007');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.rc_club', v_club_a::text, true);
  perform set_config('test.rc_joao', v_joao::text, true);
  perform set_config('test.rc_ana', v_ana::text, true);
  perform set_config('test.rc_type', v_type_a::text, true);
  perform set_config('test.rc_user_a', v_user_a::text, true);
  perform set_config('test.rc_user_m', v_user_m::text, true);
  perform set_config('test.rc_user_b', v_user_b::text, true);
  perform set_config('test.rc_user_p', v_user_p::text, true);
end
$$;

savepoint caso_recusada_nao_volta;
-- REQ-025: João's attendance in last week's meeting was rejected, he tries to mark it within the deadline: 0 new attendances
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Reunião do dia', v_today - 7, v_today - 7, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 7,
          'rejected');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rc_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 7);
  if v_result is distinct from 'rejected' then
    raise exception 'FALHOU: mark answered % instead of rejected', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and day = v_today - 7 and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and status = 'pending';
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusada_nao_volta;

savepoint caso_outro_dia_da_campanha;
-- REQ-025: rejected on the first day of a campaign, João still marks the next day
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Campanha do agasalho', v_today - 2, v_today, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 2,
          'rejected');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rc_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid;
  if v_count <> 2 then
    raise exception 'FALHOU: % instead of 2', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and day = v_today - 2 and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and day = v_today - 1 and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_dia_da_campanha;

savepoint caso_outro_associado;
-- REQ-025: João's rejection does not stop Maria, of the same Club, from marking the same day
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Reunião do dia', v_today - 7, v_today - 7, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 7,
          'rejected');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rc_user_m'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 7);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: mark answered % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity;
  if v_count <> 2 then
    raise exception 'FALHOU: % instead of 2', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and day = v_today - 7 and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_associado;

savepoint caso_pendente_continua_repetida;
-- REQ-025: a pending day is answered as already marked, not as rejected
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Reunião do dia', v_today - 7, v_today - 7, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 7,
          'pending');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rc_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 7);
  if v_result is distinct from 'already_marked' then
    raise exception 'FALHOU: mark answered % instead of already_marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendente_continua_repetida;

savepoint caso_prazo_vencido;
-- REQ-025: rejected attendance after the deadline: the deadline is answered first
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Reunião do dia', v_today - 40, v_today - 40, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 40,
          'rejected');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rc_user_a'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 40);
  if v_result is distinct from 'deadline_passed' then
    raise exception 'FALHOU: mark answered % instead of deadline_passed', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_prazo_vencido;

savepoint caso_outro_clube;
-- REQ-025: a member of another Club gets no hint of João's rejection and saves nothing
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Reunião do dia', v_today - 7, v_today - 7, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 7,
          'rejected');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rc_user_b'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(v_activity, v_today - 7);
  if v_result is distinct from 'activity_not_found' then
    raise exception 'FALHOU: mark answered % instead of activity_not_found', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_ana')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and member_id = current_setting('test.rc_joao')::uuid and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_anonimo;
-- REQ-025: without login no attendance may be marked on a rejected day
do $$
declare
  v_today    date := club_today(current_setting('test.rc_club')::uuid);
  v_activity uuid;
  v_result   text;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.rc_club')::uuid, current_setting('test.rc_type')::uuid,
          'Reunião do dia', v_today - 7, v_today - 7, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rc_club')::uuid, v_activity, current_setting('test.rc_joao')::uuid, v_today - 7,
          'rejected');
  set local role anon;
  begin
    perform mark_my_attendance(v_activity, v_today - 7);
    raise exception 'FALHOU: anon executed mark_my_attendance';
  exception when insufficient_privilege then
    null;
  end;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = v_activity;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = v_activity and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

rollback to savepoint antes_da_presenca_recusada;

savepoint antes_das_minhas_presencas;

-- ═════ the member reads their own attendances (REQ-027) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_maria  uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_m uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'mp-joao@example.test'),
    (v_user_m, 'mp-maria@example.test'),
    (v_user_b, 'mp-ana@example.test'),
    (v_user_p, 'mp-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Minhas Presenças A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000101', 'Rua Um, 1',
          'Pedro Lima', '69955781001', 'Marta Costa', '69955781002', 'test-my-attendances-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Minhas Presenças B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000102', 'Rua Dois, 2',
          'Paulo Reis', '92955781003', 'Rita Alves', '92955781004', 'test-my-attendances-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955781005'),
    (v_club_a, v_maria, v_user_m, '69955781006'),
    (v_club_b, v_ana, v_user_b, '92955781007');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.mp_club', v_club_a::text, true);
  perform set_config('test.mp_joao', v_joao::text, true);
  perform set_config('test.mp_board', v_board::text, true);
  perform set_config('test.mp_ana', v_ana::text, true);
  perform set_config('test.mp_type', v_type_a::text, true);
  perform set_config('test.mp_user_a', v_user_a::text, true);
  perform set_config('test.mp_user_m', v_user_m::text, true);
  perform set_config('test.mp_user_b', v_user_b::text, true);
  perform set_config('test.mp_user_p', v_user_p::text, true);
end
$$;

savepoint caso_anonimo_nao_le;
-- REQ-027: without login nobody reads attendances
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1,
          'approved');
  set local role anon;
  begin
    perform my_attendances(21, 0);
    raise exception 'FALHOU: anon executed my_attendances';
  exception when insufficient_privilege then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_nao_le;

savepoint caso_quarenta_e_cinco;
-- REQ-027: João with 45 attendances reads them 20 by 20 (one extra to know there are more), newest first
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
  v_days     date[];
  v_expected date[];
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Campanha longa', v_today - 44, v_today, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  select current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - i,
         'approved'
    from generate_series(0, 44) i;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 21 then
    raise exception 'FALHOU: % instead of 21', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 20);
  if v_count <> 21 then
    raise exception 'FALHOU: % instead of 21', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 40);
  if v_count <> 5 then
    raise exception 'FALHOU: % instead of 5', v_count;
  end if;
  select array_agg(m.day order by m.position) into v_days
    from my_attendances(21, 0) with ordinality
      as m (id, activity_id, member_id, activity_name, day, status, points, created_at, position);
  select array_agg(v_today - i order by i) into v_expected from generate_series(0, 20) i;
  if v_days is distinct from v_expected then
    raise exception 'FALHOU: wrong first page: %', v_days;
  end if;
  select array_agg(m.day order by m.position) into v_days
    from my_attendances(21, 40) with ordinality
      as m (id, activity_id, member_id, activity_name, day, status, points, created_at, position);
  select array_agg(v_today - i order by i) into v_expected from generate_series(40, 44) i;
  if v_days is distinct from v_expected then
    raise exception 'FALHOU: wrong last page: %', v_days;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_quarenta_e_cinco;

savepoint caso_vinte;
-- REQ-027: João with 20 attendances: 20 rows, nothing more to show
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Campanha longa', v_today - 19, v_today, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  select current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - i,
         'approved'
    from generate_series(0, 19) i;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 20 then
    raise exception 'FALHOU: % instead of 20', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_vinte;

savepoint caso_vinte_e_uma;
-- REQ-027: João with 21 attendances: 21 rows, so there is one more to show
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Campanha longa', v_today - 20, v_today, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  select current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - i,
         'approved'
    from generate_series(0, 20) i;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 21 then
    raise exception 'FALHOU: % instead of 21', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_vinte_e_uma;

savepoint caso_todos_os_anos;
-- REQ-027: attendances of every year come from the newest to the oldest
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
  v_names    text[];
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião antiga', v_today - 800, v_today - 800, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 800,
          'approved');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião recente', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1,
          'approved');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select array_agg(m.activity_name order by m.position) into v_names
    from my_attendances(21, 0) with ordinality
      as m (id, activity_id, member_id, activity_name, day, status, points, created_at, position);
  if v_names is distinct from array['Reunião recente', 'Reunião antiga'] then
    raise exception 'FALHOU: wrong order: %', v_names;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_todos_os_anos;

savepoint caso_lancada_pela_diretoria;
-- REQ-027: the board registered João's attendance: 1 approved attendance in his list
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_p'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, day)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1);
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0) where activity_id = v_activity and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_lancada_pela_diretoria;

savepoint caso_fora_da_lista_de_eventos;
-- REQ-027: the meeting of 76 days ago left the activity list and stays in my attendances, approved, 10 points
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião de 5 de agosto', v_today - 76, v_today - 76, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 76,
          'approved');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from member_activities() where id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0)
   where activity_id = v_activity and member_id = current_setting('test.mp_joao')::uuid
     and activity_name = 'Reunião de 5 de agosto' and day = v_today - 76 and status = 'approved' and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_fora_da_lista_de_eventos;

savepoint caso_todas_as_situacoes;
-- REQ-027: pending, rejected and canceled attendances also appear, even of a canceled activity
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
  v_other    uuid;
  v_third    uuid;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião pendente', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião recusada', v_today - 2, v_today - 2, 10)
  returning id into v_other;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_other, current_setting('test.mp_joao')::uuid, v_today - 2,
          'rejected');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião cancelada', v_today - 3, v_today - 3, 10)
  returning id into v_third;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_third, current_setting('test.mp_joao')::uuid, v_today - 3,
          'canceled');
  update activity set canceled_at = now() where id = v_third;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 3 then
    raise exception 'FALHOU: % instead of 3', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0) where status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0) where status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0) where status = 'canceled';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_todas_as_situacoes;

savepoint caso_outro_associado;
-- REQ-027: neither Maria (same club) nor Ana (club B) reads João's attendances
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1,
          'approved');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_m'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_b'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_associado;

savepoint caso_diretoria_sem_acesso_de_associado;
-- REQ-027: the board without a member access reads no attendance here, not even its own
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1,
          'approved');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião da diretoria', v_today - 2, v_today - 2, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_board')::uuid, v_today - 2,
          'approved');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_p'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_sem_acesso_de_associado;

savepoint caso_limite_negativo;
-- REQ-027: a negative limit or offset returns nothing, without error
do $$
declare
  v_today    date := club_today(current_setting('test.mp_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mp_club')::uuid, v_activity, current_setting('test.mp_joao')::uuid, v_today - 1,
          'approved');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(-1, -5);
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, -5);
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_limite_negativo;

rollback to savepoint antes_das_minhas_presencas;

savepoint antes_do_filtro_das_presencas;

-- ═════ the member filters their own attendances by status (REQ-028) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_maria  uuid;
  v_ana    uuid;
  v_board  uuid;
  v_type_a uuid;
  v_user_a uuid := gen_random_uuid();
  v_user_m uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'mf-joao@example.test'),
    (v_user_m, 'mf-maria@example.test'),
    (v_user_b, 'mf-ana@example.test'),
    (v_user_p, 'mf-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Filtro Presenças A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000201', 'Rua Um, 1',
          'Pedro Lima', '69955781001', 'Marta Costa', '69955781002', 'test-my-attendances-filter-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Filtro Presenças B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000202', 'Rua Dois, 2',
          'Paulo Reis', '92955781003', 'Rita Alves', '92955781004', 'test-my-attendances-filter-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955781005'),
    (v_club_a, v_maria, v_user_m, '69955781006'),
    (v_club_b, v_ana, v_user_b, '92955781007');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  perform set_config('test.mf_club', v_club_a::text, true);
  perform set_config('test.mf_joao', v_joao::text, true);
  perform set_config('test.mf_board', v_board::text, true);
  perform set_config('test.mf_ana', v_ana::text, true);
  perform set_config('test.mf_type', v_type_a::text, true);
  perform set_config('test.mf_user_a', v_user_a::text, true);
  perform set_config('test.mf_user_m', v_user_m::text, true);
  perform set_config('test.mf_user_b', v_user_b::text, true);
  perform set_config('test.mf_user_p', v_user_p::text, true);
end
$$;

savepoint caso_anonimo_nao_filtra;
-- REQ-028: without login nobody filters attendances
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  set local role anon;
  begin
    perform my_attendances(21, 0, 'pending');
    raise exception 'FALHOU: anon executed my_attendances';
  exception when insufficient_privilege then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_nao_filtra;

savepoint caso_filtro_pendentes;
-- REQ-028: João with 2 pending attendances chooses "Pendentes": 2 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente um', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente dois', v_today - 2, v_today - 2, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 2,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião aprovada', v_today - 3, v_today - 3, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 3,
          'approved');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião cancelada', v_today - 4, v_today - 4, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 4,
          'canceled');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'pending');
  if v_count <> 2 then
    raise exception 'FALHOU: % instead of 2', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0, 'pending') where status = 'pending';
  if v_count <> 2 then
    raise exception 'FALHOU: % instead of 2', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_pendentes;

savepoint caso_filtro_canceladas;
-- REQ-028: João chooses "Canceladas", with the meeting of 08/12 canceled: 1 attendance, the one of 08/12
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião de 12 de agosto', date '2026-08-12', date '2026-08-12', 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, date '2026-08-12',
          'canceled');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, date '2026-08-05',
          'approved');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'canceled');
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0, 'canceled') where day = date '2026-08-12' and activity_name = 'Reunião de 12 de agosto';
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_canceladas;

savepoint caso_filtro_sem_recusadas;
-- REQ-028: João without a rejected attendance chooses "Recusadas": 0 attendances
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente um', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente dois', v_today - 2, v_today - 2, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 2,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião aprovada', v_today - 3, v_today - 3, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 3,
          'approved');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião cancelada', v_today - 4, v_today - 4, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 4,
          'canceled');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'rejected');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_sem_recusadas;

savepoint caso_filtro_todas;
-- REQ-028: without a status every attendance comes, as in "Todas"
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente um', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente dois', v_today - 2, v_today - 2, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 2,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião aprovada', v_today - 3, v_today - 3, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 3,
          'approved');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião cancelada', v_today - 4, v_today - 4, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 4,
          'canceled');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, null);
  if v_count <> 4 then
    raise exception 'FALHOU: % instead of 4', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0);
  if v_count <> 4 then
    raise exception 'FALHOU: % instead of 4', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_todas;

savepoint caso_filtro_invalido;
-- REQ-028: a status outside the known ones returns nothing, without error
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente um', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião pendente dois', v_today - 2, v_today - 2, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 2,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião aprovada', v_today - 3, v_today - 3, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 3,
          'approved');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião cancelada', v_today - 4, v_today - 4, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 4,
          'canceled');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'qualquer');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_invalido;

savepoint caso_filtro_so_do_dono;
-- REQ-028: neither Maria (same club) nor Ana (club B) reads João's pending attendances
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_m'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'pending');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_b'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'pending');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'pending');
  if v_count <> 1 then
    raise exception 'FALHOU: % instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_so_do_dono;

savepoint caso_filtro_paginado;
-- REQ-028: the pages count only the attendances of the chosen status
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Campanha longa', v_today - 27, v_today, 10)
  returning id into v_activity;
  -- The 3 newest days are pending, so filtering after paging would shorten the first page.
  insert into attendance (club_id, activity_id, member_id, day, status)
  select current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - i,
         case when i < 3 then 'pending' else 'approved' end
    from generate_series(0, 27) i;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, 'approved');
  if v_count <> 21 then
    raise exception 'FALHOU: % instead of 21', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 20, 'approved');
  if v_count <> 5 then
    raise exception 'FALHOU: % instead of 5', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_filtro_paginado;

savepoint caso_diretoria_sem_acesso_filtra;
-- REQ-028: the board without a member access reads no attendance with any filter
do $$
declare
  v_today    date := club_today(current_setting('test.mf_club')::uuid);
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião do dia', v_today - 1, v_today - 1, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_joao')::uuid, v_today - 1,
          'pending');
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (current_setting('test.mf_club')::uuid, current_setting('test.mf_type')::uuid,
          'Reunião da diretoria', v_today - 2, v_today - 2, 10)
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.mf_club')::uuid, v_activity, current_setting('test.mf_board')::uuid, v_today - 2,
          'pending');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mf_user_p'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0, null);
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0, 'pending');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0, 'approved');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0, 'rejected');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
  select count(*) into v_count from my_attendances(21, 0, 'canceled');
  if v_count <> 0 then
    raise exception 'FALHOU: % instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_sem_acesso_filtra;

rollback to savepoint antes_do_filtro_das_presencas;

savepoint antes_do_extrato_so_aprovadas;

-- ═════ the open statement and ranking list only approved attendances (REQ-031) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_ana      uuid;
  v_type_a   uuid;
  v_activity uuid;
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'sa-joao@example.test'),
    (v_user_b, 'sa-ana@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Extrato A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000121', 'Rua Um, 1',
          'Pedro Lima', '69955783001', 'Marta Costa', '69955783002', 'test-statement-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Extrato B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000122', 'Rua Dois, 2',
          'Paulo Reis', '92955783003', 'Rita Alves', '92955783004', 'test-statement-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955783005'),
    (v_club_b, v_ana, v_user_b, '92955783006');

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_activity;

  perform set_config('test.sa_club', v_club_a::text, true);
  perform set_config('test.sa_joao', v_joao::text, true);
  perform set_config('test.sa_activity', v_activity::text, true);
  perform set_config('test.sa_year', lions_year(date '2026-08-05')::text, true);
  perform set_config('test.sa_user_a', v_user_a::text, true);
  perform set_config('test.sa_user_b', v_user_b::text, true);
end
$$;

savepoint caso_extrato_pendente;
-- REQ-031: João's attendance on 08/05 is pending: 1 item in "My attendances", 0 items in the open statement
do $$
declare
  v_count          int;
  v_points         int;
  v_participations int;
begin
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.sa_club')::uuid, current_setting('test.sa_activity')::uuid,
          current_setting('test.sa_joao')::uuid, date '2026-08-05', 'pending');
  set local role anon;
  select count(*) into v_count
    from public_statement('test-statement-a', current_setting('test.sa_year')::int, current_setting('test.sa_joao')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: public_statement returned % row(s) instead of 0', v_count;
  end if;
  select points, participations into strict v_points, v_participations
    from public_ranking('test-statement-a', current_setting('test.sa_year')::int)
   where member_id = current_setting('test.sa_joao')::uuid;
  if v_points <> 0 or v_participations <> 0 then
    raise exception 'FALHOU: ranking gave % points and % participations instead of 0 and 0',
      v_points, v_participations;
  end if;
  reset role;
  select count(*) into v_count
    from member_statement(current_setting('test.sa_joao')::uuid, current_setting('test.sa_year')::int);
  if v_count <> 0 then
    raise exception 'FALHOU: member_statement returned % row(s) instead of 0', v_count;
  end if;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sa_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(20, 0);
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count from my_attendances(20, 0) where status = 'pending' and day = date '2026-08-05';
  if v_count <> 1 then
    raise exception 'FALHOU: the pending attendance of 08/05 is missing';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_extrato_pendente;

savepoint caso_extrato_recusada;
-- REQ-031: a rejected attendance of an active activity is out of the open statement and ranking
do $$
declare
  v_count          int;
  v_points         int;
  v_participations int;
begin
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.sa_club')::uuid, current_setting('test.sa_activity')::uuid,
          current_setting('test.sa_joao')::uuid, date '2026-08-05', 'rejected');
  set local role anon;
  select count(*) into v_count
    from public_statement('test-statement-a', current_setting('test.sa_year')::int, current_setting('test.sa_joao')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: public_statement returned % row(s) instead of 0', v_count;
  end if;
  select points, participations into strict v_points, v_participations
    from public_ranking('test-statement-a', current_setting('test.sa_year')::int)
   where member_id = current_setting('test.sa_joao')::uuid;
  if v_points <> 0 or v_participations <> 0 then
    raise exception 'FALHOU: ranking gave % points and % participations instead of 0 and 0',
      v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_extrato_recusada;

savepoint caso_extrato_cancelada;
-- REQ-031: a canceled attendance of an active activity is out of the open statement and ranking
do $$
declare
  v_count          int;
  v_points         int;
  v_participations int;
begin
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.sa_club')::uuid, current_setting('test.sa_activity')::uuid,
          current_setting('test.sa_joao')::uuid, date '2026-08-05', 'canceled');
  set local role anon;
  select count(*) into v_count
    from public_statement('test-statement-a', current_setting('test.sa_year')::int, current_setting('test.sa_joao')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: public_statement returned % row(s) instead of 0', v_count;
  end if;
  select points, participations into strict v_points, v_participations
    from public_ranking('test-statement-a', current_setting('test.sa_year')::int)
   where member_id = current_setting('test.sa_joao')::uuid;
  if v_points <> 0 or v_participations <> 0 then
    raise exception 'FALHOU: ranking gave % points and % participations instead of 0 and 0',
      v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_extrato_cancelada;

savepoint caso_extrato_aprovada;
-- REQ-031: João's attendance on 08/05 is approved, worth 10 points: 1 item in the open statement, 10 points
do $$
declare
  v_count          int;
  v_points         int;
  v_participations int;
begin
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.sa_club')::uuid, current_setting('test.sa_activity')::uuid,
          current_setting('test.sa_joao')::uuid, date '2026-08-05', 'approved');
  set local role anon;
  select count(*) into v_count
    from public_statement('test-statement-a', current_setting('test.sa_year')::int, current_setting('test.sa_joao')::uuid);
  if v_count <> 1 then
    raise exception 'FALHOU: public_statement returned % row(s) instead of 1', v_count;
  end if;
  select points into strict v_points
    from public_statement('test-statement-a', current_setting('test.sa_year')::int,
                          current_setting('test.sa_joao')::uuid);
  if v_points <> 10 then
    raise exception 'FALHOU: statement gave % points instead of 10', v_points;
  end if;
  select points, participations into strict v_points, v_participations
    from public_ranking('test-statement-a', current_setting('test.sa_year')::int)
   where member_id = current_setting('test.sa_joao')::uuid;
  if v_points <> 10 or v_participations <> 1 then
    raise exception 'FALHOU: ranking gave % points and % participations instead of 10 and 1',
      v_points, v_participations;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_extrato_aprovada;

savepoint caso_extrato_outro_clube;
-- REQ-031: a member of another club does not read João's attendance
do $$
declare
  v_count int;
begin
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.sa_club')::uuid, current_setting('test.sa_activity')::uuid,
          current_setting('test.sa_joao')::uuid, date '2026-08-05', 'pending');
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sa_user_b'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(20, 0);
  if v_count <> 0 then
    raise exception 'FALHOU: another club read % attendance(s) of João', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_extrato_outro_clube;

savepoint caso_extrato_slug_errado;
-- REQ-031: an anonymous visitor with a wrong slug gets an empty statement
do $$
declare
  v_count int;
begin
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.sa_club')::uuid, current_setting('test.sa_activity')::uuid,
          current_setting('test.sa_joao')::uuid, date '2026-08-05', 'approved');
  set local role anon;
  select count(*) into v_count
    from public_statement('test-statement-unknown', current_setting('test.sa_year')::int, current_setting('test.sa_joao')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: public_statement returned % row(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_extrato_slug_errado;

rollback to savepoint antes_do_extrato_so_aprovadas;

savepoint antes_das_presencas_pendentes;

-- ═════ only the board of the club reads its pending attendances (REQ-034) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a      uuid;
  v_club_b      uuid;
  v_joao        uuid;
  v_maria       uuid;
  v_board_a     uuid;
  v_board_b     uuid;
  v_type_a      uuid;
  v_meeting     uuid;
  v_campaign    uuid;
  v_user_joao   uuid := gen_random_uuid();
  v_user_a      uuid := gen_random_uuid();
  v_user_b      uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'pa-joao@example.test'),
    (v_user_a, 'pa-board-a@example.test'),
    (v_user_b, 'pa-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Pendências A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000301', 'Rua Um, 1',
          'Pedro Lima', '69955784001', 'Marta Costa', '69955784002', 'test-pending-approvals-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Pendências B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000302', 'Rua Dois, 2',
          'Paulo Reis', '92955784003', 'Rita Alves', '92955784004', 'test-pending-approvals-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Rocha') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955784005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_meeting;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Campanha de 9 de agosto', date '2026-08-09', date '2026-08-09', 10)
  returning id into v_campaign;

  insert into attendance (club_id, activity_id, member_id, day, status) values
    (v_club_a, v_meeting, v_joao, date '2026-08-05', 'pending'),
    (v_club_a, v_campaign, v_joao, date '2026-08-09', 'pending'),
    (v_club_a, v_meeting, v_maria, date '2026-08-05', 'approved');

  perform set_config('test.pa_club', v_club_a::text, true);
  perform set_config('test.pa_user_joao', v_user_joao::text, true);
  perform set_config('test.pa_user_a', v_user_a::text, true);
  perform set_config('test.pa_user_b', v_user_b::text, true);
end
$$;

savepoint caso_pendentes_diretoria;
-- REQ-034: the board of Club A reads its 2 pending attendances with member and activity; the approved one is out
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pa_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_count
    from attendance a
    join member m on m.id = a.member_id
    join activity v on v.id = a.activity_id
   where a.status = 'pending';
  if v_count <> 2 then
    raise exception 'FALHOU: the board read % pending attendance(s) instead of 2', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendentes_diretoria;

savepoint caso_pendentes_outro_clube;
-- REQ-034: the board of Club B reads 0 pending attendances of Club A
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pa_user_b'))::text, true);
  set local role authenticated;
  select count(*) into v_count
    from attendance a
    join member m on m.id = a.member_id
    join activity v on v.id = a.activity_id
   where a.status = 'pending'
     and a.club_id = current_setting('test.pa_club')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: another board read % attendance(s) of Club A', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendentes_outro_clube;

savepoint caso_pendentes_associado;
-- REQ-034: João, with member access only, reads 0 rows of the attendance table
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pa_user_joao'))::text, true);
  set local role authenticated;
  select count(*) into v_count from attendance;
  if v_count <> 0 then
    raise exception 'FALHOU: a member read % row(s) of attendance', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendentes_associado;

savepoint caso_pendentes_anonimo;
-- REQ-034: an anonymous visitor reads no pending attendance
do $$
declare
  v_count int;
begin
  set local role anon;
  begin
    select count(*) into v_count from attendance where status = 'pending';
  exception when insufficient_privilege then
    v_count := 0;
  end;
  if v_count <> 0 then
    raise exception 'FALHOU: an anonymous visitor read % pending attendance(s)', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendentes_anonimo;

rollback to savepoint antes_das_presencas_pendentes;

savepoint antes_de_aprovar_presencas;

-- ═════ the board of the club approves its pending attendances (REQ-035) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_joao      uuid;
  v_member    uuid;
  v_board_a   uuid;
  v_board_b   uuid;
  v_type_a    uuid;
  v_meeting   uuid;
  v_campaign  uuid;
  v_joao_att  uuid;
  v_user_joao uuid := gen_random_uuid();
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'approve-joao@example.test'),
    (v_user_a, 'approve-board-a@example.test'),
    (v_user_b, 'approve-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Aprovação A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000351', 'Rua Um, 1',
          'Pedro Lima', '69955785001', 'Marta Costa', '69955785002', 'test-approve-attendances-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Aprovação B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000352', 'Rua Dois, 2',
          'Paulo Reis', '92955785003', 'Rita Alves', '92955785004', 'test-approve-attendances-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955785005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_meeting;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Campanha de 9 de agosto', date '2026-08-09', date '2026-08-09', 10)
  returning id into v_campaign;

  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting, v_joao, date '2026-08-05', 'pending')
  returning id into v_joao_att;
  for i in 1..24 loop
    insert into member (club_id, first_name, last_name) values (v_club_a, 'Associado', 'Número ' || i)
    returning id into v_member;
    insert into attendance (club_id, activity_id, member_id, day, status)
    values (v_club_a, v_meeting, v_member, date '2026-08-05', 'pending');
  end loop;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_campaign, v_joao, date '2026-08-09', 'pending');

  perform set_config('test.ap2_club', v_club_a::text, true);
  perform set_config('test.ap2_meeting', v_meeting::text, true);
  perform set_config('test.ap2_campaign', v_campaign::text, true);
  perform set_config('test.ap2_joao', v_joao::text, true);
  perform set_config('test.ap2_joao_att', v_joao_att::text, true);
  perform set_config('test.ap2_user_joao', v_user_joao::text, true);
  perform set_config('test.ap2_user_a', v_user_a::text, true);
  perform set_config('test.ap2_user_b', v_user_b::text, true);
end
$$;

savepoint caso_aprovar_todas;
-- REQ-035: 25 pending of the 05/08 meeting and the board approves all: 25 approved, 0 pending of 05/08
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap2_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 25 then
    raise exception 'FALHOU: the board approved % attendance(s) instead of 25', v_rows;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'approved';
  if v_count <> 25 then
    raise exception 'FALHOU: % approved attendance(s) instead of 25', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  if v_count <> 0 then
    raise exception 'FALHOU: % pending attendance(s) instead of 0', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_campaign')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: % pending attendance(s) instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovar_todas;

savepoint caso_aprovar_uma;
-- REQ-035: the board approves only João's attendance: 1 approved, 24 pending
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap2_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where id = current_setting('test.ap2_joao_att')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 1 then
    raise exception 'FALHOU: the board approved % attendance(s) instead of 1', v_rows;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: % approved attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  if v_count <> 24 then
    raise exception 'FALHOU: % pending attendance(s) instead of 24', v_count;
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.ap2_club')::uuid, 2026)
   where member_id = current_setting('test.ap2_joao')::uuid and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: João did not get 10 points';
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.ap2_club')::uuid, 2026)
   where member_id <> current_setting('test.ap2_joao')::uuid and points <> 0;
  if v_count <> 0 then
    raise exception 'FALHOU: % other member(s) got points', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovar_uma;

savepoint caso_aprovar_outro_clube;
-- REQ-035: the board of Club B approves 0 attendances of Club A
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap2_user_b'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: another board approved % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  if v_count <> 25 then
    raise exception 'FALHOU: % pending attendance(s) instead of 25', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovar_outro_clube;

savepoint caso_aprovar_associado;
-- REQ-035: João, with member access only, approves 0 attendances
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap2_user_joao'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: a member approved % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  if v_count <> 25 then
    raise exception 'FALHOU: % pending attendance(s) instead of 25', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovar_associado;

savepoint caso_aprovar_anonimo;
-- REQ-035: an anonymous visitor approves nothing
do $$
declare
  v_rows  int;
  v_count int;
begin
  set local role anon;
  begin
    update attendance set status = 'approved'
     where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
    get diagnostics v_rows = row_count;
  exception when insufficient_privilege then
    v_rows := 0;
  end;
  if v_rows <> 0 then
    raise exception 'FALHOU: an anonymous visitor approved % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid and status = 'pending';
  if v_count <> 25 then
    raise exception 'FALHOU: % pending attendance(s) instead of 25', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovar_anonimo;

savepoint caso_transicao_proibida;
-- REQ-035: a decided attendance does not go back: approved to pending and canceled to approved are refused
do $$
declare
  v_activity uuid;
  v_approved uuid;
  v_canceled uuid;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  select club_id, activity_type_id, 'Reunião de 12 de agosto', date '2026-08-12', date '2026-08-12', 10
    from activity where id = current_setting('test.ap2_meeting')::uuid
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.ap2_club')::uuid, v_activity, current_setting('test.ap2_joao')::uuid,
          date '2026-08-12', 'approved')
  returning id into v_approved;
  insert into attendance (club_id, activity_id, member_id, day, status)
  select club_id, v_activity, member_id, date '2026-08-12', 'canceled'
    from attendance
   where activity_id = current_setting('test.ap2_meeting')::uuid
     and member_id <> current_setting('test.ap2_joao')::uuid
   limit 1
  returning id into v_canceled;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.ap2_user_a'))::text, true);
  set local role authenticated;
  begin
    update attendance set status = 'pending' where id = v_approved;
    raise exception 'FALHOU: an approved attendance went back to pending';
  exception when check_violation then
    null;
  end;
  begin
    update attendance set status = 'approved' where id = v_canceled;
    raise exception 'FALHOU: a canceled attendance was approved';
  exception when check_violation then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_transicao_proibida;

rollback to savepoint antes_de_aprovar_presencas;

savepoint antes_de_recusar_presenca;

-- ═════ the board of the club rejects a pending attendance (REQ-036) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_joao      uuid;
  v_other     uuid;
  v_board_a   uuid;
  v_board_b   uuid;
  v_type_a    uuid;
  v_meeting   uuid;
  v_joao_att  uuid;
  v_other_att uuid;
  v_user_joao uuid := gen_random_uuid();
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'reject-joao@example.test'),
    (v_user_a, 'reject-board-a@example.test'),
    (v_user_b, 'reject-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Recusa A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000361', 'Rua Um, 1',
          'Pedro Lima', '69955786001', 'Marta Costa', '69955786002', 'test-reject-attendance-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Recusa B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000362', 'Rua Dois, 2',
          'Paulo Reis', '92955786003', 'Rita Alves', '92955786004', 'test-reject-attendance-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Ana', 'Souza') returning id into v_other;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955786005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  -- It ends today so that member_activities still lists it (self check-in deadline).
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', greatest(date '2026-08-05', current_date), 10)
  returning id into v_meeting;

  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting, v_joao, date '2026-08-05', 'pending')
  returning id into v_joao_att;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting, v_other, date '2026-08-05', 'pending')
  returning id into v_other_att;

  perform set_config('test.rj_club', v_club_a::text, true);
  perform set_config('test.rj_meeting', v_meeting::text, true);
  perform set_config('test.rj_joao', v_joao::text, true);
  perform set_config('test.rj_other', v_other::text, true);
  perform set_config('test.rj_joao_att', v_joao_att::text, true);
  perform set_config('test.rj_other_att', v_other_att::text, true);
  perform set_config('test.rj_user_joao', v_user_joao::text, true);
  perform set_config('test.rj_user_a', v_user_a::text, true);
  perform set_config('test.rj_user_b', v_user_b::text, true);
end
$$;

savepoint caso_recusar_uma;
-- REQ-036: the board rejects João's attendance of 05/08, worth 10 points: only it becomes rejected
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 1 then
    raise exception 'FALHOU: the board rejected % attendance(s) instead of 1', v_rows;
  end if;
  select count(*) into v_count from attendance
   where id = current_setting('test.rj_joao_att')::uuid and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João is not rejected';
  end if;
  select count(*) into v_count from attendance
   where id = current_setting('test.rj_other_att')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: the other attendance did not stay pending';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusar_uma;

savepoint caso_recusada_sem_pontos;
-- REQ-036: the board rejects João's attendance of 05/08, worth 10 points: 0 points of this attendance
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 1 then
    raise exception 'FALHOU: the board rejected % attendance(s) instead of 1', v_rows;
  end if;
  update attendance set status = 'approved'
   where id = current_setting('test.rj_other_att')::uuid and status = 'pending';
  select count(*) into v_count
    from club_ranking(current_setting('test.rj_club')::uuid, 2026)
   where member_id = current_setting('test.rj_joao')::uuid and points <> 0;
  if v_count <> 0 then
    raise exception 'FALHOU: a rejected attendance counted points';
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.rj_club')::uuid, 2026)
   where member_id = current_setting('test.rj_other')::uuid and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: the approved attendance did not count 10 points';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusada_sem_pontos;

savepoint caso_recusada_para_o_associado;
-- REQ-036: João's attendance of 05/08 is rejected: João sees it as "recusada"
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_joao'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0)
   where id = current_setting('test.rj_joao_att')::uuid and day = date '2026-08-05'
     and status = 'rejected' and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: João does not see the rejected attendance in his attendances';
  end if;
  select count(*) into v_count
    from member_activities() a, jsonb_array_elements(a.attendances) item
   where a.id = current_setting('test.rj_meeting')::uuid
     and item ->> 'day' = '2026-08-05' and item ->> 'status' = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: João does not see the rejected attendance in the activities';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusada_para_o_associado;

savepoint caso_recusar_outro_clube;
-- REQ-036: the board of Club B rejects 0 attendances of Club A
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_b'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: another board rejected % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João did not stay pending';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusar_outro_clube;

savepoint caso_recusar_associado;
-- REQ-036: João, with member access only, rejects 0 attendances
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_joao'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: a member rejected % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João did not stay pending';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusar_associado;

savepoint caso_recusar_anonimo;
-- REQ-036: an anonymous visitor rejects nothing
do $$
declare
  v_rows  int;
  v_count int;
begin
  set local role anon;
  begin
    update attendance set status = 'rejected'
     where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
    get diagnostics v_rows = row_count;
  exception when insufficient_privilege then
    v_rows := 0;
  end;
  if v_rows <> 0 then
    raise exception 'FALHOU: an anonymous visitor rejected % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where id = current_setting('test.rj_joao_att')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João did not stay pending';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusar_anonimo;

savepoint caso_recusa_proibida;
-- REQ-036: only a pending attendance is rejected: approved to rejected and rejected to pending are refused
do $$
declare
  v_activity uuid;
  v_approved uuid;
  v_rejected uuid;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  select club_id, activity_type_id, 'Reunião de 12 de agosto', date '2026-08-12', date '2026-08-12', 10
    from activity where id = current_setting('test.rj_meeting')::uuid
  returning id into v_activity;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rj_club')::uuid, v_activity, current_setting('test.rj_joao')::uuid,
          date '2026-08-12', 'approved')
  returning id into v_approved;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (current_setting('test.rj_club')::uuid, v_activity, current_setting('test.rj_other')::uuid,
          date '2026-08-12', 'rejected')
  returning id into v_rejected;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rj_user_a'))::text, true);
  set local role authenticated;
  begin
    update attendance set status = 'rejected' where id = v_approved;
    raise exception 'FALHOU: an approved attendance was rejected';
  exception when check_violation then
    null;
  end;
  begin
    update attendance set status = 'pending' where id = v_rejected;
    raise exception 'FALHOU: a rejected attendance went back to pending';
  exception when check_violation then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusa_proibida;

rollback to savepoint antes_de_recusar_presenca;

savepoint antes_do_sem_aviso_ao_associado;

-- ═════ deciding an attendance sends no notice to the member (REQ-032) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a     uuid;
  v_club_b     uuid;
  v_joao       uuid;
  v_board_a    uuid;
  v_board_b    uuid;
  v_type_a     uuid;
  v_meeting_05 uuid;
  v_meeting_12 uuid;
  v_att_05     uuid;
  v_att_12     uuid;
  v_user_joao  uuid := gen_random_uuid();
  v_user_a     uuid := gen_random_uuid();
  v_user_b     uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'no-notice-joao@example.test'),
    (v_user_a, 'no-notice-board-a@example.test'),
    (v_user_b, 'no-notice-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sem Aviso A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000461', 'Rua Um, 1',
          'Pedro Lima', '69955787001', 'Marta Costa', '69955787002', 'test-no-notice-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sem Aviso B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000462', 'Rua Dois, 2',
          'Paulo Reis', '92955787003', 'Rita Alves', '92955787004', 'test-no-notice-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955787005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  -- They end today or later so that the member still sees them (self check-in deadline).
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', greatest(date '2026-08-05', current_date), 10)
  returning id into v_meeting_05;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 12 de agosto', date '2026-08-12', greatest(date '2026-08-12', current_date),
          10)
  returning id into v_meeting_12;

  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting_05, v_joao, date '2026-08-05', 'pending')
  returning id into v_att_05;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting_12, v_joao, date '2026-08-12', 'pending')
  returning id into v_att_12;

  perform set_config('test.na_meeting_05', v_meeting_05::text, true);
  perform set_config('test.na_meeting_12', v_meeting_12::text, true);
  perform set_config('test.na_joao_att_05', v_att_05::text, true);
  perform set_config('test.na_joao_att_12', v_att_12::text, true);
  perform set_config('test.na_user_joao', v_user_joao::text, true);
  perform set_config('test.na_user_a', v_user_a::text, true);
  perform set_config('test.na_user_b', v_user_b::text, true);
end
$$;

-- Row count of every table a decision must not write to: all of public but attendance and audit_log, plus the
-- history of other entities. Taken as superuser, so that RLS hides no row.
create function pg_temp.na_snapshot()
returns jsonb
language plpgsql
as $$
declare
  v_table    text;
  v_count    bigint;
  v_snapshot jsonb := '{}'::jsonb;
begin
  for v_table in
    select table_name from information_schema.tables
     where table_schema = 'public' and table_type = 'BASE TABLE' and table_name not in ('attendance', 'audit_log')
     order by table_name
  loop
    execute format('select count(*) from public.%I', v_table) into v_count;
    v_snapshot := v_snapshot || jsonb_build_object(v_table, v_count);
  end loop;
  select count(*) into v_count from audit_log where entity <> 'attendance';
  return v_snapshot || jsonb_build_object('audit_log (other entities)', v_count);
end
$$;

create function pg_temp.na_attendance_audit()
returns bigint
language sql
as $$ select count(*) from audit_log where entity = 'attendance' $$;

create function pg_temp.na_expect_unchanged(p_before jsonb)
returns void
language plpgsql
as $$
declare
  v_after   jsonb := pg_temp.na_snapshot();
  v_changed text;
begin
  select string_agg(format('%s: %s -> %s', key, value, v_after -> key), ', ') into v_changed
    from jsonb_each(p_before)
   where value is distinct from v_after -> key;
  if v_changed is not null then
    raise exception 'FALHOU: deciding an attendance wrote outside of it (%)', v_changed;
  end if;
end
$$;

savepoint caso_recusa_sem_aviso;
-- REQ-032: the board rejects João's attendance of 05/08: 0 notices to João, "recusada" in My attendances
do $$
declare
  v_rows   int;
  v_before jsonb;
  v_audit  bigint;
  v_count  int;
begin
  v_before := pg_temp.na_snapshot();
  v_audit := pg_temp.na_attendance_audit();
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.na_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.na_joao_att_05')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 1 then
    raise exception 'FALHOU: the board changed % attendance(s) instead of 1', v_rows;
  end if;
  reset role;
  perform pg_temp.na_expect_unchanged(v_before);
  if pg_temp.na_attendance_audit() - v_audit <> 1 then
    raise exception 'FALHOU: the attendance history grew by % instead of 1', pg_temp.na_attendance_audit() - v_audit;
  end if;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.na_user_joao'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0)
   where id = current_setting('test.na_joao_att_05')::uuid and day = date '2026-08-05' and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: João does not see the rejected attendance in his attendances';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_recusa_sem_aviso;

savepoint caso_aprovacao_sem_aviso;
-- REQ-032: the board approves João's attendance of 12/08: 0 notices to João
do $$
declare
  v_rows   int;
  v_before jsonb;
  v_audit  bigint;
  v_count  int;
begin
  v_before := pg_temp.na_snapshot();
  v_audit := pg_temp.na_attendance_audit();
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.na_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where id = current_setting('test.na_joao_att_12')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 1 then
    raise exception 'FALHOU: the board changed % attendance(s) instead of 1', v_rows;
  end if;
  reset role;
  perform pg_temp.na_expect_unchanged(v_before);
  if pg_temp.na_attendance_audit() - v_audit <> 1 then
    raise exception 'FALHOU: the attendance history grew by % instead of 1', pg_temp.na_attendance_audit() - v_audit;
  end if;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.na_user_joao'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_attendances(21, 0)
   where id = current_setting('test.na_joao_att_12')::uuid and day = date '2026-08-12' and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: João does not see the approved attendance in his attendances';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovacao_sem_aviso;

savepoint caso_aprovar_todas_sem_aviso;
-- REQ-032: the board approves all the pending attendances of both meetings at once: 0 notices
do $$
declare
  v_rows   int;
  v_before jsonb;
  v_audit  bigint;
begin
  v_before := pg_temp.na_snapshot();
  v_audit := pg_temp.na_attendance_audit();
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.na_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where activity_id in (current_setting('test.na_meeting_05')::uuid, current_setting('test.na_meeting_12')::uuid)
     and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 2 then
    raise exception 'FALHOU: the board changed % attendance(s) instead of 2', v_rows;
  end if;
  reset role;
  perform pg_temp.na_expect_unchanged(v_before);
  if pg_temp.na_attendance_audit() - v_audit <> 2 then
    raise exception 'FALHOU: the attendance history grew by % instead of 2', pg_temp.na_attendance_audit() - v_audit;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovar_todas_sem_aviso;

savepoint caso_sem_aviso_outro_clube;
-- REQ-032: the board of Club B tries to reject João's attendance: 0 rows and nothing written
do $$
declare
  v_rows   int;
  v_before jsonb;
  v_audit  bigint;
begin
  v_before := pg_temp.na_snapshot();
  v_audit := pg_temp.na_attendance_audit();
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.na_user_b'))::text, true);
  set local role authenticated;
  update attendance set status = 'rejected'
   where id = current_setting('test.na_joao_att_05')::uuid and status = 'pending';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: the board changed % attendance(s) instead of 0', v_rows;
  end if;
  reset role;
  perform pg_temp.na_expect_unchanged(v_before);
  if pg_temp.na_attendance_audit() - v_audit <> 0 then
    raise exception 'FALHOU: the attendance history grew by % instead of 0', pg_temp.na_attendance_audit() - v_audit;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_aviso_outro_clube;

savepoint caso_sem_aviso_anonimo;
-- REQ-032: an anonymous visitor tries to approve: nothing changes
do $$
declare
  v_rows   int;
  v_before jsonb;
  v_audit  bigint;
begin
  v_before := pg_temp.na_snapshot();
  v_audit := pg_temp.na_attendance_audit();
  set local role anon;
  begin
    update attendance set status = 'approved'
     where id = current_setting('test.na_joao_att_05')::uuid and status = 'pending';
    get diagnostics v_rows = row_count;
  exception when insufficient_privilege then
    v_rows := 0;
  end;
  if v_rows <> 0 then
    raise exception 'FALHOU: an anonymous visitor approved % attendance(s)', v_rows;
  end if;
  reset role;
  perform pg_temp.na_expect_unchanged(v_before);
  if pg_temp.na_attendance_audit() <> v_audit then
    raise exception 'FALHOU: an anonymous visitor wrote to the attendance history';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_aviso_anonimo;

rollback to savepoint antes_do_sem_aviso_ao_associado;

savepoint antes_do_lancamento_da_diretoria;

-- ═════ the board registers an approved attendance (REQ-042) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_joao      uuid;
  v_antonio   uuid;
  v_board_a   uuid;
  v_board_b   uuid;
  v_type_a    uuid;
  v_meeting   uuid;
  v_recent    uuid;
  v_day       date;
  v_user_joao uuid := gen_random_uuid();
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'board-launch-joao@example.test'),
    (v_user_a, 'board-launch-a@example.test'),
    (v_user_b, 'board-launch-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Lançamento A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000551', 'Rua Um, 1',
          'Pedro Lima', '69955787001', 'Marta Costa', '69955787002', 'test-board-launch-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Lançamento B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000552', 'Rua Dois, 2',
          'Paulo Reis', '92955787003', 'Rita Alves', '92955787004', 'test-board-launch-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Antônio', 'Souza')
  returning id into v_antonio;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955787005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_meeting;
  -- Yesterday on the club's clock: inside the member's deadline whenever the test runs.
  v_day := club_today(v_club_a) - 1;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de ontem', v_day, v_day, 10)
  returning id into v_recent;

  perform set_config('test.bl_club_a', v_club_a::text, true);
  perform set_config('test.bl_meeting', v_meeting::text, true);
  perform set_config('test.bl_recent', v_recent::text, true);
  perform set_config('test.bl_recent_day', v_day::text, true);
  perform set_config('test.bl_joao', v_joao::text, true);
  perform set_config('test.bl_antonio', v_antonio::text, true);
  perform set_config('test.bl_user_joao', v_user_joao::text, true);
  perform set_config('test.bl_user_a', v_user_a::text, true);
  perform set_config('test.bl_user_b', v_user_b::text, true);
end
$$;

savepoint caso_lancamento_aprovado;
-- REQ-042: on 20/10 the board registers João at the 05/08 meeting worth 10 points: 1 approved attendance, 10 points in
-- the ranking
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bl_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by)
  values (current_setting('test.bl_club_a')::uuid, current_setting('test.bl_meeting')::uuid,
          current_setting('test.bl_joao')::uuid, current_setting('test.bl_user_a')::uuid);
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.bl_meeting')::uuid
     and member_id = current_setting('test.bl_joao')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.bl_meeting')::uuid
     and member_id = current_setting('test.bl_joao')::uuid
     and day = date '2026-08-05' and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: the board attendance is not approved on 05/08';
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.bl_club_a')::uuid, 2026)
   where member_id = current_setting('test.bl_joao')::uuid and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: the member did not get 10 points';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_lancamento_aprovado;

savepoint caso_pendente_vira_aprovada;
-- REQ-042: the board's attendance enters approved even when the request sends another status
do $$
declare
  v_status text;
  v_count  int;
begin
  foreach v_status in array array['pending', 'rejected', 'canceled'] loop
    perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bl_user_a'))::text, true);
    set local role authenticated;
    execute 'insert into attendance (club_id, activity_id, member_id, created_by, status) values ($1, $2, $3, $4, '
            || quote_literal(v_status) || ')'
      using current_setting('test.bl_club_a')::uuid, current_setting('test.bl_meeting')::uuid,
            current_setting('test.bl_joao')::uuid, current_setting('test.bl_user_a')::uuid;
    select count(*) into v_count from attendance
     where activity_id = current_setting('test.bl_meeting')::uuid
       and member_id = current_setting('test.bl_joao')::uuid and status = 'approved';
    if v_count <> 1 then
      raise exception 'FALHOU: the board attendance sent as % was not stored as approved', v_status;
    end if;
    select count(*) into v_count
      from club_ranking(current_setting('test.bl_club_a')::uuid, 2026)
     where member_id = current_setting('test.bl_joao')::uuid and points = 10;
    if v_count <> 1 then
      raise exception 'FALHOU: João did not get 10 points for the attendance sent as %', v_status;
    end if;
    reset role;
    delete from attendance
     where activity_id = current_setting('test.bl_meeting')::uuid
       and member_id = current_setting('test.bl_joao')::uuid;
  end loop;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendente_vira_aprovada;

savepoint caso_sem_acesso;
-- REQ-042: Antônio, without a phone, registered by the board at the 05/08 meeting: 1 approved attendance
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bl_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by)
  values (current_setting('test.bl_club_a')::uuid, current_setting('test.bl_meeting')::uuid,
          current_setting('test.bl_antonio')::uuid, current_setting('test.bl_user_a')::uuid);
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.bl_meeting')::uuid
     and member_id = current_setting('test.bl_antonio')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.bl_meeting')::uuid
     and member_id = current_setting('test.bl_antonio')::uuid
     and day = date '2026-08-05' and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: the board attendance is not approved on 05/08';
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.bl_club_a')::uuid, 2026)
   where member_id = current_setting('test.bl_antonio')::uuid and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: the member did not get 10 points';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_acesso;

savepoint caso_marcacao_continua_pendente;
-- REQ-022: the attendance the member marks on their own still enters pending
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bl_user_joao'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(current_setting('test.bl_recent')::uuid, current_setting('test.bl_recent_day')::date);
  if v_result <> 'marked' then
    raise exception 'FALHOU: mark_my_attendance answered % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.bl_recent')::uuid
     and member_id = current_setting('test.bl_joao')::uuid and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: the member attendance is not pending';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_continua_pendente;

savepoint caso_outro_clube;
-- REQ-042: only the board of the club registers; the board of Club B is refused
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bl_user_b'))::text, true);
  set local role authenticated;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.bl_club_a')::uuid, current_setting('test.bl_meeting')::uuid,
            current_setting('test.bl_joao')::uuid, current_setting('test.bl_user_b')::uuid);
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the board of another club registered an attendance';
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.bl_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % new attendance(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_associado_direto;
-- REQ-042: a member cannot write an approved attendance straight into the table
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bl_user_joao'))::text, true);
  set local role authenticated;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by, status)
    values (current_setting('test.bl_club_a')::uuid, current_setting('test.bl_meeting')::uuid,
            current_setting('test.bl_joao')::uuid, current_setting('test.bl_user_joao')::uuid, 'approved');
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: a member registered an attendance';
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.bl_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % new attendance(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_direto;

savepoint caso_anonimo;
-- REQ-042: an anonymous visitor cannot register an attendance
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  set local role anon;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.bl_club_a')::uuid, current_setting('test.bl_meeting')::uuid,
            current_setting('test.bl_joao')::uuid, null);
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: an anonymous visitor registered an attendance';
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.bl_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % new attendance(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

rollback to savepoint antes_do_lancamento_da_diretoria;

savepoint antes_do_lancamento_depois_do_prazo;

-- ═════ the board registers after the member's deadline (REQ-043) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_joao      uuid;
  v_board_a   uuid;
  v_board_b   uuid;
  v_type_a    uuid;
  v_meeting   uuid;
  v_day       date;
  v_user_joao uuid := gen_random_uuid();
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'late-launch-joao@example.test'),
    (v_user_a, 'late-launch-a@example.test'),
    (v_user_b, 'late-launch-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Prazo Lançamento A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000561', 'Rua Um, 1',
          'Pedro Lima', '69955788001', 'Marta Costa', '69955788002', 'test-late-launch-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Prazo Lançamento B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000562', 'Rua Dois, 2',
          'Paulo Reis', '92955788003', 'Rita Alves', '92955788004', 'test-late-launch-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955788005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  -- "20/10" for the 05/08 meeting: 76 days later on the club clock, whenever the test runs.
  v_day := club_today(v_club_a) - 76;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', v_day, v_day, 10)
  returning id into v_meeting;

  perform set_config('test.lp_club_a', v_club_a::text, true);
  perform set_config('test.lp_meeting', v_meeting::text, true);
  perform set_config('test.lp_day', v_day::text, true);
  perform set_config('test.lp_year', lions_year(v_day)::text, true);
  perform set_config('test.lp_joao', v_joao::text, true);
  perform set_config('test.lp_user_joao', v_user_joao::text, true);
  perform set_config('test.lp_user_a', v_user_a::text, true);
  perform set_config('test.lp_user_b', v_user_b::text, true);
end
$$;

savepoint caso_diretoria_lanca_depois_do_prazo_aprovada;
-- REQ-043: on 20/10 (76 days later), João says he was at the 05/08 meeting and the board registers it: 1 approved
-- attendance
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.lp_user_joao'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(current_setting('test.lp_meeting')::uuid, current_setting('test.lp_day')::date);
  if v_result is distinct from 'deadline_passed' then
    raise exception 'FALHOU: mark_my_attendance answered % instead of deadline_passed', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.lp_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendance(s) instead of 0', v_count;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.lp_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by)
  values (current_setting('test.lp_club_a')::uuid, current_setting('test.lp_meeting')::uuid,
          current_setting('test.lp_joao')::uuid, current_setting('test.lp_user_a')::uuid);
  select count(*) into v_count from attendance where activity_id = current_setting('test.lp_meeting')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.lp_meeting')::uuid
     and member_id = current_setting('test.lp_joao')::uuid
     and day = current_setting('test.lp_day')::date and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: the late board attendance is not approved on the meeting day';
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.lp_club_a')::uuid, current_setting('test.lp_year')::int)
   where member_id = current_setting('test.lp_joao')::uuid and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: João did not get 10 points';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_lanca_depois_do_prazo_aprovada;

savepoint caso_associado_recusado_depois_do_prazo;
-- REQ-043: on that same day, João tries to mark it himself: deadline_passed, 0 attendances
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.lp_user_joao'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(current_setting('test.lp_meeting')::uuid, current_setting('test.lp_day')::date);
  if v_result is distinct from 'deadline_passed' then
    raise exception 'FALHOU: mark_my_attendance answered % instead of deadline_passed', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.lp_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendance(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_recusado_depois_do_prazo;

savepoint caso_pendente_vira_aprovada_depois_do_prazo;
-- REQ-043: after the deadline the board registers sending status 'pending': it is stored approved (REQ-042)
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.lp_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by, status)
  values (current_setting('test.lp_club_a')::uuid, current_setting('test.lp_meeting')::uuid,
          current_setting('test.lp_joao')::uuid, current_setting('test.lp_user_a')::uuid, 'pending');
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.lp_meeting')::uuid
     and member_id = current_setting('test.lp_joao')::uuid and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: the late board attendance sent as pending was not stored as approved';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendente_vira_aprovada_depois_do_prazo;

savepoint caso_outro_clube_nao_lanca_depois_do_prazo;
-- REQ-043: the board of Club B tries to register at the meeting of Club A after the deadline: refused, 0 attendances
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.lp_user_b'))::text, true);
  set local role authenticated;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.lp_club_a')::uuid, current_setting('test.lp_meeting')::uuid,
            current_setting('test.lp_joao')::uuid, current_setting('test.lp_user_b')::uuid);
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the board of another club registered a late attendance';
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.lp_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendance(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube_nao_lanca_depois_do_prazo;

savepoint caso_anonimo_e_associado_nao_lancam;
-- REQ-043: after the deadline, neither an anonymous visitor nor João can write straight into the table
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  set local role anon;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.lp_club_a')::uuid, current_setting('test.lp_meeting')::uuid,
            current_setting('test.lp_joao')::uuid, null);
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: an anonymous visitor registered a late attendance';
  end if;
  reset role;

  v_refused := false;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.lp_user_joao'))::text, true);
  set local role authenticated;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by, status)
    values (current_setting('test.lp_club_a')::uuid, current_setting('test.lp_meeting')::uuid,
            current_setting('test.lp_joao')::uuid, current_setting('test.lp_user_joao')::uuid, 'approved');
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the member registered a late attendance straight into the table';
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.lp_meeting')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendance(s) instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_e_associado_nao_lancam;

rollback to savepoint antes_do_lancamento_depois_do_prazo;

savepoint antes_da_trava_de_duplicidade;

-- ═════ the board never duplicates an attendance (REQ-045) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_joao      uuid;
  v_maria     uuid;
  v_antonio   uuid;
  v_board_a   uuid;
  v_board_b   uuid;
  v_type_a    uuid;
  v_meeting   uuid;
  v_campaign  uuid;
  v_day       date;
  v_user_joao uuid := gen_random_uuid();
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'no-duplicate-joao@example.test'),
    (v_user_a, 'no-duplicate-a@example.test'),
    (v_user_b, 'no-duplicate-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sem Duplicidade A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000571', 'Rua Um, 1',
          'Ana Lima', '69955789001', 'Marta Costa', '69955789002', 'test-no-duplicate-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sem Duplicidade B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000572', 'Rua Dois, 2',
          'Pedro Reis', '92955789003', 'Rita Alves', '92955789004', 'test-no-duplicate-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Souza') returning id into v_maria;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Antônio', 'Rocha')
  returning id into v_antonio;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Ana', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Pedro', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955789005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  v_day := club_today(v_club_a) - 10;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', v_day, v_day, 10)
  returning id into v_meeting;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Campanha de dois dias', v_day, v_day + 1, 10)
  returning id into v_campaign;

  insert into attendance (club_id, activity_id, member_id, day, status, created_by) values
    (v_club_a, v_meeting, v_joao, v_day, 'pending', v_user_joao),
    (v_club_a, v_meeting, v_maria, v_day, 'approved', v_user_a),
    (v_club_a, v_campaign, v_joao, v_day + 1, 'pending', v_user_joao);

  perform set_config('test.nd_club_a', v_club_a::text, true);
  perform set_config('test.nd_meeting', v_meeting::text, true);
  perform set_config('test.nd_campaign', v_campaign::text, true);
  perform set_config('test.nd_day', v_day::text, true);
  perform set_config('test.nd_joao', v_joao::text, true);
  perform set_config('test.nd_maria', v_maria::text, true);
  perform set_config('test.nd_antonio', v_antonio::text, true);
  perform set_config('test.nd_user_a', v_user_a::text, true);
  perform set_config('test.nd_user_b', v_user_b::text, true);
end
$$;

savepoint caso_pendente_nao_duplica;
-- REQ-045: João with a pending attendance on 05/08, the board tries to register: 1 attendance of João on 05/08
do $$
declare
  v_count   int;
  v_rows    int;
  v_status  text;
  v_refused boolean := false;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.nd_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by)
  values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
          current_setting('test.nd_joao')::uuid, current_setting('test.nd_user_a')::uuid)
  on conflict (activity_id, member_id, day) do nothing;
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: % row(s) written over the attendance of João', v_rows;
  end if;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
            current_setting('test.nd_joao')::uuid, current_setting('test.nd_user_a')::uuid);
  exception when unique_violation then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the board registered a second attendance of João on the same day';
  end if;
  reset role;
  select count(*), min(status) into v_count, v_status from attendance
   where activity_id = current_setting('test.nd_meeting')::uuid
     and member_id = current_setting('test.nd_joao')::uuid
     and day = current_setting('test.nd_day')::date;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) of João instead of 1', v_count;
  end if;
  if v_status is distinct from 'pending' then
    raise exception 'FALHOU: the attendance of João became %', v_status;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_pendente_nao_duplica;

savepoint caso_aprovada_nao_duplica;
-- REQ-045: a member (Maria) with an approved attendance on 05/08, the board tries to register: 1 attendance of
-- that member on 05/08
do $$
declare
  v_count   int;
  v_rows    int;
  v_status  text;
  v_refused boolean := false;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.nd_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by)
  values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
          current_setting('test.nd_maria')::uuid, current_setting('test.nd_user_a')::uuid)
  on conflict (activity_id, member_id, day) do nothing;
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: % row(s) written over the attendance of Maria', v_rows;
  end if;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
            current_setting('test.nd_maria')::uuid, current_setting('test.nd_user_a')::uuid);
  exception when unique_violation then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the board registered a second attendance of Maria on the same day';
  end if;
  reset role;
  select count(*), min(status) into v_count, v_status from attendance
   where activity_id = current_setting('test.nd_meeting')::uuid
     and member_id = current_setting('test.nd_maria')::uuid
     and day = current_setting('test.nd_day')::date;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) of Maria instead of 1', v_count;
  end if;
  if v_status is distinct from 'approved' then
    raise exception 'FALHOU: the attendance of Maria became %', v_status;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovada_nao_duplica;

savepoint caso_outro_dia_lanca;
-- REQ-045: two-day campaign, João pending on the second day and the board registers on the start date: 2
-- attendances of João, one per day
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.nd_user_a'))::text, true);
  set local role authenticated;
  insert into attendance (club_id, activity_id, member_id, created_by)
  values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_campaign')::uuid,
          current_setting('test.nd_joao')::uuid, current_setting('test.nd_user_a')::uuid)
  on conflict (activity_id, member_id, day) do nothing;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.nd_campaign')::uuid
     and member_id = current_setting('test.nd_joao')::uuid;
  if v_count <> 2 then
    raise exception 'FALHOU: % attendance(s) of João instead of 2', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.nd_campaign')::uuid
     and member_id = current_setting('test.nd_joao')::uuid
     and ((day = current_setting('test.nd_day')::date and status = 'approved')
       or (day = current_setting('test.nd_day')::date + 1 and status = 'pending'));
  if v_count <> 2 then
    raise exception 'FALHOU: the campaign does not have one approved start date and one pending second day';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_dia_lanca;

savepoint caso_clube_b_nao_lanca;
-- REQ-045: the board of Club B tries the same insert at the meeting of Club A: refused, 0 new rows
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.nd_user_b'))::text, true);
  set local role authenticated;
  v_refused := false;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
            current_setting('test.nd_joao')::uuid, current_setting('test.nd_user_b')::uuid)
    on conflict (activity_id, member_id, day) do nothing;
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the board of another club, over a pending attendance, was not refused';
  end if;
  v_refused := false;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
            current_setting('test.nd_antonio')::uuid, current_setting('test.nd_user_b')::uuid)
    on conflict (activity_id, member_id, day) do nothing;
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: the board of another club, for a member without attendance, was not refused';
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.nd_meeting')::uuid;
  if v_count <> 2 then
    raise exception 'FALHOU: % attendance(s) in the meeting instead of 2', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_clube_b_nao_lanca;

savepoint caso_anonimo_nao_lanca;
-- REQ-045: an anonymous visitor tries the insert: refused, 0 new rows
do $$
declare
  v_count   int;
  v_refused boolean := false;
begin
  set local role anon;
  v_refused := false;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
            current_setting('test.nd_joao')::uuid, null)
    on conflict (activity_id, member_id, day) do nothing;
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: an anonymous visitor, over a pending attendance, was not refused';
  end if;
  v_refused := false;
  begin
    insert into attendance (club_id, activity_id, member_id, created_by)
    values (current_setting('test.nd_club_a')::uuid, current_setting('test.nd_meeting')::uuid,
            current_setting('test.nd_antonio')::uuid, null)
    on conflict (activity_id, member_id, day) do nothing;
  exception when insufficient_privilege then
    v_refused := true;
  end;
  if not v_refused then
    raise exception 'FALHOU: an anonymous visitor, for a member without attendance, was not refused';
  end if;
  reset role;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.nd_meeting')::uuid;
  if v_count <> 2 then
    raise exception 'FALHOU: % attendance(s) in the meeting instead of 2', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_nao_lanca;

rollback to savepoint antes_da_trava_de_duplicidade;

savepoint antes_da_correcao_da_recusa;

-- ═════ the board of the club fixes a rejection by mistake (REQ-046) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a       uuid;
  v_club_b       uuid;
  v_joao         uuid;
  v_ana          uuid;
  v_carlos       uuid;
  v_board_a      uuid;
  v_board_b      uuid;
  v_type_a       uuid;
  v_meeting      uuid;
  v_joao_att     uuid;
  v_approved_att uuid;
  v_canceled_att uuid;
  v_user_joao    uuid := gen_random_uuid();
  v_user_a       uuid := gen_random_uuid();
  v_user_b       uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_joao, 'fix-rejected-joao@example.test'),
    (v_user_a, 'fix-rejected-board-a@example.test'),
    (v_user_b, 'fix-rejected-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Correção A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80252000000561', 'Rua Um, 1',
          'Pedro Lima', '69955797001', 'Marta Costa', '69955797002', 'test-fix-rejected-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Correção B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80252000000562', 'Rua Dois, 2',
          'Paulo Reis', '92955797003', 'Rita Alves', '92955797004', 'test-fix-rejected-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Carlos', 'Dias') returning id into v_carlos;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_club_a, v_joao, v_user_joao, '69955797005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_meeting;

  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting, v_joao, date '2026-08-05', 'rejected')
  returning id into v_joao_att;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting, v_ana, date '2026-08-05', 'approved')
  returning id into v_approved_att;
  insert into attendance (club_id, activity_id, member_id, day, status)
  values (v_club_a, v_meeting, v_carlos, date '2026-08-05', 'canceled')
  returning id into v_canceled_att;

  perform set_config('test.cr_club', v_club_a::text, true);
  perform set_config('test.cr_meeting', v_meeting::text, true);
  perform set_config('test.cr_joao', v_joao::text, true);
  perform set_config('test.cr_joao_att', v_joao_att::text, true);
  perform set_config('test.cr_approved_att', v_approved_att::text, true);
  perform set_config('test.cr_canceled_att', v_canceled_att::text, true);
  perform set_config('test.cr_user_joao', v_user_joao::text, true);
  perform set_config('test.cr_user_a', v_user_a::text, true);
  perform set_config('test.cr_user_b', v_user_b::text, true);
end
$$;

savepoint caso_corrigir_recusa;
-- REQ-046: João appears in the photo of 05/08 and the board changes from "recusada" to "aprovada": 1 approved
-- attendance, 10 points in the ranking
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cr_user_a'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
  get diagnostics v_rows = row_count;
  if v_rows <> 1 then
    raise exception 'FALHOU: the board fixed % attendance(s) instead of 1', v_rows;
  end if;
  select count(*) into v_count from attendance
   where member_id = current_setting('test.cr_joao')::uuid
     and activity_id = current_setting('test.cr_meeting')::uuid and status = 'approved';
  if v_count <> 1 then
    raise exception 'FALHOU: João has % approved attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count
    from club_ranking(current_setting('test.cr_club')::uuid, 2026)
   where member_id = current_setting('test.cr_joao')::uuid and points = 10;
  if v_count <> 1 then
    raise exception 'FALHOU: João did not get 10 points';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_corrigir_recusa;

savepoint caso_outro_clube;
-- REQ-046: the board of another club fixes nothing
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cr_user_b'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: the board of another club fixed % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João did not stay rejected';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_associado;
-- REQ-046: a member does not fix the own rejected attendance
do $$
declare
  v_rows  int;
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cr_user_joao'))::text, true);
  set local role authenticated;
  update attendance set status = 'approved'
   where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
  get diagnostics v_rows = row_count;
  if v_rows <> 0 then
    raise exception 'FALHOU: a member fixed % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João did not stay rejected';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado;

savepoint caso_anonimo;
-- REQ-046: an anonymous visitor fixes nothing
do $$
declare
  v_rows  int;
  v_count int;
begin
  set local role anon;
  begin
    update attendance set status = 'approved'
     where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
    get diagnostics v_rows = row_count;
  exception when insufficient_privilege then
    v_rows := 0;
  end;
  if v_rows <> 0 then
    raise exception 'FALHOU: an anonymous visitor fixed % attendance(s)', v_rows;
  end if;
  reset role;
  select count(*) into v_count from attendance
   where id = current_setting('test.cr_joao_att')::uuid and status = 'rejected';
  if v_count <> 1 then
    raise exception 'FALHOU: the attendance of João did not stay rejected';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

savepoint caso_aprovada_nao_volta_a_recusada;
-- REQ-046: only the rejection is fixed: an approved attendance is not rejected
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cr_user_a'))::text, true);
  set local role authenticated;
  begin
    update attendance set status = 'rejected' where id = current_setting('test.cr_approved_att')::uuid;
    raise exception 'FALHOU: an approved attendance was rejected';
  exception when check_violation then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aprovada_nao_volta_a_recusada;

savepoint caso_cancelada_nao_aprova;
-- REQ-046: only a rejected attendance is fixed: a canceled one is not approved
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cr_user_a'))::text, true);
  set local role authenticated;
  begin
    update attendance set status = 'approved' where id = current_setting('test.cr_canceled_att')::uuid;
    raise exception 'FALHOU: a canceled attendance was approved';
  exception when check_violation then
    null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_nao_aprova;

rollback to savepoint antes_da_correcao_da_recusa;

savepoint antes_do_aviso_de_pendencias;

-- ═════ pending approvals reminder of the board (REQ-039) ═════

reset role;
select set_config('request.jwt.claims', null, true);

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_board_a   uuid;
  v_board_b   uuid;
  v_type_a    uuid;
  v_type_b    uuid;
  v_meeting_a uuid;
  v_meeting_b uuid;
  v_canceled  uuid;
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'approval-reminder-board-a@example.test'),
    (v_user_b, 'approval-reminder-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Aviso A', 'Cidade Exemplo', 'SP', 'A', 'LD-4', '80252000000581', 'Rua Um, 1',
          'Pedro Lima', '11955798001', 'Marta Costa', '11955798002', 'test-approval-reminder-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Aviso B', 'Ji-Paraná', 'RO', 'A', 'LD-4', '80252000000582', 'Rua Dois, 2',
          'Paulo Reis', '69955798003', 'Rita Alves', '69955798004', 'test-approval-reminder-b')
  returning id into v_club_b;

  if (select time_zone from club where id = v_club_b) <> 'America/Porto_Velho' then
    raise exception 'FALHOU: the club of Ji-Paraná is not on the Rondônia clock';
  end if;

  insert into member (club_id, first_name, last_name)
  select v_club_a, 'Associado', 'Número ' || lpad(n::text, 2, '0') from generate_series(1, 25) n;
  insert into member (club_id, first_name, last_name)
  select v_club_b, 'Associado', 'Número ' || lpad(n::text, 2, '0') from generate_series(1, 3) n;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_board_b;

  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board_a, v_user_a),
    (v_club_b, 'president', v_board_b, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;
  select id into strict v_type_b from activity_type where club_id = v_club_b and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião de 5 de agosto', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_meeting_a;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Campanha cancelada', date '2026-08-05', date '2026-08-05', 10)
  returning id into v_canceled;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_b, v_type_b, 'Reunião de 4 de agosto', date '2026-08-04', date '2026-08-04', 10)
  returning id into v_meeting_b;

  perform set_config('test.ar_club_a', v_club_a::text, true);
  perform set_config('test.ar_club_b', v_club_b::text, true);
  perform set_config('test.ar_meeting_a', v_meeting_a::text, true);
  perform set_config('test.ar_meeting_b', v_meeting_b::text, true);
  perform set_config('test.ar_canceled', v_canceled::text, true);
  perform set_config('test.ar_user_a', v_user_a::text, true);
end
$$;

-- Canceled after the setup so that the attendances of the case can still point to it.
update activity set canceled_at = timestamptz '2026-08-05 20:00:00-03'
 where id = current_setting('test.ar_canceled')::uuid;

-- Inserts `p_count` attendances of different members, all created at `p_created_at`, skipping the first `p_skip`.
create function test_ar_attend(p_activity uuid, p_count int, p_created_at timestamptz,
                               p_status text default 'pending', p_skip int default 0)
returns void
language sql
as $f$
  insert into attendance (club_id, activity_id, member_id, day, status, created_at)
  select a.club_id, a.id, m.id, a.date, p_status, p_created_at
    from activity a
    join member m on m.club_id = a.club_id and m.first_name = 'Associado'
   where a.id = p_activity
   order by m.last_name
  offset p_skip
   limit p_count;
$f$;

create function test_ar_request(p_club uuid, p_number int, p_created_at timestamptz,
                                p_status membership_request_status default 'pending')
returns void
language sql
as $f$
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status, created_at, decided_at)
  values (p_club, 'Pessoa Nova', '119557981' || lpad(p_number::text, 2, '0'), 'x', p_status, p_created_at,
          case when p_status <> 'pending' then p_created_at end);
$f$;

-- Approves `p_count` pending attendances of the activity.
create function test_ar_approve(p_activity uuid, p_count int)
returns void
language sql
as $f$
  update attendance set status = 'approved'
   where id in (select id from attendance
                 where activity_id = p_activity and status = 'pending'
                 order by id
                 limit p_count);
$f$;

-- Calls the claim once and describes the rows of one club as `attendances;requests;body`; no row gives ''.
create function test_ar_claim(p_club uuid, p_at timestamptz)
returns text
language sql
volatile
as $f$
  select coalesce(string_agg(format('%s;%s;%s', c.attendance_count, c.request_count, c.body), '|'), '')
    from claim_due_approval_reminders(p_at) c
   where c.club_id = p_club;
$f$;

create function test_ar_expect(p_label text, p_actual text, p_expected text)
returns void
language plpgsql
as $f$
begin
  if p_actual is distinct from p_expected then
    raise exception 'FALHOU: %: got "%" instead of "%"', p_label, p_actual, p_expected;
  end if;
end
$f$;

savepoint caso_texto_do_aviso;
-- REQ-039: the reminder text groups attendances and membership requests
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_expect('text of (1, 0)', approval_reminder_text(1, 0), '1 presença para aprovar');
  perform test_ar_expect('text of (0, 1)', approval_reminder_text(0, 1), '1 cadastro para aprovar');
  perform test_ar_expect('text of (0, 2)', approval_reminder_text(0, 2), '2 cadastros para aprovar');
  perform test_ar_expect('text of (1, 1)', approval_reminder_text(1, 1), '1 presença e 1 cadastro para aprovar');
  perform test_ar_expect('text of (0, 0)', approval_reminder_text(0, 0), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_texto_do_aviso;

savepoint caso_ainda_no_silencio;
-- REQ-039: last attendance at 21h30, at 22h29 no reminder yet: 0 reminders
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 24, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 24);
  perform test_ar_expect('reminder at 22h29',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:29:00-03'), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_ainda_no_silencio;

savepoint caso_aviso_uma_hora_depois;
-- REQ-039: last attendance marked at 21h30, nothing new after it: 1 reminder at 22h30 "25 presenças para aprovar"
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 24, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 24);
  perform test_ar_expect('reminder at 22h30',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '25;0;25 presenças para aprovar');
  if not exists (select 1 from approval_reminder r
                  where r.club_id = v_club_a and r.last_sent_at = timestamptz '2026-08-05 22:30:00-03') then
    raise exception 'FALHOU: the last reminder of the club was not recorded at 22h30';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aviso_uma_hora_depois;

savepoint caso_presencas_e_cadastros;
-- REQ-039: on the same night, 2 membership requests and 25 attendances, the last at 21h30: 1 reminder at 22h30 "25 presenças e 2 cadastros para aprovar"
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 25, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_request(v_club_a, 1, timestamptz '2026-08-05 21:10:00-03');
  perform test_ar_request(v_club_a, 2, timestamptz '2026-08-05 21:30:00-03');
  perform test_ar_expect('reminder before 22h30',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:29:00-03'), '');
  perform test_ar_expect('reminder at 22h30',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '25;2;25 presenças e 2 cadastros para aprovar');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_presencas_e_cadastros;

savepoint caso_item_novo_adia;
-- REQ-039: attendance at 21h30 and another at 22h00: 1 reminder at 23h00
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 22:00:00-03', p_skip => 1);
  perform test_ar_expect('reminder at 22h30',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '');
  perform test_ar_expect('reminder at 23h00',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 23:00:00-03'), '2;0;2 presenças para aprovar');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_item_novo_adia;

savepoint caso_chamada_repetida;
-- REQ-039: the same reminder is not sent twice
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 24, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 24);
  perform test_ar_expect('first call',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '25;0;25 presenças para aprovar');
  perform test_ar_expect('second call',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_chamada_repetida;

savepoint caso_repete_as_nove;
-- REQ-039: the board approves 20 of 25 on the night: reminder at 9h00 of the next day "5 presenças para aprovar", repeated at 9h00 until 0 are left
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 24, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 24);
  perform test_ar_expect('reminder at 22h30',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '25;0;25 presenças para aprovar');
  perform test_ar_approve(v_meeting_a, 20);
  perform test_ar_expect('reminder at 8h59 of day 2',
    test_ar_claim(v_club_a, timestamptz '2026-08-06 08:59:00-03'), '');
  perform test_ar_expect('reminder at 9h00 of day 2',
    test_ar_claim(v_club_a, timestamptz '2026-08-06 09:00:00-03'), '5;0;5 presenças para aprovar');
  perform test_ar_expect('reminder at 9h01 of day 2',
    test_ar_claim(v_club_a, timestamptz '2026-08-06 09:01:00-03'), '');
  perform test_ar_expect('reminder at 9h00 of day 3',
    test_ar_claim(v_club_a, timestamptz '2026-08-07 09:00:00-03'), '5;0;5 presenças para aprovar');
  perform test_ar_approve(v_meeting_a, 5);
  perform test_ar_expect('reminder at 9h00 of day 4',
    test_ar_claim(v_club_a, timestamptz '2026-08-08 09:00:00-03'), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_repete_as_nove;

savepoint caso_sem_pendencias;
-- REQ-039: the board approves all 25 before the next morning: 0 reminders at 9h00
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(v_meeting_a, 24, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 24);
  perform test_ar_expect('reminder at 22h30',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '25;0;25 presenças para aprovar');
  perform test_ar_approve(v_meeting_a, 25);
  perform test_ar_expect('reminder at 9h00',
    test_ar_claim(v_club_a, timestamptz '2026-08-06 09:00:00-03'), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_pendencias;

savepoint caso_so_conta_pendente;
-- REQ-039: only pending attendances of activities not canceled and pending membership requests count
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
begin
  perform test_ar_attend(current_setting('test.ar_canceled')::uuid, 3, timestamptz '2026-08-05 22:00:00-03');
  perform test_ar_attend(v_meeting_a, 2, timestamptz '2026-08-05 22:00:00-03', 'rejected');
  perform test_ar_attend(v_meeting_a, 2, timestamptz '2026-08-05 22:00:00-03', 'canceled', 2);
  perform test_ar_request(v_club_a, 1, timestamptz '2026-08-05 22:00:00-03', 'approved');
  perform test_ar_request(v_club_a, 2, timestamptz '2026-08-05 22:00:00-03', 'rejected');
  perform test_ar_expect('club with nothing pending',
    test_ar_claim(v_club_a, timestamptz '2026-08-06 09:00:00-03'), '');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 4);
  perform test_ar_request(v_club_a, 3, timestamptz '2026-08-05 21:30:00-03');
  perform test_ar_expect('counts with one pending item of each kind',
    test_ar_claim(v_club_a, timestamptz '2026-08-05 22:30:00-03'), '1;1;1 presença e 1 cadastro para aprovar');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_so_conta_pendente;

savepoint caso_horario_de_rondonia;
-- REQ-039: club in Ji-Paraná: daily reminder at 9h00 of Rondônia, 10h00 in Brasília
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
  v_club_b    uuid := current_setting('test.ar_club_b')::uuid;
begin
  perform test_ar_attend(current_setting('test.ar_meeting_b')::uuid, 3, timestamptz '2026-08-04 12:00:00+00');
  insert into approval_reminder (club_id, last_sent_at) values (v_club_b, timestamptz '2026-08-04 13:00:00+00');
  perform test_ar_expect('reminder at 12h59 UTC',
    test_ar_claim(v_club_b, timestamptz '2026-08-05 12:59:00+00'), '');
  perform test_ar_expect('reminder at 13h00 UTC',
    test_ar_claim(v_club_b, timestamptz '2026-08-05 13:00:00+00'), '3;0;3 presenças para aprovar');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_horario_de_rondonia;

savepoint caso_travado_para_o_app;
-- REQ-039: nobody on the app side, signed in or not, reaches the reminder in the database
do $$
declare
  v_club_a    uuid := current_setting('test.ar_club_a')::uuid;
  v_meeting_a uuid := current_setting('test.ar_meeting_a')::uuid;
  v_role      text;
  v_sql       text;
  v_count     int;
begin
  perform test_ar_attend(v_meeting_a, 24, timestamptz '2026-08-05 21:00:00-03');
  perform test_ar_attend(v_meeting_a, 1, timestamptz '2026-08-05 21:30:00-03', p_skip => 24);
  foreach v_role in array array['anon', 'authenticated'] loop
    if v_role = 'authenticated' then
      perform set_config('request.jwt.claims',
                         json_build_object('sub', current_setting('test.ar_user_a'))::text, true);
    end if;
    execute format('set local role %I', v_role);
    foreach v_sql in array array[
      'select * from claim_due_approval_reminders()',
      'select approval_reminder_text(1, 0)',
      'select approval_reminder_is_due(now(), 1, now(), null::timestamptz, ''America/Sao_Paulo'')',
      'select * from approval_reminder',
      format('insert into approval_reminder (club_id, last_sent_at) values (%L, now())', v_club_a),
      'update approval_reminder set last_sent_at = now()',
      'delete from approval_reminder'
    ] loop
      begin
        execute v_sql;
        raise exception 'FALHOU: % ran: %', v_role, v_sql;
      exception when insufficient_privilege then
        null;
      end;
    end loop;
    reset role;
    perform set_config('request.jwt.claims', null, true);
  end loop;

  set local role service_role;
  select count(*) into v_count
    from claim_due_approval_reminders(timestamptz '2026-08-05 22:30:00-03') c
   where c.club_id = v_club_a;
  if v_count <> 1 then
    raise exception 'FALHOU: service_role got % reminder(s) instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_travado_para_o_app;

rollback to savepoint antes_do_aviso_de_pendencias;

savepoint antes_da_inscricao_de_aviso;

-- ═════ push subscription of the board devices (REQ-039) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A and Club B, each with its president, and one member of Club A.
do $$
declare
  v_a        uuid;
  v_b        uuid;
  v_board_a  uuid;
  v_board_b  uuid;
  v_member   uuid;
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
  v_member_user uuid := gen_random_uuid();
begin
  delete from member_access where whatsapp = '69999990041';
  delete from auth.users where email = '69999990041@clube.invalid';

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('test.ps_club_a', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '66555444000303', 'Rua Um, 1',
          'Rosa Dias', '69999990042', 'Caio Nunes', '69999990043', 'test-ps-club-a')
  returning id into v_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('test.ps_club_b', 'Vila Exemplo', 'RO', 'A', 'LD-4', '66555444000404', 'Rua Dois, 2',
          'Lia Moura', '69999990044', 'Davi Rocha', '69999990045', 'test-ps-club-b')
  returning id into v_b;

  insert into member (club_id, first_name, last_name) values (v_a, 'Rosa', 'Dias') returning id into v_board_a;
  insert into member (club_id, first_name, last_name) values (v_b, 'Lia', 'Moura') returning id into v_board_b;
  insert into member (club_id, first_name, last_name) values (v_a, 'João', 'Silva') returning id into v_member;

  insert into auth.users (id, email) values
    (v_user_a,      'diretoria.ps.a@exemplo.test'),
    (v_user_b,      'diretoria.ps.b@exemplo.test'),
    (v_member_user, '69999990041@clube.invalid');

  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_a, 'president', v_board_a, v_user_a),
    (v_b, 'president', v_board_b, v_user_b);
  insert into member_access (club_id, member_id, auth_user_id, whatsapp)
  values (v_a, v_member, v_member_user, '69999990041');

  perform set_config('test.ps_club_a', v_a::text, true);
  perform set_config('test.ps_club_b', v_b::text, true);
  perform set_config('test.ps_user_a', v_user_a::text, true);
  perform set_config('test.ps_user_b', v_user_b::text, true);
  perform set_config('test.ps_member', v_member_user::text, true);
end;
$$;

-- Signs the transaction in as this account.
create function test_ps_session(p_user uuid) returns void
language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true);
end;
$$;

-- Saves a subscription as this account, through the app role, and returns the answer.
create function test_ps_save(p_user uuid, p_endpoint text, p_key text default 'p256dh-1', p_auth text default 'auth-1')
returns text
language plpgsql as $$
declare
  v_answer text;
begin
  perform test_ps_session(p_user);
  set local role authenticated;
  v_answer := save_my_push_subscription(p_endpoint, p_key, p_auth);
  reset role;
  return v_answer;
end;
$$;

-- Removes a subscription as this account, through the app role.
create function test_ps_delete(p_user uuid, p_endpoint text) returns void
language plpgsql as $$
begin
  perform test_ps_session(p_user);
  set local role authenticated;
  perform delete_my_push_subscription(p_endpoint);
  reset role;
end;
$$;

-- Every stored subscription as "endpoint|club|user|p256dh|auth", read by the owner of the database.
create function test_ps_rows() returns text
language sql as $$
  select coalesce(
    string_agg(
      concat_ws('|', endpoint,
        case club_id::text
          when current_setting('test.ps_club_a') then 'club_a'
          when current_setting('test.ps_club_b') then 'club_b'
        end,
        case auth_user_id::text
          when current_setting('test.ps_user_a') then 'user_a'
          when current_setting('test.ps_user_b') then 'user_b'
        end,
        p256dh, auth),
      ',' order by endpoint),
    '')
    from push_subscription;
$$;

create function test_ps_expect(p_label text, p_got text, p_expected text) returns void
language plpgsql as $$
begin
  if p_got is distinct from p_expected then
    raise exception 'FALHOU: %: expected "%", got "%"', p_label, p_expected, p_got;
  end if;
end;
$$;

savepoint caso_anonimo_sem_acesso;
-- REQ-039: permission: without login neither the functions nor the table are reachable
do $$
declare
  v_sql text;
begin
  perform test_ps_save(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/a');
  perform set_config('request.jwt.claims', null, true);

  if has_function_privilege('anon', 'save_my_push_subscription(text, text, text)', 'execute')
     or has_function_privilege('anon', 'delete_my_push_subscription(text)', 'execute') then
    raise exception 'FALHOU: anon may execute the push subscription functions';
  end if;

  set local role anon;
  foreach v_sql in array array[
    'select save_my_push_subscription(''https://push.exemplo.test/x'', ''p'', ''a'')',
    'select delete_my_push_subscription(''https://push.exemplo.test/a'')',
    'select * from push_subscription',
    'insert into push_subscription (club_id, auth_user_id, endpoint, p256dh, auth) '
      || 'values (gen_random_uuid(), gen_random_uuid(), ''https://push.exemplo.test/x'', ''p'', ''a'')',
    'update push_subscription set auth = ''x''',
    'delete from push_subscription'
  ] loop
    begin
      execute v_sql;
      raise exception 'FALHOU: anon ran: %', v_sql;
    exception when insufficient_privilege then
      null;
    end;
  end loop;
  reset role;

  perform test_ps_expect('subscription after the anonymous attempts', test_ps_rows(),
    'https://push.exemplo.test/a|club_a|user_a|p256dh-1|auth-1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_sem_acesso;

savepoint caso_diretoria_grava_a_propria;
-- REQ-039: the board of Club A saves its device: the row belongs to Club A and to the signed-in user
do $$
begin
  perform test_ps_expect('answer to the board',
    test_ps_save(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/a'), 'saved');
  perform test_ps_expect('stored subscription', test_ps_rows(),
    'https://push.exemplo.test/a|club_a|user_a|p256dh-1|auth-1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_grava_a_propria;

savepoint caso_associado_recebe_not_board;
-- REQ-039: a member, or an account without a club, asks for the reminder: not_board and 0 rows
do $$
begin
  perform test_ps_expect('answer to a member',
    test_ps_save(current_setting('test.ps_member')::uuid, 'https://push.exemplo.test/a'), 'not_board');
  perform test_ps_expect('answer to an account without a club',
    test_ps_save(gen_random_uuid(), 'https://push.exemplo.test/b'), 'not_board');

  perform set_config('request.jwt.claims', null, true);
  set local role authenticated;
  perform test_ps_expect('answer without a user',
    save_my_push_subscription('https://push.exemplo.test/c', 'p', 'a'), 'not_board');
  reset role;

  perform test_ps_expect('stored subscriptions', test_ps_rows(), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_recebe_not_board;

savepoint caso_mesmo_endpoint_atualiza;
-- REQ-039: the board saves the same device again: 1 row only, with the new keys
do $$
declare
  v_user uuid := current_setting('test.ps_user_a')::uuid;
begin
  perform test_ps_save(v_user, 'https://push.exemplo.test/a');
  perform test_ps_expect('answer to the second save',
    test_ps_save(v_user, 'https://push.exemplo.test/a', 'p256dh-2', 'auth-2'), 'saved');
  perform test_ps_expect('stored subscription', test_ps_rows(),
    'https://push.exemplo.test/a|club_a|user_a|p256dh-2|auth-2');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_mesmo_endpoint_atualiza;

savepoint caso_sem_acesso_direto;
-- REQ-039: permission: signed in, nobody reads or writes the table directly, not even the board
do $$
declare
  v_sql text;
begin
  perform test_ps_save(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/a');
  perform test_ps_save(current_setting('test.ps_user_b')::uuid, 'https://push.exemplo.test/b');

  perform test_ps_session(current_setting('test.ps_user_a')::uuid);
  set local role authenticated;
  foreach v_sql in array array[
    'select * from push_subscription',
    'update push_subscription set auth = ''stolen''',
    'delete from push_subscription',
    format('insert into push_subscription (club_id, auth_user_id, endpoint, p256dh, auth) '
             || 'values (%L, %L, ''https://push.exemplo.test/x'', ''p'', ''a'')',
           current_setting('test.ps_club_b'), current_setting('test.ps_user_b'))
  ] loop
    begin
      execute v_sql;
      raise exception 'FALHOU: authenticated ran: %', v_sql;
    exception when insufficient_privilege then
      null;
    end;
  end loop;
  reset role;

  perform test_ps_expect('subscriptions after the direct attempts', test_ps_rows(),
    'https://push.exemplo.test/a|club_a|user_a|p256dh-1|auth-1,'
      || 'https://push.exemplo.test/b|club_b|user_b|p256dh-1|auth-1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_acesso_direto;

savepoint caso_a_nao_apaga_a_de_b;
-- REQ-039: permission: the board of Club A removes the endpoint of Club B: nothing is removed, no error
do $$
begin
  perform test_ps_save(current_setting('test.ps_user_b')::uuid, 'https://push.exemplo.test/b');
  perform test_ps_delete(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/b');
  perform test_ps_delete(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/missing');
  perform test_ps_expect('subscription of Club B', test_ps_rows(),
    'https://push.exemplo.test/b|club_b|user_b|p256dh-1|auth-1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_a_nao_apaga_a_de_b;

savepoint caso_apaga_a_propria;
-- REQ-039: the board removes its own device: 0 rows of Club A
do $$
begin
  perform test_ps_save(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/a');
  perform test_ps_save(current_setting('test.ps_user_b')::uuid, 'https://push.exemplo.test/b');
  perform test_ps_delete(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/a');
  perform test_ps_expect('subscriptions left', test_ps_rows(),
    'https://push.exemplo.test/b|club_b|user_b|p256dh-1|auth-1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_apaga_a_propria;

savepoint caso_aparelho_passa_para_quem_entrou;
-- REQ-039: the board of Club B saves the device that was of Club A: the row moves to the user and Club B
do $$
begin
  perform test_ps_save(current_setting('test.ps_user_a')::uuid, 'https://push.exemplo.test/a');
  perform test_ps_expect('answer to the new user',
    test_ps_save(current_setting('test.ps_user_b')::uuid, 'https://push.exemplo.test/a', 'p256dh-2', 'auth-2'),
    'saved');
  perform test_ps_expect('stored subscription', test_ps_rows(),
    'https://push.exemplo.test/a|club_b|user_b|p256dh-2|auth-2');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_aparelho_passa_para_quem_entrou;

savepoint caso_endpoint_invalido;
-- REQ-039: an empty endpoint, one without https, too long, or empty or oversized keys are refused
do $$
declare
  v_case text[];
begin
  perform test_ps_session(current_setting('test.ps_user_a')::uuid);
  foreach v_case slice 1 in array array[
    ['', 'p', 'a'],
    ['http://push.exemplo.test/a', 'p', 'a'],
    ['push.exemplo.test/a', 'p', 'a'],
    ['https://push.exemplo.test/' || repeat('x', 2048), 'p', 'a'],
    ['https://push.exemplo.test/a', '', 'a'],
    ['https://push.exemplo.test/a', 'p', ''],
    ['https://push.exemplo.test/a', repeat('p', 257), 'a'],
    ['https://push.exemplo.test/a', 'p', repeat('a', 257)]
  ] loop
    begin
      set local role authenticated;
      perform save_my_push_subscription(v_case[1], v_case[2], v_case[3]);
      raise exception 'FALHOU: saved an invalid subscription: %', left(array_to_string(v_case, '|'), 80);
    exception when check_violation then
      null;
    end;
    reset role;
  end loop;
  perform test_ps_expect('stored subscriptions', test_ps_rows(), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_endpoint_invalido;

savepoint caso_conta_apagada_leva_a_inscricao;
-- REQ-039: the account is deleted: its subscription goes with it
do $$
declare
  v_user uuid := current_setting('test.ps_user_a')::uuid;
begin
  perform test_ps_expect('answer to the board', test_ps_save(v_user, 'https://push.exemplo.test/a'), 'saved');
  perform set_config('request.jwt.claims', null, true);

  delete from club_access where auth_user_id = v_user;
  delete from auth.users where id = v_user;
  perform test_ps_expect('subscriptions left', test_ps_rows(), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_conta_apagada_leva_a_inscricao;

savepoint caso_permissoes;
-- REQ-039: permission: only a signed-in account executes the functions; the app roles have nothing on the table
do $$
declare
  v_function text;
  v_role     text;
  v_count    int;
begin
  foreach v_function in array array['save_my_push_subscription(text, text, text)', 'delete_my_push_subscription(text)']
  loop
    if not has_function_privilege('authenticated', v_function, 'execute') then
      raise exception 'FALHOU: authenticated cannot execute %', v_function;
    end if;
    if has_function_privilege('anon', v_function, 'execute') then
      raise exception 'FALHOU: anon may execute %', v_function;
    end if;
    select count(*) into v_count
      from pg_proc p
      cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) acl
     where p.oid = v_function::regprocedure and acl.grantee = 0 and acl.privilege_type = 'EXECUTE';
    if v_count <> 0 then
      raise exception 'FALHOU: public may execute %', v_function;
    end if;
  end loop;

  foreach v_role in array array['anon', 'authenticated'] loop
    if has_table_privilege(v_role, 'push_subscription', 'select, insert, update, delete, truncate') then
      raise exception 'FALHOU: % has privileges on push_subscription', v_role;
    end if;
  end loop;

  if not (select relrowsecurity from pg_class where oid = 'push_subscription'::regclass) then
    raise exception 'FALHOU: push_subscription without row level security';
  end if;
  select count(*) into v_count from pg_policy where polrelid = 'push_subscription'::regclass;
  if v_count <> 0 then
    raise exception 'FALHOU: push_subscription has % policies', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_permissoes;

rollback to savepoint antes_da_inscricao_de_aviso;

savepoint antes_do_envio_do_aviso;

-- ═════ delivery of the approval reminder to the board devices (REQ-039) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with president and secretary, Club B with its president, each with one subscribed device.
do $$
declare
  v_a        uuid;
  v_b        uuid;
  v_member_a1 uuid;
  v_member_a2 uuid;
  v_member_b1 uuid;
  v_user_a1  uuid := gen_random_uuid();
  v_user_a2  uuid := gen_random_uuid();
  v_user_b1  uuid := gen_random_uuid();
begin
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('test.rs_club_a', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '66555444000505', 'Rua Um, 1',
          'Rosa Dias', '69999990050', 'Caio Nunes', '69999990051', 'test-rs-club-a')
  returning id into v_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('test.rs_club_b', 'Vila Exemplo', 'RO', 'A', 'LD-4', '66555444000606', 'Rua Dois, 2',
          'Lia Moura', '69999990052', 'Davi Rocha', '69999990053', 'test-rs-club-b')
  returning id into v_b;

  insert into member (club_id, first_name, last_name) values (v_a, 'Rosa', 'Dias') returning id into v_member_a1;
  insert into member (club_id, first_name, last_name) values (v_a, 'Caio', 'Nunes') returning id into v_member_a2;
  insert into member (club_id, first_name, last_name) values (v_b, 'Lia', 'Moura') returning id into v_member_b1;

  insert into auth.users (id, email) values
    (v_user_a1, 'presidente.rs.a@exemplo.test'),
    (v_user_a2, 'secretario.rs.a@exemplo.test'),
    (v_user_b1, 'presidente.rs.b@exemplo.test');

  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_a, 'president', v_member_a1, v_user_a1),
    (v_a, 'secretary', v_member_a2, v_user_a2),
    (v_b, 'president', v_member_b1, v_user_b1);

  insert into push_subscription (club_id, auth_user_id, endpoint, p256dh, auth) values
    (v_a, v_user_a1, 'https://push.exemplo.test/rs-a1', 'p256dh-a1', 'auth-a1'),
    (v_a, v_user_a2, 'https://push.exemplo.test/rs-a2', 'p256dh-a2', 'auth-a2'),
    (v_b, v_user_b1, 'https://push.exemplo.test/rs-b1', 'p256dh-b1', 'auth-b1');

  perform set_config('test.rs_club_a', v_a::text, true);
  perform set_config('test.rs_club_b', v_b::text, true);
  perform set_config('test.rs_user_a1', v_user_a1::text, true);
  perform set_config('test.rs_user_a2', v_user_a2::text, true);
end;
$$;

-- The targets of these clubs as "club|endpoint|p256dh|auth", in the order returned, read as the Edge Function.
create function test_rs_targets(p_club_ids uuid[]) returns text
language plpgsql as $$
declare
  v_targets text;
begin
  set local role service_role;
  select coalesce(
    string_agg(
      concat_ws('|',
        case t.club_id::text
          when current_setting('test.rs_club_a') then 'club_a'
          when current_setting('test.rs_club_b') then 'club_b'
        end,
        t.endpoint, t.p256dh, t.auth),
      ','),
    '')
    into v_targets
    from approval_reminder_targets(p_club_ids) t;
  reset role;
  return v_targets;
end;
$$;

-- Removes an expired subscription, as the Edge Function.
create function test_rs_forget(p_endpoint text) returns void
language plpgsql as $$
begin
  set local role service_role;
  perform forget_push_subscription(p_endpoint);
  reset role;
end;
$$;

-- Every stored subscription of the two clubs of this group, by endpoint.
create function test_rs_endpoints() returns text
language sql as $$
  select coalesce(string_agg(s.endpoint, ',' order by s.endpoint), '')
    from push_subscription s
   where s.club_id::text in (current_setting('test.rs_club_a'), current_setting('test.rs_club_b'));
$$;

create function test_rs_expect(p_label text, p_got text, p_expected text) returns void
language plpgsql as $$
begin
  if p_got is distinct from p_expected then
    raise exception 'FALHOU: %: expected "%", got "%"', p_label, p_expected, p_got;
  end if;
end;
$$;

savepoint caso_alvos_do_clube_devido;
-- REQ-039: Club A is due, president and secretary subscribed: the 2 subscriptions of Club A, none of Club B
do $$
begin
  perform test_rs_expect('targets of Club A',
    test_rs_targets(array[current_setting('test.rs_club_a')::uuid]),
    'club_a|https://push.exemplo.test/rs-a1|p256dh-a1|auth-a1,'
      || 'club_a|https://push.exemplo.test/rs-a2|p256dh-a2|auth-a2');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_alvos_do_clube_devido;

savepoint caso_diretoria_removida_nao_recebe;
-- REQ-039: a person removed from the board (no club_access) with an old subscription: not a target
do $$
begin
  delete from club_access where auth_user_id = current_setting('test.rs_user_a2')::uuid;

  perform test_rs_expect('targets of Club A',
    test_rs_targets(array[current_setting('test.rs_club_a')::uuid]),
    'club_a|https://push.exemplo.test/rs-a1|p256dh-a1|auth-a1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_removida_nao_recebe;

savepoint caso_inscricao_de_outro_clube_nao_recebe;
-- REQ-039: a subscription stored with Club A whose account now has club_access in Club B: not a target of Club A
do $$
declare
  v_user uuid := current_setting('test.rs_user_a2')::uuid;
  v_b    uuid := current_setting('test.rs_club_b')::uuid;
  v_member uuid;
begin
  delete from club_access where auth_user_id = v_user;
  insert into member (club_id, first_name, last_name) values (v_b, 'Caio', 'Nunes') returning id into v_member;
  insert into club_access (club_id, role, member_id, auth_user_id) values (v_b, 'secretary', v_member, v_user);

  perform test_rs_expect('targets of Club A',
    test_rs_targets(array[current_setting('test.rs_club_a')::uuid]),
    'club_a|https://push.exemplo.test/rs-a1|p256dh-a1|auth-a1');
  perform test_rs_expect('targets of Club B',
    test_rs_targets(array[v_b]),
    'club_b|https://push.exemplo.test/rs-b1|p256dh-b1|auth-b1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_inscricao_de_outro_clube_nao_recebe;

savepoint caso_sem_clube_devido_sem_alvo;
-- REQ-039: an empty or null list of due clubs: 0 rows
do $$
begin
  perform test_rs_expect('targets of an empty list', test_rs_targets(array[]::uuid[]), '');
  perform test_rs_expect('targets of a null list', test_rs_targets(null), '');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_clube_devido_sem_alvo;

savepoint caso_esquece_inscricao_vencida;
-- REQ-039: forgetting the endpoint of A1 removes only that row; an unknown endpoint changes nothing, no error
do $$
begin
  perform test_rs_forget('https://push.exemplo.test/rs-a1');
  perform test_rs_expect('subscriptions after forgetting A1', test_rs_endpoints(),
    'https://push.exemplo.test/rs-a2,https://push.exemplo.test/rs-b1');

  perform test_rs_forget('https://push.exemplo.test/rs-missing');
  perform test_rs_expect('subscriptions after forgetting an unknown endpoint', test_rs_endpoints(),
    'https://push.exemplo.test/rs-a2,https://push.exemplo.test/rs-b1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_esquece_inscricao_vencida;

savepoint caso_so_service_role_executa;
-- REQ-039: permission: anon and authenticated cannot execute the delivery functions; only service_role can
do $$
declare
  v_function text;
  v_role     text;
  v_sql      text;
begin
  foreach v_function in array array['approval_reminder_targets(uuid[])', 'forget_push_subscription(text)'] loop
    if not has_function_privilege('service_role', v_function, 'execute') then
      raise exception 'FALHOU: service_role cannot execute %', v_function;
    end if;
    foreach v_role in array array['anon', 'authenticated'] loop
      if has_function_privilege(v_role, v_function, 'execute') then
        raise exception 'FALHOU: % may execute %', v_role, v_function;
      end if;
    end loop;
  end loop;

  foreach v_role in array array['anon', 'authenticated'] loop
    if v_role = 'authenticated' then
      perform set_config('request.jwt.claims',
                         json_build_object('sub', current_setting('test.rs_user_a1'))::text, true);
    end if;
    execute format('set local role %I', v_role);
    foreach v_sql in array array[
      format('select * from approval_reminder_targets(array[%L]::uuid[])', current_setting('test.rs_club_a')),
      'select forget_push_subscription(''https://push.exemplo.test/rs-a1'')'
    ] loop
      begin
        execute v_sql;
        raise exception 'FALHOU: % ran: %', v_role, v_sql;
      exception when insufficient_privilege then
        null;
      end;
    end loop;
    reset role;
    perform set_config('request.jwt.claims', null, true);
  end loop;

  perform test_rs_expect('subscriptions after the refused calls', test_rs_endpoints(),
    'https://push.exemplo.test/rs-a1,https://push.exemplo.test/rs-a2,https://push.exemplo.test/rs-b1');
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_so_service_role_executa;

rollback to savepoint antes_do_envio_do_aviso;

savepoint antes_da_enquete_na_lista;

-- ═════ activity with a poll in the member list before its day (REQ-052) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João (member access) and Pedro (board access only), Club B with Ana. In 18 days: a dinner with a
-- poll and a meeting without one in Club A, and a dinner with a poll in Club B.
do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_ana      uuid;
  v_board    uuid;
  v_type_a   uuid;
  v_type_b   uuid;
  v_dinner   uuid;
  v_other    uuid;
  v_poll     uuid;
  v_deadline timestamptz := now() + interval '17 days';
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'mp-list-joao@example.test'),
    (v_user_b, 'mp-list-ana@example.test'),
    (v_user_p, 'mp-list-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Enquete Lista A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80111000000101', 'Rua Um, 1',
          'Pedro Lima', '69955580001', 'Marta Costa', '69955580002', 'test-poll-list-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Enquete Lista B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80111000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955580003', 'Rita Alves', '69955580004', 'test-poll-list-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955580005'),
    (v_club_b, v_ana, v_user_b, '69955580006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;
  select id into strict v_type_b from activity_type where club_id = v_club_b and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 18, 10)
  returning id into v_dinner;
  insert into activity_poll (club_id, activity_id, deadline)
  values (v_club_a, v_dinner, v_deadline)
  returning id into v_poll;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Reunião sem enquete', club_today(v_club_a) + 18, 10);
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_b, v_type_b, 'Jantar do clube B', club_today(v_club_a) + 18, 10)
  returning id into v_other;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_b, v_other, v_deadline);

  perform set_config('test.mp_club', v_club_a::text, true);
  perform set_config('test.mp_type', v_type_a::text, true);
  perform set_config('test.mp_dinner', v_dinner::text, true);
  perform set_config('test.mp_poll', v_poll::text, true);
  perform set_config('test.mp_deadline', v_deadline::text, true);
  perform set_config('test.mp_user_a', v_user_a::text, true);
  perform set_config('test.mp_user_b', v_user_b::text, true);
  perform set_config('test.mp_user_p', v_user_p::text, true);
end
$$;

savepoint caso_enquete_antes_do_dia;
-- REQ-052: dinner of 12/20 with a poll and deadline 12/19 at 18:00 registered on 12/01: on 12/02, 1 activity with its poll
do $$
declare
  v_count   int;
  v_matches int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  select count(*),
         count(*) filter (where m.poll_id = current_setting('test.mp_poll')::uuid
                            and m.poll_deadline = current_setting('test.mp_deadline')::timestamptz)
    into v_count, v_matches
    from member_activities() m
   where m.id = current_setting('test.mp_dinner')::uuid;
  if v_count <> 1 or v_matches <> 1 then
    raise exception 'FALHOU: % dinners and % with its poll instead of 1 and 1', v_count, v_matches;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_antes_do_dia;

savepoint caso_sem_enquete_fica_fora;
-- REQ-052: meeting of 12/20 without a poll registered on 12/01: on 12/02, 0 activities of 12/20 to mark
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities() where name = 'Reunião sem enquete';
  if v_count <> 0 then
    raise exception 'FALHOU: % meetings without a poll before the day instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_enquete_fica_fora;

savepoint caso_enquete_nao_abre_presenca;
-- REQ-052: on 12/02 João tries to mark attendance in the dinner of 12/20: 0 attendances
do $$
declare
  v_today  date := club_today(current_setting('test.mp_club')::uuid);
  v_dinner uuid := current_setting('test.mp_dinner')::uuid;
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  v_result := mark_my_attendance(v_dinner, v_today + 18);
  if v_result is distinct from 'not_open_yet' then
    raise exception 'FALHOU: mark before the day answered % instead of not_open_yet', v_result;
  end if;

  reset role;
  select count(*) into v_count from attendance where activity_id = v_dinner;
  if v_count <> 0 then
    raise exception 'FALHOU: % attendances instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_nao_abre_presenca;

savepoint caso_evento_do_dia_sem_enquete;
insert into activity (club_id, activity_type_id, name, date, points)
values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
        'Reunião de hoje', club_today(current_setting('test.mp_club')::uuid), 10);
-- REQ-052: an activity of today without a poll stays in the list, with no poll
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count
    from member_activities() m
   where m.name = 'Reunião de hoje' and m.poll_id is null and m.poll_deadline is null;
  if v_count <> 1 then
    raise exception 'FALHOU: % activities of today without a poll instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_evento_do_dia_sem_enquete;

savepoint caso_enquete_com_prazo_para_marcar_vencido;
-- REQ-052: an activity with a poll whose self check-in deadline has passed is out of the list
do $$
declare
  v_club     uuid := current_setting('test.mp_club')::uuid;
  v_activity uuid;
  v_count    int;
begin
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, current_setting('test.mp_type')::uuid, 'Jantar antigo',
          club_today(v_club) - 40, club_today(v_club) - 40, 10)
  returning id into v_activity;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club, v_activity, now() - interval '41 days');

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities() where id = v_activity;
  if v_count <> 0 then
    raise exception 'FALHOU: % old activities with a poll instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_com_prazo_para_marcar_vencido;

savepoint caso_ordem_com_enquete;
insert into activity (club_id, activity_type_id, name, date, points)
values (current_setting('test.mp_club')::uuid, current_setting('test.mp_type')::uuid,
        'Reunião de hoje', club_today(current_setting('test.mp_club')::uuid), 10);
-- REQ-052: the future dinner with a poll comes before the activity of today, 1 row each
do $$
declare
  v_names text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  select array_agg(m.name order by m.ordinality) into v_names
    from member_activities() with ordinality as m;
  if v_names is distinct from array['Jantar de confraternização', 'Reunião de hoje'] then
    raise exception 'FALHOU: wrong list: %', v_names;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_ordem_com_enquete;

savepoint caso_enquete_de_outro_clube;
-- REQ-052: each member sees only the activities with a poll of their own club
do $$
declare
  v_names text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_a'))::text, true);
  set local role authenticated;

  select array_agg(m.name) into v_names from member_activities() m;
  if v_names is distinct from array['Jantar de confraternização'] then
    raise exception 'FALHOU: member of club A sees %', v_names;
  end if;

  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_b'))::text, true);
  set local role authenticated;

  select array_agg(m.name) into v_names from member_activities() m;
  if v_names is distinct from array['Jantar do clube B'] then
    raise exception 'FALHOU: member of club B sees %', v_names;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_enquete_de_outro_clube;

savepoint caso_diretoria_sem_acesso;
-- REQ-052: the list is the member's one: board access without member access sees 0 activities
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mp_user_p'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities();
  if v_count <> 0 then
    raise exception 'FALHOU: board without member access sees % activities instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_sem_acesso;

savepoint caso_anonimo_sem_lista;
-- REQ-052: without sign in nobody runs the member list
do $$
begin
  if has_function_privilege('anon', 'member_activities()', 'execute') then
    raise exception 'FALHOU: anon may execute member_activities()';
  end if;
  if not has_function_privilege('authenticated', 'member_activities()', 'execute') then
    raise exception 'FALHOU: authenticated may not execute member_activities()';
  end if;

  set local role anon;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon ran member_activities()';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_sem_lista;

rollback to savepoint antes_da_enquete_na_lista;

savepoint antes_das_respostas_da_enquete;

-- ═════ poll answers "going" and "not going" (REQ-062) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João (member access) and Pedro (board access only), Club B with Ana. In Club A: a dinner in 18 days
-- with a poll, a 3 day campaign in 20 days with a poll and a meeting without one. In Club B: a dinner with a poll.
do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_ana      uuid;
  v_board    uuid;
  v_type_a   uuid;
  v_type_b   uuid;
  v_dinner   uuid;
  v_campaign uuid;
  v_meeting  uuid;
  v_other    uuid;
  v_deadline timestamptz := now() + interval '17 days';
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'rq-joao@example.test'),
    (v_user_b, 'rq-ana@example.test'),
    (v_user_p, 'rq-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Resposta A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80222000000101', 'Rua Um, 1',
          'Pedro Lima', '69955590001', 'Marta Costa', '69955590002', 'test-poll-answer-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Resposta B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80222000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955590003', 'Rita Alves', '69955590004', 'test-poll-answer-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955590005'),
    (v_club_b, v_ana, v_user_b, '69955590006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;
  select id into strict v_type_b from activity_type where club_id = v_club_b and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 18, 10)
  returning id into v_dinner;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Campanha de três dias', club_today(v_club_a) + 20, club_today(v_club_a) + 22, 10)
  returning id into v_campaign;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Reunião sem enquete', club_today(v_club_a) + 18, 10)
  returning id into v_meeting;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_b, v_type_b, 'Jantar do clube B', club_today(v_club_a) + 18, 10)
  returning id into v_other;
  insert into activity_poll (club_id, activity_id, deadline) values
    (v_club_a, v_dinner, v_deadline),
    (v_club_a, v_campaign, v_deadline),
    (v_club_b, v_other, v_deadline);

  perform set_config('test.rq_joao', v_joao::text, true);
  perform set_config('test.rq_dinner', v_dinner::text, true);
  perform set_config('test.rq_campaign', v_campaign::text, true);
  perform set_config('test.rq_meeting', v_meeting::text, true);
  perform set_config('test.rq_day', to_char(club_today(v_club_a) + 18, 'YYYY-MM-DD'), true);
  perform set_config('test.rq_day1', to_char(club_today(v_club_a) + 20, 'YYYY-MM-DD'), true);
  perform set_config('test.rq_day2', to_char(club_today(v_club_a) + 21, 'YYYY-MM-DD'), true);
  perform set_config('test.rq_day3', to_char(club_today(v_club_a) + 22, 'YYYY-MM-DD'), true);
  perform set_config('test.rq_outside', to_char(club_today(v_club_a) + 23, 'YYYY-MM-DD'), true);
  perform set_config('test.rq_user_a', v_user_a::text, true);
  perform set_config('test.rq_user_b', v_user_b::text, true);
  perform set_config('test.rq_user_p', v_user_p::text, true);
end
$$;

savepoint caso_vou_leva_dois;
-- REQ-062: João answers "going" and takes 2: 1 response with 2 guests and 1 day going
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: going with 2 answered % instead of answered', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid
     and r.guest_count = 2
     and d.day = current_setting('test.rq_day')::date
     and d.choice = 'going';
  if v_count <> 1 or (select count(*) from poll_response) <> 1 or (select count(*) from poll_response_day) <> 1 then
    raise exception 'FALHOU: expected 1 response with 2 guests and 1 day going';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_vou_leva_dois;

savepoint caso_nao_vou_sem_pessoas;
-- REQ-062: João answers "not going" (sending 3 guests): 0 guests and the day not going
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'not_going'), 3);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: not going answered % instead of answered', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid
     and r.guest_count = 0
     and d.day = current_setting('test.rq_day')::date
     and d.choice = 'not_going';
  if v_count <> 1 or (select count(*) from poll_response) <> 1 or (select count(*) from poll_response_day) <> 1 then
    raise exception 'FALHOU: expected 1 response with 0 guests and 1 day not_going';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_nao_vou_sem_pessoas;

savepoint caso_sem_escolha;
-- REQ-062: sending without choosing is refused: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, '{}'::jsonb, 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: empty choices answered % instead of choice_missing', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, null, 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: null choices answered % instead of choice_missing', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, '[]'::jsonb, 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: array choices answered % instead of choice_missing', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_escolha;

savepoint caso_escolha_invalida;
-- REQ-062: a day with a value other than going or not going, or null, is refused: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'maybe'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: unknown choice answered % instead of choice_missing', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), null::text), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: JSON null choice answered % instead of choice_missing', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_escolha_invalida;

savepoint caso_dia_faltando_ou_fora;
-- REQ-062: 3 day campaign with 2 days, a day outside it or a key that is not a date: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_campaign')::uuid, jsonb_build_object(current_setting('test.rq_day1'), 'going', current_setting('test.rq_day2'), 'going'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: 2 of 3 days answered % instead of choice_missing', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_campaign')::uuid, jsonb_build_object(current_setting('test.rq_day1'), 'going', current_setting('test.rq_day2'), 'going') || jsonb_build_object(current_setting('test.rq_outside'), 'going'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: day outside the activity answered % instead of choice_missing', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_campaign')::uuid, jsonb_build_object(current_setting('test.rq_day1'), 'going', current_setting('test.rq_day2'), 'going') || jsonb_build_object(current_setting('test.rq_day3'), 'going') || jsonb_build_object(current_setting('test.rq_outside'), 'going'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: extra day answered % instead of choice_missing', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_campaign')::uuid, jsonb_build_object(current_setting('test.rq_day1'), 'going', current_setting('test.rq_day2'), 'going') || jsonb_build_object('amanha', 'going'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: key that is not a date answered % instead of choice_missing', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_dia_faltando_ou_fora;

savepoint caso_tres_dias;
-- REQ-062: 3 day campaign going on 1 day and taking 2: 1 response with 3 days
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_campaign')::uuid, jsonb_build_object(current_setting('test.rq_day1'), 'going', current_setting('test.rq_day2'), 'not_going', current_setting('test.rq_day3'), 'not_going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: 3 days answered % instead of answered', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid and r.guest_count = 2;
  if v_count <> 3 or (select count(*) from poll_response) <> 1 then
    raise exception 'FALHOU: % days instead of 3 in 1 response', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_tres_dias;

savepoint caso_vou_sem_numero;
-- REQ-062: "going" without the number of guests is refused: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), null);
  if v_result is distinct from 'guest_count_missing' then
    raise exception 'FALHOU: going without number answered % instead of guest_count_missing', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_vou_sem_numero;

savepoint caso_numero_negativo;
-- REQ-062: "going" with -1 guests is refused: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), -1);
  if v_result is distinct from 'guest_count_missing' then
    raise exception 'FALHOU: going with -1 answered % instead of guest_count_missing', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_numero_negativo;

savepoint caso_zero_e_quarenta;
-- REQ-062: "going" with 0 and with 40 guests is accepted, with no upper limit
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: going with 0 answered % instead of answered', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid
     and r.guest_count = 0
     and d.day = current_setting('test.rq_day')::date
     and d.choice = 'going';
  if v_count <> 1 or (select count(*) from poll_response) <> 1 or (select count(*) from poll_response_day) <> 1 then
    raise exception 'FALHOU: expected 1 response with 0 guests and 1 day going';
  end if;
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 40);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: going with 40 answered % instead of answered', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid
     and r.guest_count = 40
     and d.day = current_setting('test.rq_day')::date
     and d.choice = 'going';
  if v_count <> 1 or (select count(*) from poll_response) <> 1 or (select count(*) from poll_response_day) <> 1 then
    raise exception 'FALHOU: expected 1 response with 40 guests and 1 day going';
  end if;
  set local role authenticated;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_zero_e_quarenta;

savepoint caso_responder_de_novo;
-- REQ-062: answering again ("going" with 2, then "not going") replaces the only response of the member
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: first answer answered % instead of answered', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'not_going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: second answer answered % instead of answered', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid
     and r.guest_count = 0
     and d.day = current_setting('test.rq_day')::date
     and d.choice = 'not_going';
  if v_count <> 1 or (select count(*) from poll_response) <> 1 or (select count(*) from poll_response_day) <> 1 then
    raise exception 'FALHOU: expected 1 response with 0 guests and 1 day not_going';
  end if;

  select count(*) into v_count from poll_response where updated_by = current_setting('test.rq_user_a')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % responses updated by João instead of 1', v_count;
  end if;

  -- Two equal submissions at once cannot create a second response.
  begin
    insert into poll_response (club_id, activity_poll_id, member_id)
    select club_id, activity_poll_id, member_id from poll_response;
    raise exception 'FALHOU: a second response of the same member was stored';
  exception
    when unique_violation then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_responder_de_novo;

savepoint caso_minha_resposta;
-- REQ-062: after answering, João reads his response with 2 guests and the day going
do $$
declare
  v_result text;
  v_count  int;
  v_matches int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: answer answered % instead of answered', v_result;
  end if;

  select count(*), count(*) filter (where m.member_id = current_setting('test.rq_joao')::uuid
                                      and m.guest_count = 2
                                      and m.choices = jsonb_build_object(current_setting('test.rq_day'), 'going'))
    into v_count, v_matches
    from my_poll_response(current_setting('test.rq_dinner')::uuid) m;
  if v_count <> 1 or v_matches <> 1 then
    raise exception 'FALHOU: % rows and % matching instead of 1 and 1', v_count, v_matches;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_minha_resposta;

savepoint caso_sem_resposta;
-- REQ-062: a member who has not answered reads 0 rows
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from my_poll_response(current_setting('test.rq_dinner')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: % rows without a response instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_resposta;

savepoint caso_evento_sem_enquete;
-- REQ-062: an activity without a poll, or that does not exist, cannot be answered
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_meeting')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: activity without poll answered % instead of poll_not_found', v_result;
  end if;
  v_result := answer_activity_poll(gen_random_uuid(), jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: unknown activity answered % instead of poll_not_found', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_evento_sem_enquete;

savepoint caso_outro_clube;
-- REQ-062: Ana of Club B neither answers nor reads the poll of Club A, and its responses stay intact
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: João answered % instead of answered', v_result;
  end if;

  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_b'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'not_going'), 0);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: member of club B answered % instead of poll_not_found', v_result;
  end if;
  select count(*) into v_count from my_poll_response(current_setting('test.rq_dinner')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: member of club B reads % responses of club A', v_count;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.rq_joao')::uuid
     and r.guest_count = 2
     and d.day = current_setting('test.rq_day')::date
     and d.choice = 'going';
  if v_count <> 1 or (select count(*) from poll_response) <> 1 or (select count(*) from poll_response_day) <> 1 then
    raise exception 'FALHOU: expected 1 response with 2 guests and 1 day going';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outro_clube;

savepoint caso_diretoria_sem_acesso;
-- REQ-062: board access without member access cannot answer: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_p'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: board without member access answered % instead of poll_not_found', v_result;
  end if;

  reset role;
  select count(*) into v_count from poll_response;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_sem_acesso;

savepoint caso_anonimo;
-- REQ-062: without sign in nobody answers or reads a response
do $$
begin
  if has_function_privilege('anon', 'answer_activity_poll(uuid, jsonb, int)', 'execute') then
    raise exception 'FALHOU: anon may execute answer_activity_poll(uuid, jsonb, int)';
  end if;
  if not has_function_privilege('authenticated', 'answer_activity_poll(uuid, jsonb, int)', 'execute') then
    raise exception 'FALHOU: authenticated may not execute answer_activity_poll(uuid, jsonb, int)';
  end if;
  if has_function_privilege('anon', 'my_poll_response(uuid)', 'execute') then
    raise exception 'FALHOU: anon may execute my_poll_response(uuid)';
  end if;
  if not has_function_privilege('authenticated', 'my_poll_response(uuid)', 'execute') then
    raise exception 'FALHOU: authenticated may not execute my_poll_response(uuid)';
  end if;

  set local role anon;
  begin
    perform answer_activity_poll(current_setting('test.rq_dinner')::uuid, jsonb_build_object(current_setting('test.rq_day'), 'going'), 2);
    raise exception 'FALHOU: anon ran answer_activity_poll';
  exception
    when insufficient_privilege then null;
  end;
  begin
    perform my_poll_response(current_setting('test.rq_dinner')::uuid);
    raise exception 'FALHOU: anon ran my_poll_response';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo;

savepoint caso_tabelas_travadas;
-- REQ-062: the response tables have no direct access: only the functions reach them
do $$
declare
  v_role      text;
  v_table     text;
  v_privilege text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.rq_user_a'))::text, true);
  set local role authenticated;

  reset role;
  foreach v_role in array array['anon', 'authenticated'] loop
    foreach v_table in array array['poll_response', 'poll_response_day'] loop
      foreach v_privilege in array array['select', 'insert', 'update', 'delete'] loop
        if has_table_privilege(v_role, v_table, v_privilege) then
          raise exception 'FALHOU: % may % on %', v_role, v_privilege, v_table;
        end if;
      end loop;
    end loop;
  end loop;

  set local role authenticated;
  begin
    perform 1 from poll_response;
    raise exception 'FALHOU: member read poll_response directly';
  exception
    when insufficient_privilege then null;
  end;
  begin
    perform 1 from poll_response_day;
    raise exception 'FALHOU: member read poll_response_day directly';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_tabelas_travadas;

rollback to savepoint antes_das_respostas_da_enquete;

savepoint antes_do_prazo_da_enquete;

-- ═════ poll deadline (REQ-063) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João and Club B with Ana. In Club A, 4 single day dinners in 18 days whose poll deadlines are 2 minutes
-- ahead, 1 minute ahead, now and 1 minute ago (now() is fixed inside the transaction).
do $$
declare
  v_club_a uuid;
  v_club_b uuid;
  v_joao   uuid;
  v_ana    uuid;
  v_type_a uuid;
  v_dinner uuid;
  v_case   record;
  v_user_a uuid := gen_random_uuid();
  v_user_b uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'pz-joao@example.test'),
    (v_user_b, 'pz-ana@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Prazo A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80333000000101', 'Rua Um, 1',
          'Pedro Lima', '69955580001', 'Marta Costa', '69955580002', 'test-poll-deadline-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Prazo B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80333000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955580003', 'Rita Alves', '69955580004', 'test-poll-deadline-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955580005'),
    (v_club_b, v_ana, v_user_b, '69955580006');

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  for v_case in
    select * from (values
      ('two', interval '2 minutes'),
      ('one', interval '1 minute'),
      ('now', interval '0'),
      ('late', interval '-1 minute')
    ) as c (key, until_deadline)
  loop
    insert into activity (club_id, activity_type_id, name, date, points)
    values (v_club_a, v_type_a, 'Jantar ' || v_case.key, club_today(v_club_a) + 18, 10)
    returning id into v_dinner;
    insert into activity_poll (club_id, activity_id, deadline)
    values (v_club_a, v_dinner, now() + v_case.until_deadline);
    perform set_config('test.pz_' || v_case.key, v_dinner::text, true);
  end loop;

  perform set_config('test.pz_joao', v_joao::text, true);
  perform set_config('test.pz_day', to_char(club_today(v_club_a) + 18, 'YYYY-MM-DD'), true);
  perform set_config('test.pz_user_a', v_user_a::text, true);
  perform set_config('test.pz_user_b', v_user_b::text, true);
end
$$;

savepoint caso_do_prazo;
-- REQ-063: answering at 17h58 of a 18h00 deadline is accepted
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_two')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: 2 minutes before answered % instead of answered', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.pz_two')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % responses instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: answering at 17h59 of a 18h00 deadline is accepted
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_one')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: 1 minute before answered % instead of answered', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.pz_one')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % responses instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: answering at 18h00 of a 18h00 deadline is refused: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_now')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'poll_closed' then
    raise exception 'FALHOU: at the deadline answered % instead of poll_closed', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.pz_now')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: answering at 18h01 of a 18h00 deadline is refused: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_late')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'poll_closed' then
    raise exception 'FALHOU: 1 minute after answered % instead of poll_closed', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.pz_late')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: after the deadline, an answer without a choice is refused because the poll is closed
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_late')::uuid, '{}'::jsonb, 2);
  if v_result is distinct from 'poll_closed' then
    raise exception 'FALHOU: closed poll without choice answered % instead of poll_closed', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.pz_late')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: going with 2 and then not going before the deadline: 1 response, not going, 0 guests
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_a'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_two')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: going answered % instead of answered', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.pz_two')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'not_going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: changed answer answered % instead of answered', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.pz_joao')::uuid
     and r.guest_count = 0
     and d.day = current_setting('test.pz_day')::date
     and d.choice = 'not_going';
  if v_count <> 1
     or (select count(*) from poll_response where member_id = current_setting('test.pz_joao')::uuid) <> 1 then
    raise exception 'FALHOU: expected 1 response with 0 guests and 1 day not_going';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: without sign in nobody answers, before or after the deadline
do $$
declare
begin
  set local role anon;
  begin
    perform answer_activity_poll(current_setting('test.pz_two')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
    raise exception 'FALHOU: anon answered an open poll';
  exception
    when insufficient_privilege then null;
  end;
  begin
    perform answer_activity_poll(current_setting('test.pz_late')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
    raise exception 'FALHOU: anon answered a closed poll';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

savepoint caso_do_prazo;
-- REQ-063: Ana of Club B gets poll_not_found for open and closed polls of Club A: the deadline is not revealed
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pz_user_b'))::text, true);
  set local role authenticated;

  v_result := answer_activity_poll(current_setting('test.pz_two')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: club B on an open poll answered % instead of poll_not_found', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.pz_late')::uuid, jsonb_build_object(current_setting('test.pz_day'), 'going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: club B on a closed poll answered % instead of poll_not_found', v_result;
  end if;
  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.pz_two')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_prazo;

rollback to savepoint antes_do_prazo_da_enquete;

savepoint antes_da_enquete_de_varios_dias;

-- ═════ multi-day poll (REQ-064) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João and Club B with Ana. In Club A, a campaign from 20 to 22 days ahead whose single poll deadline is
-- 1 minute ahead (19h59 of a 20h00 deadline; now() is fixed inside the transaction).
do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_ana      uuid;
  v_type_a   uuid;
  v_campaign uuid;
  v_poll     uuid;
  v_user_a   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'mdp-joao@example.test'),
    (v_user_b, 'mdp-ana@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Vários Dias A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80444000000101', 'Rua Um, 1',
          'Pedro Lima', '69955570001', 'Marta Costa', '69955570002', 'test-multi-day-poll-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Vários Dias B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80444000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955570003', 'Rita Alves', '69955570004', 'test-multi-day-poll-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955570005'),
    (v_club_b, v_ana, v_user_b, '69955570006');

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Campanha do agasalho', club_today(v_club_a) + 20, club_today(v_club_a) + 22, 10)
  returning id into v_campaign;
  insert into activity_poll (club_id, activity_id, deadline)
  values (v_club_a, v_campaign, now() + interval '1 minute')
  returning id into v_poll;

  perform set_config('test.mdp_joao', v_joao::text, true);
  perform set_config('test.mdp_campaign', v_campaign::text, true);
  perform set_config('test.mdp_poll', v_poll::text, true);
  perform set_config('test.mdp_d1', to_char(club_today(v_club_a) + 20, 'YYYY-MM-DD'), true);
  perform set_config('test.mdp_d2', to_char(club_today(v_club_a) + 21, 'YYYY-MM-DD'), true);
  perform set_config('test.mdp_d3', to_char(club_today(v_club_a) + 22, 'YYYY-MM-DD'), true);
  perform set_config('test.mdp_outside', to_char(club_today(v_club_a) + 23, 'YYYY-MM-DD'), true);
  perform set_config('test.mdp_user_a', v_user_a::text, true);
  perform set_config('test.mdp_user_b', v_user_b::text, true);
end
$$;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: campaign of 3 days, João goes on the second day only and takes 2: 1 response with 3 days and 2 guests
do $$
declare
  v_result text;
  v_days   text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'not_going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: campaign answer answered % instead of answered', v_result;
  end if;
  reset role;
  if (select count(*) from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid) <> 1
     or (select count(*)
           from poll_response r
          where r.activity_poll_id = current_setting('test.mdp_poll')::uuid
            and r.member_id = current_setting('test.mdp_joao')::uuid
            and r.guest_count = 2) <> 1 then
    raise exception 'FALHOU: campaign answer: expected 1 response of João with 2 guests';
  end if;
  select string_agg(to_char(d.day, 'YYYY-MM-DD') || '=' || d.choice, ',' order by d.day) into v_days
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_days is distinct from concat_ws(',',
       current_setting('test.mdp_d1') || '=not_going',
       current_setting('test.mdp_d2') || '=going',
       current_setting('test.mdp_d3') || '=not_going') then
    raise exception 'FALHOU: campaign answer: saved days %', v_days;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: the third day has no choice: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: missing third day answered % instead of choice_missing', v_result;
  end if;
  reset role;
  select count(*) into v_count from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: a day outside the campaign along with its 3 days: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'not_going',
    current_setting('test.mdp_outside'), 'going'), 2);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: day outside the campaign answered % instead of choice_missing', v_result;
  end if;
  reset role;
  select count(*) into v_count from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: João changes the third day to going 1 minute before the deadline: still 1 response, 3 days and 2 guests
do $$
declare
  v_result text;
  v_days   text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'not_going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: campaign answer answered % instead of answered', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: change before the deadline answered % instead of answered', v_result;
  end if;
  reset role;
  if (select count(*) from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid) <> 1
     or (select count(*)
           from poll_response r
          where r.activity_poll_id = current_setting('test.mdp_poll')::uuid
            and r.member_id = current_setting('test.mdp_joao')::uuid
            and r.guest_count = 2) <> 1 then
    raise exception 'FALHOU: change before the deadline: expected 1 response of João with 2 guests';
  end if;
  select string_agg(to_char(d.day, 'YYYY-MM-DD') || '=' || d.choice, ',' order by d.day) into v_days
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_days is distinct from concat_ws(',',
       current_setting('test.mdp_d1') || '=not_going',
       current_setting('test.mdp_d2') || '=going',
       current_setting('test.mdp_d3') || '=going') then
    raise exception 'FALHOU: change before the deadline: saved days %', v_days;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: at the deadline João tries to change the third day: 0 changes in the 3 days and in the guests
do $$
declare
  v_result text;
  v_days   text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'not_going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: campaign answer answered % instead of answered', v_result;
  end if;
  reset role;
  -- now() is fixed inside the transaction, so this is the exact deadline instant.
  update activity_poll set deadline = now() where id = current_setting('test.mdp_poll')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'going'), 5);
  if v_result is distinct from 'poll_closed' then
    raise exception 'FALHOU: change at the deadline answered % instead of poll_closed', v_result;
  end if;
  reset role;
  if (select count(*) from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid) <> 1
     or (select count(*)
           from poll_response r
          where r.activity_poll_id = current_setting('test.mdp_poll')::uuid
            and r.member_id = current_setting('test.mdp_joao')::uuid
            and r.guest_count = 2) <> 1 then
    raise exception 'FALHOU: change at the deadline: expected 1 response of João with 2 guests';
  end if;
  select string_agg(to_char(d.day, 'YYYY-MM-DD') || '=' || d.choice, ',' order by d.day) into v_days
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_days is distinct from concat_ws(',',
       current_setting('test.mdp_d1') || '=not_going',
       current_setting('test.mdp_d2') || '=going',
       current_setting('test.mdp_d3') || '=not_going') then
    raise exception 'FALHOU: change at the deadline: saved days %', v_days;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: Ana of Club B cannot answer the campaign of Club A: 0 responses
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.mdp_user_b'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'not_going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: club B answered % instead of poll_not_found', v_result;
  end if;
  reset role;
  select count(*) into v_count from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

savepoint caso_da_enquete_de_varios_dias;
-- REQ-064: without sign in nobody answers the campaign: 0 responses
do $$
declare
  v_count int;
begin
  set local role anon;
  begin
    perform answer_activity_poll(current_setting('test.mdp_campaign')::uuid, jsonb_build_object(
    current_setting('test.mdp_d1'), 'not_going',
    current_setting('test.mdp_d2'), 'going',
    current_setting('test.mdp_d3'), 'not_going'), 2);
    raise exception 'FALHOU: anon answered the campaign poll';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
  select count(*) into v_count from poll_response where activity_poll_id = current_setting('test.mdp_poll')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_da_enquete_de_varios_dias;

rollback to savepoint antes_da_enquete_de_varios_dias;

savepoint antes_do_vou_nao_e_presenca;

-- ═════ "Vou" is not attendance (REQ-065) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João and Pedro. A dinner today whose poll deadline is still 1 minute ahead, so both can answer "Vou"
-- and the attendance of the day is already open (now() is fixed inside the transaction).
do $$
declare
  v_club   uuid;
  v_joao   uuid;
  v_pedro  uuid;
  v_type   uuid;
  v_dinner uuid;
  v_day    date;
  v_user_j uuid := gen_random_uuid();
  v_user_p uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, 'gna-joao@example.test'),
    (v_user_p, 'gna-pedro@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Vou Não É Presença', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80555000000101', 'Rua Um, 1',
          'Carlos Lima', '69955580001', 'Marta Costa', '69955580002', 'test-going-is-not-attendance')
  returning id into v_club;

  insert into member (club_id, first_name, last_name) values (v_club, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club, 'Pedro', 'Alves') returning id into v_pedro;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club, v_joao, v_user_j, '69955580005'),
    (v_club, v_pedro, v_user_p, '69955580006');

  select id into strict v_type from activity_type where club_id = v_club and archived_at is null
   order by name limit 1;

  v_day := club_today(v_club);
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club, v_type, 'Jantar de confraternização', v_day, v_day, 10)
  returning id into v_dinner;
  insert into activity_poll (club_id, activity_id, deadline)
  values (v_club, v_dinner, now() + interval '1 minute');

  perform set_config('test.gna_club', v_club::text, true);
  perform set_config('test.gna_joao', v_joao::text, true);
  perform set_config('test.gna_pedro', v_pedro::text, true);
  perform set_config('test.gna_dinner', v_dinner::text, true);
  perform set_config('test.gna_day', to_char(v_day, 'YYYY-MM-DD'), true);
  perform set_config('test.gna_year', lions_year(v_day)::text, true);
  perform set_config('test.gna_user_j', v_user_j::text, true);
  perform set_config('test.gna_user_p', v_user_p::text, true);
end
$$;

savepoint caso_do_vou_nao_e_presenca;
-- REQ-065: João answered "Vou" and marks attendance on 20/12: 1 pending attendance
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.gna_user_j'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.gna_dinner')::uuid,
    jsonb_build_object(current_setting('test.gna_day'), 'going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: João answer answered % instead of answered', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.gna_dinner')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: "Vou" created % attendance(s) instead of 0', v_count;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.gna_user_j'))::text, true);
  set local role authenticated;
  v_result := mark_my_attendance(current_setting('test.gna_dinner')::uuid, current_setting('test.gna_day')::date);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: João marked % instead of marked', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where activity_id = current_setting('test.gna_dinner')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % attendance(s) instead of 1', v_count;
  end if;
  select count(*) into v_count from attendance
   where activity_id = current_setting('test.gna_dinner')::uuid
     and member_id = current_setting('test.gna_joao')::uuid
     and day = current_setting('test.gna_day')::date and status = 'pending';
  if v_count <> 1 then
    raise exception 'FALHOU: João attendance is not pending on the dinner day';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_vou_nao_e_presenca;

savepoint caso_do_vou_nao_e_presenca;
-- REQ-065: Pedro answered "Vou" and neither went nor marked attendance: 0 attendances, 0 points
do $$
declare
  v_result text;
  v_count  int;
  v_points int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.gna_user_p'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.gna_dinner')::uuid,
    jsonb_build_object(current_setting('test.gna_day'), 'going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: Pedro answer answered % instead of answered', v_result;
  end if;
  reset role;
  select count(*) into v_count from attendance where member_id = current_setting('test.gna_pedro')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: Pedro has % attendance(s) instead of 0', v_count;
  end if;
  select coalesce(sum(r.points), 0) into v_points
    from club_ranking(current_setting('test.gna_club')::uuid, current_setting('test.gna_year')::int) r
   where r.member_id = current_setting('test.gna_pedro')::uuid;
  if v_points <> 0 then
    raise exception 'FALHOU: Pedro got % points instead of 0', v_points;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_do_vou_nao_e_presenca;

rollback to savepoint antes_do_vou_nao_e_presenca;

savepoint antes_da_enquete_cancelada;

-- ═════ poll of a canceled activity (REQ-066) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João (member access) and Pedro (board), Club B with Ana. In Club A, all with a poll: a dinner in 4 days
-- whose deadline is 3 days ahead (canceled inside the cases), a canceled dinner of today, a canceled dinner of
-- yesterday and a dinner of yesterday that is not canceled.
do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_joao      uuid;
  v_ana       uuid;
  v_board     uuid;
  v_type_a    uuid;
  v_dinner    uuid;
  v_today     uuid;
  v_yesterday uuid;
  v_kept      uuid;
  v_user_a    uuid := gen_random_uuid();
  v_user_b    uuid := gen_random_uuid();
  v_user_p    uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_a, 'cp-joao@example.test'),
    (v_user_b, 'cp-ana@example.test'),
    (v_user_p, 'cp-board@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Enquete Cancelada A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80666000000101', 'Rua Um, 1',
          'Pedro Lima', '69955580001', 'Marta Costa', '69955580002', 'test-canceled-poll-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Enquete Cancelada B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80666000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955580003', 'Rita Alves', '69955580004', 'test-canceled-poll-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_a, '69955580005'),
    (v_club_b, v_ana, v_user_b, '69955580006');
  insert into club_access (club_id, role, member_id, auth_user_id)
  values (v_club_a, 'president', v_board, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 4, 10)
  returning id into v_dinner;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_dinner, now() + interval '3 days');

  insert into activity (club_id, activity_type_id, name, date, points, canceled_at)
  values (v_club_a, v_type_a, 'Jantar cancelado de hoje', club_today(v_club_a), 10, now())
  returning id into v_today;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_today, now() - interval '1 day');

  insert into activity (club_id, activity_type_id, name, date, points, canceled_at)
  values (v_club_a, v_type_a, 'Jantar cancelado de ontem', club_today(v_club_a) - 1, 10, now())
  returning id into v_yesterday;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_yesterday, now() - interval '2 days');

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de ontem', club_today(v_club_a) - 1, 10)
  returning id into v_kept;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_kept, now() - interval '2 days');

  perform set_config('test.cp_joao', v_joao::text, true);
  perform set_config('test.cp_dinner', v_dinner::text, true);
  perform set_config('test.cp_today', v_today::text, true);
  perform set_config('test.cp_yesterday', v_yesterday::text, true);
  perform set_config('test.cp_kept', v_kept::text, true);
  perform set_config('test.cp_day', to_char(club_today(v_club_a) + 4, 'YYYY-MM-DD'), true);
  perform set_config('test.cp_user_a', v_user_a::text, true);
  perform set_config('test.cp_user_b', v_user_b::text, true);
  perform set_config('test.cp_user_p', v_user_p::text, true);
end
$$;

savepoint caso_cancelada_na_lista;
-- REQ-066: João answered "Vou" on the dinner of 12/20, canceled on 12/15, and opens it on 12/16: 1 canceled dinner
-- with its poll in the list
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.cp_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: going before the cancel answered % instead of answered', v_result;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_p'))::text, true);
  update activity set canceled_at = now(), canceled_by = current_setting('test.cp_user_p')::uuid
   where id = current_setting('test.cp_dinner')::uuid;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  select count(*) into v_count
    from member_activities() m
   where m.id = current_setting('test.cp_dinner')::uuid
     and m.canceled_at is not null
     and m.poll_id is not null;
  if v_count <> 1 then
    raise exception 'FALHOU: % canceled dinners with a poll in the list instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_na_lista;

savepoint caso_cancelada_recusa_resposta;
-- REQ-066: João answered "Vou" on the dinner of 12/20, canceled on 12/15, and answers again on 12/16: refused with
-- activity_canceled, 0 answers accepted (the saved "Vou" with 2 stays as it was)
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.cp_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: going before the cancel answered % instead of answered', v_result;
  end if;

  reset role;
  update activity set canceled_at = now() where id = current_setting('test.cp_dinner')::uuid;

  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.cp_day'), 'not_going'), 0);
  if v_result is distinct from 'activity_canceled' then
    raise exception 'FALHOU: answer to a canceled dinner answered % instead of activity_canceled', v_result;
  end if;
  v_result := answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.cp_day'), 'going'), 5);
  if v_result is distinct from 'activity_canceled' then
    raise exception 'FALHOU: second answer to a canceled dinner answered % instead of activity_canceled', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.cp_joao')::uuid
     and r.guest_count = 2
     and d.day = current_setting('test.cp_day')::date
     and d.choice = 'going';
  if v_count <> 1
     or (select count(*) from poll_response where member_id = current_setting('test.cp_joao')::uuid) <> 1 then
    raise exception 'FALHOU: the answer changed after the cancel';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_recusa_resposta;

savepoint caso_cancelada_sem_resposta;
-- REQ-066: a canceled dinner without any earlier answer: refused with activity_canceled, 0 answers saved
do $$
declare
  v_result text;
  v_count  int;
begin
  update activity set canceled_at = now() where id = current_setting('test.cp_dinner')::uuid;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.cp_day'), 'going'), 2);
  if v_result is distinct from 'activity_canceled' then
    raise exception 'FALHOU: first answer to a canceled dinner answered % instead of activity_canceled', v_result;
  end if;

  reset role;
  select count(*) into v_count
    from poll_response r
    join activity_poll p on p.id = r.activity_poll_id
   where p.activity_id = current_setting('test.cp_dinner')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % responses instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_sem_resposta;

savepoint caso_cancelada_no_dia;
-- REQ-066: the canceled dinner of 12/20 stays in the list until the end of 12/20
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count
    from member_activities() m
   where m.id = current_setting('test.cp_today')::uuid
     and m.canceled_at is not null;
  if v_count <> 1 then
    raise exception 'FALHOU: % canceled dinners of today instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_no_dia;

savepoint caso_cancelada_some_no_dia_seguinte;
-- REQ-066: on 12/21: 0 activities of the canceled dinner of 12/20 in the list
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities() where id = current_setting('test.cp_yesterday')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % canceled dinners of yesterday instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_some_no_dia_seguinte;

savepoint caso_nao_cancelada_fica;
-- REQ-066: on 12/21, the dinner of 12/20 with a poll that is not canceled stays in the list
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_a'))::text, true);
  set local role authenticated;

  select count(*) into v_count from member_activities() where id = current_setting('test.cp_kept')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % dinners of yesterday not canceled instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_nao_cancelada_fica;

savepoint caso_cancelada_sem_aviso;
-- REQ-066: the dinner of 12/20 is canceled: 0 notices on the phone (no new row in any notice table)
do $$
declare
  v_reminders     int;
  v_subscriptions int;
begin
  select count(*) into v_reminders from approval_reminder;
  select count(*) into v_subscriptions from push_subscription;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_p'))::text, true);
  set local role authenticated;
  update activity set canceled_at = now(), canceled_by = current_setting('test.cp_user_p')::uuid
   where id = current_setting('test.cp_dinner')::uuid;
  reset role;

  if not exists (select 1 from activity where id = current_setting('test.cp_dinner')::uuid
                                          and canceled_at is not null) then
    raise exception 'FALHOU: the board could not cancel the dinner';
  end if;
  if (select count(*) from approval_reminder) <> v_reminders then
    raise exception 'FALHOU: the cancel created an approval reminder';
  end if;
  if (select count(*) from push_subscription) <> v_subscriptions then
    raise exception 'FALHOU: the cancel created a push subscription';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_sem_aviso;

savepoint caso_cancelada_anonimo;
-- REQ-066: without sign in nobody lists nor answers the canceled dinner
do $$
begin
  update activity set canceled_at = now() where id = current_setting('test.cp_dinner')::uuid;
  set local role anon;
  begin
    perform * from member_activities();
    raise exception 'FALHOU: anon listed the member activities';
  exception
    when insufficient_privilege then null;
  end;
  begin
    perform answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                 jsonb_build_object(current_setting('test.cp_day'), 'going'), 2);
    raise exception 'FALHOU: anon answered a canceled poll';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_anonimo;

savepoint caso_cancelada_outro_clube;
-- REQ-066: Ana of Club B gets poll_not_found on the canceled dinner of Club A and does not list it: the cancel is not
-- revealed
do $$
declare
  v_result text;
  v_count  int;
begin
  update activity set canceled_at = now() where id = current_setting('test.cp_dinner')::uuid;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.cp_user_b'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.cp_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.cp_day'), 'going'), 2);
  if v_result is distinct from 'poll_not_found' then
    raise exception 'FALHOU: club B on a canceled poll answered % instead of poll_not_found', v_result;
  end if;
  select count(*) into v_count
    from member_activities()
   where id in (current_setting('test.cp_dinner')::uuid, current_setting('test.cp_today')::uuid);
  if v_count <> 0 then
    raise exception 'FALHOU: club B listed % canceled dinners of club A instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_cancelada_outro_clube;

rollback to savepoint antes_da_enquete_cancelada;

savepoint antes_do_resultado_da_enquete;

-- ═════ result of an activity poll (REQ-067) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João and Maria (member access), Carlos (no answer), Lúcia (inactive) and Pedro (board); Club B with
-- Paulo (board). A dinner of Club A in 4 days, with a poll whose deadline is 3 days ahead.
do $$
declare
  v_club_a  uuid;
  v_club_b  uuid;
  v_joao    uuid;
  v_maria   uuid;
  v_carlos  uuid;
  v_lucia   uuid;
  v_board   uuid;
  v_paulo   uuid;
  v_type_a  uuid;
  v_dinner  uuid;
  v_user_j  uuid := gen_random_uuid();
  v_user_m  uuid := gen_random_uuid();
  v_user_p  uuid := gen_random_uuid();
  v_user_b  uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, 'pr-joao@example.test'),
    (v_user_m, 'pr-maria@example.test'),
    (v_user_p, 'pr-board@example.test'),
    (v_user_b, 'pr-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Resultado Enquete A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80667000000101', 'Rua Um, 1',
          'Pedro Lima', '69955590001', 'Marta Costa', '69955590002', 'test-poll-result-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Resultado Enquete B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80667000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955590003', 'Rita Alves', '69955590004', 'test-poll-result-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Maria', 'Souza') returning id into v_maria;
  insert into member (club_id, first_name, last_name)
  values (v_club_a, 'Carlos', 'Menezes') returning id into v_carlos;
  insert into member (club_id, first_name, last_name, active)
  values (v_club_a, 'Lúcia', 'Prado', false) returning id into v_lucia;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_paulo;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955590005'),
    (v_club_a, v_maria, v_user_m, '69955590006');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board, v_user_p),
    (v_club_b, 'president', v_paulo, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 4, 10)
  returning id into v_dinner;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_dinner, now() + interval '3 days');

  perform set_config('test.pr_club_a', v_club_a::text, true);
  perform set_config('test.pr_joao', v_joao::text, true);
  perform set_config('test.pr_maria', v_maria::text, true);
  perform set_config('test.pr_carlos', v_carlos::text, true);
  perform set_config('test.pr_lucia', v_lucia::text, true);
  perform set_config('test.pr_board', v_board::text, true);
  perform set_config('test.pr_dinner', v_dinner::text, true);
  perform set_config('test.pr_day', to_char(club_today(v_club_a) + 4, 'YYYY-MM-DD'), true);
  perform set_config('test.pr_user_j', v_user_j::text, true);
  perform set_config('test.pr_user_m', v_user_m::text, true);
  perform set_config('test.pr_user_p', v_user_p::text, true);
  perform set_config('test.pr_user_b', v_user_b::text, true);
end
$$;

-- João answers "Vou" and takes 2; Maria answers "Não vou".
do $$
declare
  v_result text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pr_user_j'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.pr_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.pr_day'), 'going'), 2);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: João answered % instead of answered', v_result;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pr_user_m'))::text, true);
  v_result := answer_activity_poll(current_setting('test.pr_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.pr_day'), 'not_going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: Maria answered % instead of answered', v_result;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);

savepoint caso_resultado_diretoria;
-- REQ-067: dinner of 12/20, João "Vou" with 2 and Maria "Não vou": the board gets 1 row per active member, with the
-- choices and the number
do $$
declare
  v_count  int;
  v_active int;
  v_row    record;
begin
  select count(*) into v_active from member where club_id = current_setting('test.pr_club_a')::uuid and active;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pr_user_p'))::text, true);
  set local role authenticated;

  select count(*) into v_count from activity_poll_result(current_setting('test.pr_dinner')::uuid);
  if v_count <> v_active then
    raise exception 'FALHOU: the result has % rows instead of % (1 per active member)', v_count, v_active;
  end if;

  select * into v_row from activity_poll_result(current_setting('test.pr_dinner')::uuid)
   where member_id = current_setting('test.pr_joao')::uuid;
  if v_row.full_name is distinct from 'João Silva'
     or v_row.guest_count is distinct from 2
     or v_row.choices is distinct from jsonb_build_object(current_setting('test.pr_day'), 'going') then
    raise exception 'FALHOU: row of João is % / % / % instead of João Silva / 2 / going',
      v_row.full_name, v_row.guest_count, v_row.choices;
  end if;

  select * into v_row from activity_poll_result(current_setting('test.pr_dinner')::uuid)
   where member_id = current_setting('test.pr_maria')::uuid;
  if v_row.full_name is distinct from 'Maria Souza'
     or v_row.guest_count is distinct from 0
     or v_row.choices is distinct from jsonb_build_object(current_setting('test.pr_day'), 'not_going') then
    raise exception 'FALHOU: row of Maria is % / % / % instead of Maria Souza / 0 / not_going',
      v_row.full_name, v_row.guest_count, v_row.choices;
  end if;

  select * into v_row from activity_poll_result(current_setting('test.pr_dinner')::uuid)
   where member_id = current_setting('test.pr_carlos')::uuid;
  if not found then
    raise exception 'FALHOU: Carlos, active without answer, is not in the result';
  end if;
  if v_row.full_name is distinct from 'Carlos Menezes' or v_row.guest_count is not null or v_row.choices is not null then
    raise exception 'FALHOU: row of Carlos is % / % / % instead of Carlos Menezes / null / null',
      v_row.full_name, v_row.guest_count, v_row.choices;
  end if;

  select count(*) into v_count from activity_poll_result(current_setting('test.pr_dinner')::uuid)
   where member_id = current_setting('test.pr_board')::uuid and choices is null;
  if v_count <> 1 then
    raise exception 'FALHOU: Pedro, active without answer, has % rows instead of 1', v_count;
  end if;

  select count(*) into v_count from activity_poll_result(current_setting('test.pr_dinner')::uuid)
   where member_id = current_setting('test.pr_lucia')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: the inactive Lúcia has % rows instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_resultado_diretoria;

savepoint caso_resultado_outro_clube;
-- REQ-067: the board of Club B gets 0 rows of Club A: the result is refused
do $$
declare
  v_count int := 0;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pr_user_b'))::text, true);
  set local role authenticated;
  begin
    select count(*) into v_count from activity_poll_result(current_setting('test.pr_dinner')::uuid);
    raise exception 'FALHOU: club B board read % rows of the club A result', v_count;
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_resultado_outro_clube;

savepoint caso_resultado_associado;
-- REQ-067: a member (João, who answered) asking for the result is refused
do $$
declare
  v_count int := 0;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pr_user_j'))::text, true);
  set local role authenticated;
  begin
    select count(*) into v_count from activity_poll_result(current_setting('test.pr_dinner')::uuid);
    raise exception 'FALHOU: a member read % rows of the result', v_count;
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_resultado_associado;

savepoint caso_resultado_anonimo;
-- REQ-067: without sign in nobody reads the result
do $$
begin
  set local role anon;
  begin
    perform * from activity_poll_result(current_setting('test.pr_dinner')::uuid);
    raise exception 'FALHOU: anon read the poll result';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_resultado_anonimo;

rollback to savepoint antes_do_resultado_da_enquete;

savepoint antes_do_sem_resposta_da_enquete;

-- ═════ members without an answer to the poll, with the WhatsApp of the Access (REQ-068) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João (Access, answers "Vou"), Carlos (Access (69) 99999-0004, no answer), Antônio (no Access, no
-- answer) and Pedro (board); Club B with Paulo (board). A dinner of Club A in 4 days, with a poll.
do $$
declare
  v_club_a  uuid;
  v_club_b  uuid;
  v_joao    uuid;
  v_carlos  uuid;
  v_antonio uuid;
  v_board   uuid;
  v_paulo   uuid;
  v_type_a  uuid;
  v_dinner  uuid;
  v_user_j  uuid := gen_random_uuid();
  v_user_c  uuid := gen_random_uuid();
  v_user_p  uuid := gen_random_uuid();
  v_user_b  uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, 'sr-joao@example.test'),
    (v_user_c, 'sr-carlos@example.test'),
    (v_user_p, 'sr-board@example.test'),
    (v_user_b, 'sr-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sem Resposta A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80668000000101', 'Rua Um, 1',
          'Pedro Lima', '69955591001', 'Marta Costa', '69955591002', 'test-poll-no-response-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sem Resposta B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80668000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955591003', 'Rita Alves', '69955591004', 'test-poll-no-response-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name)
  values (v_club_a, 'Carlos', 'Menezes') returning id into v_carlos;
  insert into member (club_id, first_name, last_name)
  values (v_club_a, 'Antônio', 'Ribeiro') returning id into v_antonio;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_board;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_paulo;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955591005'),
    (v_club_a, v_carlos, v_user_c, '69999990004');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_board, v_user_p),
    (v_club_b, 'president', v_paulo, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 4, 10)
  returning id into v_dinner;
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_dinner, now() + interval '3 days');

  perform set_config('test.sr_joao', v_joao::text, true);
  perform set_config('test.sr_carlos', v_carlos::text, true);
  perform set_config('test.sr_antonio', v_antonio::text, true);
  perform set_config('test.sr_board', v_board::text, true);
  perform set_config('test.sr_dinner', v_dinner::text, true);
  perform set_config('test.sr_day', to_char(club_today(v_club_a) + 4, 'YYYY-MM-DD'), true);
  perform set_config('test.sr_user_j', v_user_j::text, true);
  perform set_config('test.sr_user_c', v_user_c::text, true);
  perform set_config('test.sr_user_p', v_user_p::text, true);
  perform set_config('test.sr_user_b', v_user_b::text, true);
end
$$;

-- João answers "Vou".
do $$
declare
  v_result text;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.sr_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.sr_day'), 'going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: João answered % instead of answered', v_result;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);

savepoint caso_sem_resposta_diretoria;
-- REQ-068: Carlos without an answer, with Access (69) 99999-0004: the board gets his row with the WhatsApp;
-- Antônio without Access: his row has no WhatsApp
do $$
declare
  v_row record;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_p'))::text, true);
  set local role authenticated;

  select * into v_row from activity_poll_result(current_setting('test.sr_dinner')::uuid)
   where member_id = current_setting('test.sr_carlos')::uuid;
  if not found then
    raise exception 'FALHOU: Carlos, active without answer, is not in the result';
  end if;
  if v_row.choices is not null or v_row.whatsapp is distinct from '69999990004' then
    raise exception 'FALHOU: row of Carlos is % / % instead of null / 69999990004', v_row.choices, v_row.whatsapp;
  end if;

  select * into v_row from activity_poll_result(current_setting('test.sr_dinner')::uuid)
   where member_id = current_setting('test.sr_antonio')::uuid;
  if not found then
    raise exception 'FALHOU: Antônio, active without answer, is not in the result';
  end if;
  if v_row.choices is not null or v_row.whatsapp is not null then
    raise exception 'FALHOU: row of Antônio is % / % instead of null / null', v_row.choices, v_row.whatsapp;
  end if;

  select * into v_row from activity_poll_result(current_setting('test.sr_dinner')::uuid)
   where member_id = current_setting('test.sr_joao')::uuid;
  if v_row.choices is null or v_row.whatsapp is distinct from '69955591005' then
    raise exception 'FALHOU: row of João is % / % instead of going / 69955591005', v_row.choices, v_row.whatsapp;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_resposta_diretoria;

savepoint caso_sem_resposta_outro_clube;
-- REQ-068: the board of Club B does not get the WhatsApp of Carlos, of Club A
do $$
declare
  v_count int := 0;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_b'))::text, true);
  set local role authenticated;
  begin
    select count(*) into v_count from activity_poll_result(current_setting('test.sr_dinner')::uuid)
     where whatsapp is not null;
    raise exception 'FALHOU: club B board read % WhatsApp numbers of club A', v_count;
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_resposta_outro_clube;

savepoint caso_sem_resposta_associado;
-- REQ-068: a member (Carlos himself) does not get the WhatsApp numbers of the club
do $$
declare
  v_count int := 0;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_c'))::text, true);
  set local role authenticated;
  begin
    select count(*) into v_count from activity_poll_result(current_setting('test.sr_dinner')::uuid)
     where whatsapp is not null;
    raise exception 'FALHOU: a member read % WhatsApp numbers of the club', v_count;
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_resposta_associado;

savepoint caso_sem_resposta_anonimo;
-- REQ-068: without sign in nobody gets the WhatsApp numbers
do $$
begin
  set local role anon;
  begin
    perform * from activity_poll_result(current_setting('test.sr_dinner')::uuid);
    raise exception 'FALHOU: anon read the WhatsApp numbers of the poll result';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sem_resposta_anonimo;

rollback to savepoint antes_do_sem_resposta_da_enquete;

savepoint antes_da_marcacao_da_diretoria;

-- ═════ the board marks the answer of a member (REQ-069) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with Antônio and Carlos (no app), João (member access) and Pedro (president, a member too); Club B with
-- Paulo (president) and Rui. A dinner of Club A in 4 days, with a poll whose deadline passed 1 hour ago.
do $$
declare
  v_club_a  uuid;
  v_club_b  uuid;
  v_antonio uuid;
  v_carlos  uuid;
  v_joao    uuid;
  v_pedro   uuid;
  v_paulo   uuid;
  v_rui     uuid;
  v_type_a  uuid;
  v_dinner  uuid;
  v_user_j  uuid := gen_random_uuid();
  v_user_p  uuid := gen_random_uuid();
  v_user_b  uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, 'dm-joao@example.test'),
    (v_user_p, 'dm-board@example.test'),
    (v_user_b, 'dm-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Marcação Enquete A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80669000000101', 'Rua Um, 1',
          'Pedro Lima', '69955591001', 'Marta Costa', '69955591002', 'test-poll-mark-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Marcação Enquete B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80669000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955591003', 'Rita Alves', '69955591004', 'test-poll-mark-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name)
  values (v_club_a, 'Antônio', 'Ribeiro') returning id into v_antonio;
  insert into member (club_id, first_name, last_name)
  values (v_club_a, 'Carlos', 'Menezes') returning id into v_carlos;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_pedro;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_paulo;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Rui', 'Campos') returning id into v_rui;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955591005');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_pedro, v_user_p),
    (v_club_b, 'president', v_paulo, v_user_b);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 4, 10)
  returning id into v_dinner;
  -- REQ-069: the deadline already passed, and the board still marks
  insert into activity_poll (club_id, activity_id, deadline) values (v_club_a, v_dinner, now() - interval '1 hour');

  perform set_config('test.dm_club_a', v_club_a::text, true);
  perform set_config('test.dm_antonio', v_antonio::text, true);
  perform set_config('test.dm_carlos', v_carlos::text, true);
  perform set_config('test.dm_joao', v_joao::text, true);
  perform set_config('test.dm_pedro', v_pedro::text, true);
  perform set_config('test.dm_rui', v_rui::text, true);
  perform set_config('test.dm_dinner', v_dinner::text, true);
  perform set_config('test.dm_day', to_char(club_today(v_club_a) + 4, 'YYYY-MM-DD'), true);
  perform set_config('test.dm_user_j', v_user_j::text, true);
  perform set_config('test.dm_user_p', v_user_p::text, true);
  perform set_config('test.dm_user_b', v_user_b::text, true);
end
$$;

savepoint caso_marcacao_vou_sem_acompanhante;
-- REQ-069: the board marks "Vou" for Antônio, without a guest: 1 answer, Total de pessoas +1
do $$
declare
  v_result text;
  v_total  int;
  v_row    record;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_antonio')::uuid,
                                 jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: the board marked Antônio with % instead of marked', v_result;
  end if;
  reset role;

  select r.guest_count, r.updated_by, d.choice into strict v_row
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.dm_antonio')::uuid;
  if v_row.choice <> 'going' or v_row.guest_count <> 0 then
    raise exception 'FALHOU: Antônio saved as % with %', v_row.choice, v_row.guest_count;
  end if;
  if v_row.updated_by is distinct from current_setting('test.dm_user_p')::uuid then
    raise exception 'FALHOU: updated_by is % instead of the board user', v_row.updated_by;
  end if;

  select coalesce(sum(1 + r.guest_count), 0) into v_total
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id and d.choice = 'going'
   where r.club_id = current_setting('test.dm_club_a')::uuid;
  if v_total <> 1 then
    raise exception 'FALHOU: Total de pessoas is % instead of 1', v_total;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_vou_sem_acompanhante;

savepoint caso_marcacao_nao_vou;
-- REQ-069: the board calls Carlos and marks "Não vou": 1 answer, Total de pessoas +0
do $$
declare
  v_result text;
  v_row    record;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_carlos')::uuid,
                                 jsonb_build_object(current_setting('test.dm_day'), 'not_going'), 3);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: the board marked Carlos with % instead of marked', v_result;
  end if;
  reset role;

  select r.guest_count, d.choice into strict v_row
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id
   where r.member_id = current_setting('test.dm_carlos')::uuid;
  if v_row.choice <> 'not_going' or v_row.guest_count <> 0 then
    raise exception 'FALHOU: Carlos saved as % with % instead of not_going with 0', v_row.choice, v_row.guest_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_nao_vou;

savepoint caso_marcacao_presidente;
-- REQ-069: the president answers "Vou" for himself and takes 1: Total de pessoas +2
do $$
declare
  v_result text;
  v_total  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_pedro')::uuid,
                                 jsonb_build_object(current_setting('test.dm_day'), 'going'), 1);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: the president marked himself with % instead of marked', v_result;
  end if;
  reset role;

  select coalesce(sum(1 + r.guest_count), 0) into v_total
    from poll_response r
    join poll_response_day d on d.poll_response_id = r.id and d.choice = 'going'
   where r.club_id = current_setting('test.dm_club_a')::uuid;
  if v_total <> 2 then
    raise exception 'FALHOU: Total de pessoas is % instead of 2', v_total;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_presidente;

savepoint caso_marcacao_depois_do_prazo;
-- REQ-069: deadline 12/19 at 18h00, at 19h00 Carlos calls and the board marks "Vou": 1 answer accepted
do $$
declare
  v_result text;
  v_count  int;
begin
  if (select deadline from activity_poll where activity_id = current_setting('test.dm_dinner')::uuid) >= now() then
    raise exception 'FALHOU: the deadline of the poll has not passed';
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_carlos')::uuid,
                                 jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: the board marked after the deadline with % instead of marked', v_result;
  end if;
  reset role;

  select count(*) into v_count from poll_response where member_id = current_setting('test.dm_carlos')::uuid;
  if v_count <> 1 then
    raise exception 'FALHOU: % answers of Carlos instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_depois_do_prazo;

savepoint caso_marcacao_recusas;
-- REQ-069: without a choice, or "Vou" without the number, nothing is saved
do $$
declare
  v_result text;
  v_count  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_antonio')::uuid,
                                 '{}'::jsonb, 0);
  if v_result is distinct from 'choice_missing' then
    raise exception 'FALHOU: an empty mark gave % instead of choice_missing', v_result;
  end if;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_antonio')::uuid,
                                 jsonb_build_object(current_setting('test.dm_day'), 'going'), null);
  if v_result is distinct from 'guest_count_missing' then
    raise exception 'FALHOU: "Vou" without the number gave % instead of guest_count_missing', v_result;
  end if;
  reset role;

  select count(*) into v_count from poll_response where member_id = current_setting('test.dm_antonio')::uuid;
  if v_count <> 0 then
    raise exception 'FALHOU: % answers saved after a refusal', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_recusas;

savepoint caso_marcacao_cancelado;
-- REQ-066: the board cannot mark an answer on a canceled activity
do $$
declare
  v_result text;
begin
  update activity set canceled_at = now() where id = current_setting('test.dm_dinner')::uuid;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_carlos')::uuid,
                                 jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
  if v_result is distinct from 'activity_canceled' then
    raise exception 'FALHOU: a canceled activity gave % instead of activity_canceled', v_result;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_cancelado;

savepoint caso_marcacao_outro_clube;
-- REQ-069: the board of Club B cannot mark a member of Club A
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_b'))::text, true);
  set local role authenticated;
  begin
    perform mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_carlos')::uuid,
                               jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
    raise exception 'FALHOU: the board of Club B marked a member of Club A';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_outro_clube;

savepoint caso_marcacao_membro_de_outro_clube;
-- REQ-069: the board of Club A cannot mark a member of Club B on its activity
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_p'))::text, true);
  set local role authenticated;
  begin
    perform mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_rui')::uuid,
                               jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
    raise exception 'FALHOU: the board of Club A marked a member of Club B';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_membro_de_outro_clube;

savepoint caso_marcacao_associado;
-- REQ-069: a member (João) cannot mark the answer of another member
do $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.dm_user_j'))::text, true);
  set local role authenticated;
  begin
    perform mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_carlos')::uuid,
                               jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
    raise exception 'FALHOU: a member marked the answer of another member';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_associado;

savepoint caso_marcacao_anonimo;
-- REQ-069: without sign in nobody marks an answer
do $$
begin
  set local role anon;
  begin
    perform mark_poll_response(current_setting('test.dm_dinner')::uuid, current_setting('test.dm_carlos')::uuid,
                               jsonb_build_object(current_setting('test.dm_day'), 'going'), 0);
    raise exception 'FALHOU: anon marked an answer';
  exception
    when insufficient_privilege then null;
  end;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_marcacao_anonimo;

rollback to savepoint antes_da_marcacao_da_diretoria;

savepoint antes_da_marca_de_sequencia;

-- ═════ the activity type that counts in the meeting streak (REQ-082) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A (new): João (member access) and Pedro (president); Club B (new) with Paulo (president).
-- Club Antigo and Club Renomeado stand for clubs that existed before the flag: every type unmarked, as they were
-- before migration 0067. Club Renomeado renamed 'Reunião ordinária' to 'Reunião semanal'. Club Cheio archived
-- 'Reunião ordinária' and offers 20 other types, the ceiling: marking the archived type must not trip it.
do $$
declare
  v_club_a  uuid;
  v_club_b  uuid;
  v_club_o  uuid;
  v_club_r  uuid;
  v_club_f  uuid;
  v_joao    uuid;
  v_pedro   uuid;
  v_paulo   uuid;
  v_user_j  uuid := gen_random_uuid();
  v_user_p  uuid := gen_random_uuid();
  v_user_b  uuid := gen_random_uuid();
  v_offered int;
begin
  insert into auth.users (id, email) values
    (v_user_j, 'st-joao@example.test'),
    (v_user_p, 'st-board@example.test'),
    (v_user_b, 'st-board-b@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sequência A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000101', 'Rua Um, 1',
          'Pedro Lima', '69955592001', 'Marta Costa', '69955592002', 'test-streak-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sequência B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955592003', 'Rita Alves', '69955592004', 'test-streak-b')
  returning id into v_club_b;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sequência Antigo', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000103', 'Rua Três, 3',
          'Ana Souza', '69955592005', 'Bia Lopes', '69955592006', 'test-streak-old')
  returning id into v_club_o;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sequência Renomeado', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000104', 'Rua Quatro, 4',
          'Caio Dias', '69955592007', 'Duda Melo', '69955592008', 'test-streak-renamed')
  returning id into v_club_r;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Sequência Cheio', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000105', 'Rua Cinco, 5',
          'Edu Pires', '69955592009', 'Fabi Nunes', '69955592010', 'test-streak-full')
  returning id into v_club_f;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_pedro;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_paulo;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955592011');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_pedro, v_user_p),
    (v_club_b, 'president', v_paulo, v_user_b);

  -- The state before the flag existed: nobody marked.
  update activity_type set name = 'Reunião semanal' where club_id = v_club_r and name = 'Reunião ordinária';
  update activity_type set archived_at = now() where club_id = v_club_f and name = 'Reunião ordinária';
  select count(*) into v_offered from activity_type where club_id = v_club_f and archived_at is null;
  insert into activity_type (club_id, name, default_points)
  select v_club_f, 'Tipo extra ' || g, 5 from generate_series(1, 20 - v_offered) g;
  update activity_type set counts_for_streak = false where club_id in (v_club_o, v_club_r, v_club_f);

  perform set_config('test.st_club_a', v_club_a::text, true);
  perform set_config('test.st_club_b', v_club_b::text, true);
  perform set_config('test.st_club_o', v_club_o::text, true);
  perform set_config('test.st_club_r', v_club_r::text, true);
  perform set_config('test.st_club_f', v_club_f::text, true);
  perform set_config('test.st_user_j', v_user_j::text, true);
  perform set_config('test.st_user_p', v_user_p::text, true);
  perform set_config('test.st_user_b', v_user_b::text, true);
end
$$;

-- Runs migration 0067 again over the clubs above, as it ran over the clubs that already existed. It has to be
-- re-runnable inside this transaction: `add column if not exists`, `create or replace`, and no `begin`/`commit`.
\ir ../migrations/0067_activity_type_counts_for_streak.sql

-- REQ-082: new club with the default types: 1 type with the flag ('Reunião ordinária')
do $$
declare
  v_names text[];
begin
  select array_agg(name order by name) into v_names from activity_type
   where club_id = current_setting('test.st_club_a')::uuid and counts_for_streak;
  if v_names is distinct from array['Reunião ordinária'] then
    raise exception 'FALHOU: a new club has % marked instead of only Reunião ordinária', v_names;
  end if;
  if (select count(*) from activity_type
       where club_id = current_setting('test.st_club_a')::uuid and not counts_for_streak) < 2 then
    raise exception 'FALHOU: a new club should keep its other default types unmarked';
  end if;
end
$$;

-- REQ-082: a club that already existed with 'Reunião ordinária': 1 type with the flag
do $$
declare
  v_names text[];
begin
  select array_agg(name order by name) into v_names from activity_type
   where club_id = current_setting('test.st_club_o')::uuid and counts_for_streak;
  if v_names is distinct from array['Reunião ordinária'] then
    raise exception 'FALHOU: an existing club has % marked instead of only Reunião ordinária', v_names;
  end if;
end
$$;

-- REQ-082: a club that renamed the type to 'Reunião semanal': 0 types with the flag
do $$
declare
  v_count int;
begin
  select count(*) into v_count from activity_type
   where club_id = current_setting('test.st_club_r')::uuid and counts_for_streak;
  if v_count <> 0 then
    raise exception 'FALHOU: a club that renamed the meeting type has % types marked instead of 0', v_count;
  end if;
end
$$;

-- REQ-082: a club at the ceiling with 'Reunião ordinária' archived: the migration marks it, the ceiling stays quiet
do $$
declare
  v_names text[];
begin
  select array_agg(name order by name) into v_names from activity_type
   where club_id = current_setting('test.st_club_f')::uuid and counts_for_streak;
  if v_names is distinct from array['Reunião ordinária'] then
    raise exception 'FALHOU: a full club has % marked instead of the archived Reunião ordinária', v_names;
  end if;
end
$$;

savepoint caso_diretoria_marca_campanha;
-- REQ-082: the board marks 'Campanha comunitária': 1 more type with the flag
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.st_user_p'))::text, true);
  set local role authenticated;
  update activity_type set counts_for_streak = true
   where club_id = current_setting('test.st_club_a')::uuid and name = 'Campanha comunitária';
  reset role;

  select count(*) into v_count from activity_type
   where club_id = current_setting('test.st_club_a')::uuid and counts_for_streak;
  if v_count <> 2 then
    raise exception 'FALHOU: after the board marked Campanha comunitária, % types are marked instead of 2', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_marca_campanha;

savepoint caso_diretoria_desmarca_reuniao;
-- REQ-082: the board unmarks 'Reunião ordinária': 0 types with the flag
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.st_user_p'))::text, true);
  set local role authenticated;
  update activity_type set counts_for_streak = false
   where club_id = current_setting('test.st_club_a')::uuid and name = 'Reunião ordinária';
  reset role;

  select count(*) into v_count from activity_type
   where club_id = current_setting('test.st_club_a')::uuid and counts_for_streak;
  if v_count <> 0 then
    raise exception 'FALHOU: after the board unmarked Reunião ordinária, % types are marked instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_diretoria_desmarca_reuniao;

savepoint caso_outra_diretoria;
-- REQ-082: the board of Club B does not change the flag of a type of Club A
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.st_user_b'))::text, true);
  set local role authenticated;
  update activity_type set counts_for_streak = true
   where club_id = current_setting('test.st_club_a')::uuid and name = 'Campanha comunitária';
  reset role;

  select count(*) into v_count from activity_type
   where club_id = current_setting('test.st_club_a')::uuid and counts_for_streak;
  if v_count <> 1 then
    raise exception 'FALHOU: the board of Club B changed the flag of Club A (% marked instead of 1)', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_outra_diretoria;

savepoint caso_associado_nao_marca;
-- REQ-082: a member (member access, not board) does not change the flag
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.st_user_j'))::text, true);
  set local role authenticated;
  begin
    update activity_type set counts_for_streak = true
     where club_id = current_setting('test.st_club_a')::uuid and name = 'Campanha comunitária';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  select count(*) into v_count from activity_type
   where club_id = current_setting('test.st_club_a')::uuid and counts_for_streak;
  if v_count <> 1 then
    raise exception 'FALHOU: a member changed the flag (% marked instead of 1)', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_associado_nao_marca;

savepoint caso_anonimo_nao_marca;
-- REQ-082: without sign in nobody changes the flag
do $$
declare
  v_count int;
begin
  set local role anon;
  begin
    update activity_type set counts_for_streak = true
     where club_id = current_setting('test.st_club_a')::uuid and name = 'Campanha comunitária';
  exception
    when insufficient_privilege then null;
  end;
  reset role;

  select count(*) into v_count from activity_type
   where club_id = current_setting('test.st_club_a')::uuid and counts_for_streak;
  if v_count <> 1 then
    raise exception 'FALHOU: anon changed the flag (% marked instead of 1)', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_anonimo_nao_marca;

rollback to savepoint antes_da_marca_de_sequencia;

savepoint antes_da_sequencia_de_reunioes;

-- ═════ the meetings of the streak: my_streak_activities() (REQ-081, REQ-082) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A: João and Ana (member access), Pedro (president, no member access). Club B: Paulo (member access).
-- Types of Club A: 'Reunião ordinária' (marked by the seed), 'Campanha comunitária' (unmarked by the seed) and
-- 'Reunião festiva', marked and archived after its meeting of 08/19.
-- Meetings of Club A: 06/24 and 07/01 (turn of the Lions year), 08/05 (canceled), 08/12 to 08/13 (2 days),
-- Campaign of 08/15 and the festive meeting of 08/19. Club B: meeting of 08/05.
do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_ana      uuid;
  v_pedro    uuid;
  v_paulo    uuid;
  v_regular  uuid;
  v_campaign uuid;
  v_festive  uuid;
  v_type_b   uuid;
  v_act_0624 uuid;
  v_act_0701 uuid;
  v_act_0805 uuid;
  v_act_0812 uuid;
  v_act_0815 uuid;
  v_act_0819 uuid;
  v_act_b    uuid;
  v_user_j   uuid := gen_random_uuid();
  v_user_a   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
  v_user_b   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, 'sr-joao@example.test'),
    (v_user_a, 'sr-ana@example.test'),
    (v_user_p, 'sr-board@example.test'),
    (v_user_b, 'sr-paulo@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Seguidas A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000201', 'Rua Um, 1',
          'Pedro Lima', '69955593001', 'Marta Costa', '69955593002', 'test-meeting-streak-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Seguidas B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000202', 'Rua Dois, 2',
          'Paulo Reis', '69955593003', 'Rita Alves', '69955593004', 'test-meeting-streak-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Ana', 'Souza') returning id into v_ana;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_pedro;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_paulo;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955593011'),
    (v_club_a, v_ana, v_user_a, '69955593012'),
    (v_club_b, v_paulo, v_user_b, '69955593013');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_pedro, v_user_p);

  select id into strict v_regular from activity_type where club_id = v_club_a and name = 'Reunião ordinária';
  select id into strict v_campaign from activity_type where club_id = v_club_a and name = 'Campanha comunitária';
  select id into strict v_type_b from activity_type where club_id = v_club_b and name = 'Reunião ordinária';
  insert into activity_type (club_id, name, default_points, counts_for_streak)
  values (v_club_a, 'Reunião festiva', 5, true)
  returning id into v_festive;

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_regular, 'Reunião de 24 de junho', '2026-06-24', '2026-06-24', 5) returning id into v_act_0624;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_regular, 'Reunião de 1º de julho', '2026-07-01', '2026-07-01', 5) returning id into v_act_0701;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_regular, 'Reunião de 5 de agosto', '2026-08-05', '2026-08-05', 5) returning id into v_act_0805;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_regular, 'Reunião de 12 de agosto', '2026-08-12', '2026-08-13', 5) returning id into v_act_0812;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_campaign, 'Campanha de 15 de agosto', '2026-08-15', '2026-08-15', 5)
  returning id into v_act_0815;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_festive, 'Reunião festiva de 19 de agosto', '2026-08-19', '2026-08-19', 5)
  returning id into v_act_0819;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_b, v_type_b, 'Reunião de 5 de agosto do Clube B', '2026-08-05', '2026-08-05', 5)
  returning id into v_act_b;

  update activity set canceled_at = now() where id = v_act_0805;
  update activity_type set archived_at = now() where id = v_festive;

  insert into attendance (club_id, activity_id, member_id, day, status) values
    (v_club_a, v_act_0624, v_joao, '2026-06-24', 'approved'),
    (v_club_a, v_act_0701, v_joao, '2026-07-01', 'approved'),
    (v_club_a, v_act_0812, v_joao, '2026-08-12', 'approved'),
    (v_club_a, v_act_0812, v_joao, '2026-08-13', 'rejected'),
    (v_club_a, v_act_0812, v_ana, '2026-08-12', 'approved'),
    (v_club_a, v_act_0815, v_joao, '2026-08-15', 'approved'),
    (v_club_b, v_act_b, v_paulo, '2026-08-05', 'approved');

  perform set_config('test.sr_club_a', v_club_a::text, true);
  perform set_config('test.sr_joao', v_joao::text, true);
  perform set_config('test.sr_ana', v_ana::text, true);
  perform set_config('test.sr_act_0624', v_act_0624::text, true);
  perform set_config('test.sr_act_0701', v_act_0701::text, true);
  perform set_config('test.sr_act_0805', v_act_0805::text, true);
  perform set_config('test.sr_act_0812', v_act_0812::text, true);
  perform set_config('test.sr_act_0819', v_act_0819::text, true);
  perform set_config('test.sr_act_b', v_act_b::text, true);
  perform set_config('test.sr_user_j', v_user_j::text, true);
  perform set_config('test.sr_user_a', v_user_a::text, true);
  perform set_config('test.sr_user_p', v_user_p::text, true);
  perform set_config('test.sr_user_b', v_user_b::text, true);
end
$$;

savepoint caso_sequencia_lista_do_joao;
-- REQ-081: João's club, newest first, of every year: 08/19, 08/12, 08/05 (canceled), 07/01 and 06/24
do $$
declare
  v_ids uuid[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select array_agg(id) into v_ids from my_streak_activities();
  reset role;

  if v_ids is distinct from array[
    current_setting('test.sr_act_0819')::uuid,
    current_setting('test.sr_act_0812')::uuid,
    current_setting('test.sr_act_0805')::uuid,
    current_setting('test.sr_act_0701')::uuid,
    current_setting('test.sr_act_0624')::uuid
  ] then
    raise exception 'FALHOU: my_streak_activities() gave % instead of the 5 meetings of João, newest first', v_ids;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_lista_do_joao;

savepoint caso_sequencia_campanha_fora;
-- REQ-081: Campaign of 08/15, type without the flag: out of the list, even with João's attendance
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_streak_activities() where date = '2026-08-15';
  reset role;

  if v_count <> 0 then
    raise exception 'FALHOU: the campaign of a type without the flag came in the streak (% rows)', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_campanha_fora;

savepoint caso_sequencia_cancelada_e_dois_dias;
-- REQ-081: the canceled meeting comes canceled; the 2-day meeting comes with both days of João
do $$
declare
  v_canceled timestamptz;
  v_end_date date;
  v_days     text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select canceled_at into v_canceled from my_streak_activities() where id = current_setting('test.sr_act_0805')::uuid;
  select end_date, (select array_agg(e->>'day' || ':' || (e->>'status') order by e->>'day')
                      from jsonb_array_elements(attendances) e)
    into v_end_date, v_days
    from my_streak_activities() where id = current_setting('test.sr_act_0812')::uuid;
  reset role;

  if v_canceled is null then
    raise exception 'FALHOU: the canceled meeting of 08/05 came without canceled_at';
  end if;
  if v_end_date is distinct from '2026-08-13'::date then
    raise exception 'FALHOU: the meeting of 08/12 came with end_date % instead of 08/13', v_end_date;
  end if;
  if v_days is distinct from array['2026-08-12:approved', '2026-08-13:rejected'] then
    raise exception 'FALHOU: the meeting of 08/12 came with % instead of 08/12 approved and 08/13 rejected', v_days;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_cancelada_e_dois_dias;

savepoint caso_sequencia_so_presencas_proprias;
-- REQ-081: Ana's attendance on 08/12 does not come in João's list, and João's do not come in Ana's
do $$
declare
  v_others_joao int;
  v_others_ana  int;
  v_ana_count   int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select count(*) into v_others_joao
    from my_streak_activities() s, jsonb_array_elements(s.attendances) e
   where (e->>'member_id')::uuid <> current_setting('test.sr_joao')::uuid;
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_a'))::text, true);
  set local role authenticated;
  select count(*) filter (where (e->>'member_id')::uuid <> current_setting('test.sr_ana')::uuid),
         count(*)
    into v_others_ana, v_ana_count
    from my_streak_activities() s, jsonb_array_elements(s.attendances) e;
  reset role;

  if v_others_joao <> 0 then
    raise exception 'FALHOU: João received % attendances of other members', v_others_joao;
  end if;
  if v_others_ana <> 0 or v_ana_count <> 1 then
    raise exception 'FALHOU: Ana received % attendances of others and % of her own instead of 0 and 1',
      v_others_ana, v_ana_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_so_presencas_proprias;

savepoint caso_sequencia_tipo_arquivado;
-- REQ-082: 'Reunião festiva' archived and still marked: its meeting of 08/19 keeps counting
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_streak_activities() where id = current_setting('test.sr_act_0819')::uuid;
  reset role;

  if v_count <> 1 then
    raise exception 'FALHOU: the meeting of an archived type still marked came % times instead of 1', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_tipo_arquivado;

savepoint caso_sequencia_tipo_desmarcado;
-- REQ-082: the board unmarks 'Reunião ordinária': its past meetings leave the list, only 08/19 stays
do $$
declare
  v_ids uuid[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_p'))::text, true);
  set local role authenticated;
  update activity_type set counts_for_streak = false
   where club_id = current_setting('test.sr_club_a')::uuid and name = 'Reunião ordinária';
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select array_agg(id) into v_ids from my_streak_activities();
  reset role;

  if v_ids is distinct from array[current_setting('test.sr_act_0819')::uuid] then
    raise exception 'FALHOU: after unmarking Reunião ordinária João received % instead of only 08/19', v_ids;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_tipo_desmarcado;

savepoint caso_sequencia_outro_clube;
-- REQ-081: Paulo of Club B receives only the meeting of Club B, and João none of Club B
do $$
declare
  v_paulo_ids uuid[];
  v_joao_b    int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_b'))::text, true);
  set local role authenticated;
  select array_agg(id) into v_paulo_ids from my_streak_activities();
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_j'))::text, true);
  set local role authenticated;
  select count(*) into v_joao_b from my_streak_activities() where id = current_setting('test.sr_act_b')::uuid;
  reset role;

  if v_paulo_ids is distinct from array[current_setting('test.sr_act_b')::uuid] then
    raise exception 'FALHOU: Paulo of Club B received % instead of only the meeting of Club B', v_paulo_ids;
  end if;
  if v_joao_b <> 0 then
    raise exception 'FALHOU: João received the meeting of Club B';
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_outro_clube;

savepoint caso_sequencia_diretoria_sem_acesso;
-- REQ-081: Pedro, board without member access: 0 rows
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.sr_user_p'))::text, true);
  set local role authenticated;
  select count(*) into v_count from my_streak_activities();
  reset role;

  if v_count <> 0 then
    raise exception 'FALHOU: the board without member access received % rows instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_diretoria_sem_acesso;

savepoint caso_sequencia_anonimo;
-- REQ-081: without sign in nobody reads the streak
do $$
begin
  if has_function_privilege('anon', 'my_streak_activities()', 'execute') then
    raise exception 'FALHOU: anon may execute my_streak_activities()';
  end if;

  set local role anon;
  begin
    perform my_streak_activities();
    raise exception 'FALHOU: anon read my_streak_activities()';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_sequencia_anonimo;

rollback to savepoint antes_da_sequencia_de_reunioes;

savepoint antes_dos_contatos_da_diretoria;

-- ═════ the WhatsApp of the board for the members: club_board_contacts() (REQ-087) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A: João (member access), Pedro (president, login by WhatsApp 69955594001) and Marta (secretary, login by
-- username, WhatsApp only in her member access, 69955594002). Club B: Paulo (member access), Rui (president, login
-- by WhatsApp 69955594003) and Rita (secretary, login by username, no member access).
do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_pedro    uuid;
  v_marta    uuid;
  v_paulo    uuid;
  v_rui      uuid;
  v_rita     uuid;
  v_user_j   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
  v_user_m   uuid := gen_random_uuid();
  v_user_mm  uuid := gen_random_uuid();
  v_user_pl  uuid := gen_random_uuid();
  v_user_r   uuid := gen_random_uuid();
  v_user_ri  uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, '69955594011@clube.invalid'),
    (v_user_p, '69955594001@clube.invalid'),
    (v_user_m, 'marta.costa@clube.invalid'),
    (v_user_mm, '69955594002@clube.invalid'),
    (v_user_pl, '69955594013@clube.invalid'),
    (v_user_r, '69955594003@clube.invalid'),
    (v_user_ri, 'rita.alves@clube.invalid');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Diretoria A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000301', 'Rua Um, 1',
          'Pedro Lima', '69955594001', 'Marta Costa', '69955594002', 'test-board-contacts-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Diretoria B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80682000000302', 'Rua Dois, 2',
          'Rui Prado', '69955594003', 'Rita Alves', '69955594004', 'test-board-contacts-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_pedro;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Marta', 'Costa') returning id into v_marta;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Paulo', 'Reis') returning id into v_paulo;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Rui', 'Prado') returning id into v_rui;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Rita', 'Alves') returning id into v_rita;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955594011'),
    (v_club_a, v_marta, v_user_mm, '69955594002'),
    (v_club_b, v_paulo, v_user_pl, '69955594013');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_pedro, v_user_p),
    (v_club_a, 'secretary', v_marta, v_user_m),
    (v_club_b, 'president', v_rui, v_user_r),
    (v_club_b, 'secretary', v_rita, v_user_ri);

  perform set_config('test.bc_club_a', v_club_a::text, true);
  perform set_config('test.bc_pedro', v_pedro::text, true);
  perform set_config('test.bc_marta', v_marta::text, true);
  perform set_config('test.bc_rui', v_rui::text, true);
  perform set_config('test.bc_user_j', v_user_j::text, true);
  perform set_config('test.bc_user_p', v_user_p::text, true);
  perform set_config('test.bc_user_pl', v_user_pl::text, true);
end
$$;

savepoint caso_contatos_do_joao;
-- REQ-087: João, of the same club, taps "Falar com a Diretoria": 2 WhatsApp, of the president and of the secretary
do $$
declare
  v_rows text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bc_user_j'))::text, true);
  set local role authenticated;
  select array_agg(member_id::text || '|' || full_name || '|' || role || '|' || whatsapp order by role)
    into v_rows
    from club_board_contacts();
  reset role;

  if v_rows is distinct from array[
    current_setting('test.bc_pedro') || '|Pedro Lima|president|69955594001',
    current_setting('test.bc_marta') || '|Marta Costa|secretary|69955594002'
  ] then
    raise exception 'FALHOU: club_board_contacts() gave % instead of the president and the secretary of João', v_rows;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_contatos_do_joao;

savepoint caso_contatos_outro_clube;
-- REQ-087: a member of another club: 0 WhatsApp of the board of João's club
do $$
declare
  v_club_a_count int;
  v_rows         text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bc_user_pl'))::text, true);
  set local role authenticated;
  select count(*) into v_club_a_count
    from club_board_contacts()
   where member_id in (current_setting('test.bc_pedro')::uuid, current_setting('test.bc_marta')::uuid)
      or whatsapp in ('69955594001', '69955594002');
  -- Rita, secretary of Club B with a username login and no member access, has no WhatsApp: out of the list.
  select array_agg(member_id::text || '|' || whatsapp order by role) into v_rows from club_board_contacts();
  reset role;

  if v_club_a_count <> 0 then
    raise exception 'FALHOU: Paulo of Club B received % WhatsApp of the board of Club A', v_club_a_count;
  end if;
  if v_rows is distinct from array[current_setting('test.bc_rui') || '|69955594003'] then
    raise exception 'FALHOU: Paulo of Club B received % instead of only the president of Club B', v_rows;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_contatos_outro_clube;

savepoint caso_contatos_anonimo;
-- REQ-087: a person without sign in on the ranking by the club link: 0 WhatsApp
do $$
begin
  if has_function_privilege('anon', 'club_board_contacts()', 'execute') then
    raise exception 'FALHOU: anon may execute club_board_contacts()';
  end if;

  set local role anon;
  begin
    perform club_board_contacts();
    raise exception 'FALHOU: anon read club_board_contacts()';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_contatos_anonimo;

savepoint caso_contatos_ex_presidente;
-- REQ-087: the former president of last year: 0 WhatsApp of his for the members
do $$
declare
  v_count int;
begin
  delete from club_access where member_id = current_setting('test.bc_pedro')::uuid;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bc_user_j'))::text, true);
  set local role authenticated;
  select count(*) into v_count
    from club_board_contacts()
   where member_id = current_setting('test.bc_pedro')::uuid
      or whatsapp = '69955594001';
  reset role;

  if v_count <> 0 then
    raise exception 'FALHOU: João still received % WhatsApp of the former president', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_contatos_ex_presidente;

savepoint caso_contatos_diretoria_sem_acesso;
-- REQ-087: the list is for the members: Pedro, board without a member access, receives 0 rows
do $$
declare
  v_count int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.bc_user_p'))::text, true);
  set local role authenticated;
  select count(*) into v_count from club_board_contacts();
  reset role;

  if v_count <> 0 then
    raise exception 'FALHOU: the board without member access received % rows instead of 0', v_count;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_contatos_diretoria_sem_acesso;

rollback to savepoint antes_dos_contatos_da_diretoria;

savepoint antes_da_espera_da_presenca;

-- ═════ the instant the attendance was marked: member_activities() and my_attendances() (REQ-086) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A: João (member access) with a pending attendance in the "Reunião ordinária" marked at 15h UTC of 08/05.
-- Club B: Ana (member access) with her own pending attendance marked at 18h UTC of 08/06.
do $$
declare
  v_club_a     uuid;
  v_club_b     uuid;
  v_joao       uuid;
  v_ana        uuid;
  v_type_a     uuid;
  v_type_b     uuid;
  v_activity_a uuid;
  v_activity_b uuid;
  v_att_joao   uuid;
  v_att_ana    uuid;
  v_today_a    date;
  v_today_b    date;
  v_user_j     uuid := gen_random_uuid();
  v_user_a     uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, '69955595011@clube.invalid'),
    (v_user_a, '92955595012@clube.invalid');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Espera A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80686000000401', 'Rua Um, 1',
          'Carlos Lima', '69955595001', 'Marta Costa', '69955595002', 'test-pending-wait-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Espera B', 'Cidade Exemplo', 'AM', 'A', 'LD-4', '80686000000402', 'Rua Dois, 2',
          'Rui Prado', '92955595003', 'Rita Alves', '92955595004', 'test-pending-wait-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955595011'),
    (v_club_b, v_ana, v_user_a, '92955595012');

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;
  select id into strict v_type_b from activity_type where club_id = v_club_b and archived_at is null
   order by name limit 1;

  v_today_a := club_today(v_club_a);
  v_today_b := club_today(v_club_b);

  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_a, v_type_a, 'Reunião ordinária', v_today_a - 1, v_today_a - 1, 10)
  returning id into v_activity_a;
  insert into activity (club_id, activity_type_id, name, date, end_date, points)
  values (v_club_b, v_type_b, 'Reunião do clube B', v_today_b - 1, v_today_b - 1, 10)
  returning id into v_activity_b;

  insert into attendance (club_id, activity_id, member_id, day, status, created_at)
  values (v_club_a, v_activity_a, v_joao, v_today_a - 1, 'pending', timestamptz '2026-08-05 15:00:00+00')
  returning id into v_att_joao;
  insert into attendance (club_id, activity_id, member_id, day, status, created_at)
  values (v_club_b, v_activity_b, v_ana, v_today_b - 1, 'pending', timestamptz '2026-08-06 18:00:00+00')
  returning id into v_att_ana;

  perform set_config('test.pw_activity_a', v_activity_a::text, true);
  perform set_config('test.pw_att_joao', v_att_joao::text, true);
  perform set_config('test.pw_att_ana', v_att_ana::text, true);
  perform set_config('test.pw_user_j', v_user_j::text, true);
  perform set_config('test.pw_user_a', v_user_a::text, true);
end
$$;

savepoint caso_espera_instante_vem;
-- REQ-086: João's pending attendance marked on 08/05 brings the instant it was marked in both lists
do $$
declare
  v_activities_created timestamptz;
  v_mine_created       timestamptz;
  v_mine_count         int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pw_user_j'))::text, true);
  set local role authenticated;
  select (item ->> 'created_at')::timestamptz into v_activities_created
    from member_activities() a, jsonb_array_elements(a.attendances) item
   where a.id = current_setting('test.pw_activity_a')::uuid
     and (item ->> 'id')::uuid = current_setting('test.pw_att_joao')::uuid;
  select count(*), max(m.created_at) into v_mine_count, v_mine_created
    from my_attendances(21, 0) m
   where m.id = current_setting('test.pw_att_joao')::uuid;
  reset role;

  if v_activities_created is distinct from timestamptz '2026-08-05 15:00:00+00' then
    raise exception 'FALHOU: member_activities() gave created_at % instead of 2026-08-05 15:00 UTC',
      v_activities_created;
  end if;
  if v_mine_count <> 1 or v_mine_created is distinct from timestamptz '2026-08-05 15:00:00+00' then
    raise exception 'FALHOU: my_attendances() gave % rows with created_at % instead of 1 with 2026-08-05 15:00 UTC',
      v_mine_count, v_mine_created;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_espera_instante_vem;

savepoint caso_espera_outro_clube;
-- REQ-086: Ana, of another club, reads only the instant of her own attendance, never João's
do $$
declare
  v_joao_count int;
  v_ana_items  text[];
  v_ana_mine   text[];
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pw_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_joao_count
    from member_activities() a, jsonb_array_elements(a.attendances) item
   where (item ->> 'id')::uuid = current_setting('test.pw_att_joao')::uuid
      or (item ->> 'created_at')::timestamptz = timestamptz '2026-08-05 15:00:00+00';
  select v_joao_count + count(*) into v_joao_count
    from my_attendances(21, 0) m
   where m.id = current_setting('test.pw_att_joao')::uuid
      or m.created_at = timestamptz '2026-08-05 15:00:00+00';
  select array_agg((item ->> 'id') || '|' || ((item ->> 'created_at')::timestamptz at time zone 'UTC')::text)
    into v_ana_items
    from member_activities() a, jsonb_array_elements(a.attendances) item;
  select array_agg(m.id::text || '|' || (m.created_at at time zone 'UTC')::text)
    into v_ana_mine
    from my_attendances(21, 0) m;
  reset role;

  if v_joao_count <> 0 then
    raise exception 'FALHOU: Ana of Club B read % instants of the attendances of João', v_joao_count;
  end if;
  if v_ana_items is distinct from array[current_setting('test.pw_att_ana') || '|2026-08-06 18:00:00'] then
    raise exception 'FALHOU: member_activities() gave Ana % instead of her own attendance', v_ana_items;
  end if;
  if v_ana_mine is distinct from array[current_setting('test.pw_att_ana') || '|2026-08-06 18:00:00'] then
    raise exception 'FALHOU: my_attendances() gave Ana % instead of her own attendance', v_ana_mine;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_espera_outro_clube;

savepoint caso_espera_anonimo;
-- REQ-086: without sign in nobody reads when an attendance was marked
do $$
begin
  if has_function_privilege('anon', 'member_activities()', 'execute') then
    raise exception 'FALHOU: anon may execute member_activities()';
  end if;
  if has_function_privilege('anon', 'my_attendances(int, int, text)', 'execute') then
    raise exception 'FALHOU: anon may execute my_attendances(int, int, text)';
  end if;
  if not has_function_privilege('authenticated', 'my_attendances(int, int, text)', 'execute') then
    raise exception 'FALHOU: authenticated lost execute on my_attendances(int, int, text)';
  end if;

  set local role anon;
  begin
    perform my_attendances(21, 0);
    raise exception 'FALHOU: anon read my_attendances()';
  exception
    when insufficient_privilege then null;
  end;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon read member_activities()';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_espera_anonimo;

rollback to savepoint antes_da_espera_da_presenca;

-- ============================================================================
-- Approved member marks attendance (REQ-013)
--
-- Club A plays the role of "Lions Clube de Ji-Paraná".
-- ============================================================================

savepoint antes_do_associado_aprovado_marca_presenca;

reset role;
select set_config('request.jwt.claims', null, true);

-- Only the request below exists inside this group.
delete from membership_request;

-- REQ-013 C2: the board approves João's request: 1 new member in the club, João signs in and marks attendance
-- (before the approval there is no account, so nobody marks attendance)
do $$
declare
  v_club     uuid := current_setting('test.club_a')::uuid;
  v_outcome  text;
  v_request  uuid;
  v_type     uuid;
  v_activity uuid;
  v_day      date;
  v_stranger uuid := gen_random_uuid();
  n          int;
begin
  set local role anon;
  v_outcome := submit_membership_request(v_club, 'João Silva', '(69) 99999-0001', 'abcdefgh');
  reset role;

  if v_outcome is distinct from 'submitted' then
    raise exception 'FALHOU: o envio do pedido devolveu %.', v_outcome;
  end if;
  select id into strict v_request from membership_request where club_id = v_club and status = 'pending';

  v_day := club_today(v_club);
  select id into strict v_type from activity_type where club_id = v_club and archived_at is null
   order by name limit 1;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club, v_type, 'Reunião de hoje', v_day, 10)
  returning id into v_activity;

  if exists (select 1 from auth.users where email = '69999990001@clube.invalid') then
    raise exception 'FALHOU: o pedido aguardando já criou uma conta de entrada.';
  end if;
  if exists (select 1 from member_access where whatsapp = '69999990001') then
    raise exception 'FALHOU: o pedido aguardando já criou um acesso.';
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', v_stranger)::text, true);
  set local role authenticated;
  v_outcome := mark_my_attendance(v_activity, v_day);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if v_outcome is distinct from 'activity_not_found' then
    raise exception 'FALHOU: a conta sem acesso recebeu % ao marcar presença.', v_outcome;
  end if;
  select count(*) into n from attendance where activity_id = v_activity;
  if n <> 0 then
    raise exception 'FALHOU: antes da aprovação há % presenças, e não 0.', n;
  end if;

  perform set_config('test.am_request', v_request::text, true);
  perform set_config('test.am_activity', v_activity::text, true);
  perform set_config('test.am_day', v_day::text, true);
end;
$$;

-- REQ-013 C2: the board approves João's request: 1 new member in the club, João signs in and marks attendance
-- (approval: 1 new member with his access)
do $$
declare
  v_club    uuid := current_setting('test.club_a')::uuid;
  v_members int;
  v_outcome text;
  v_member  uuid;
  v_user    uuid;
  n         int;
begin
  select count(*) into v_members from member;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.user_a'))::text, true);
  set local role authenticated;
  v_outcome := approve_membership_request(current_setting('test.am_request')::uuid);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if v_outcome is distinct from 'decided' then
    raise exception 'FALHOU: a aprovação do pedido devolveu %.', v_outcome;
  end if;
  select count(*) into n from member;
  if n <> v_members + 1 then
    raise exception 'FALHOU: a aprovação criou % associados, e não 1.', n - v_members;
  end if;
  select id into v_member from member
   where club_id = v_club and first_name = 'João' and last_name = 'Silva' and active;
  if v_member is null then
    raise exception 'FALHOU: o associado João Silva não nasceu ativo no clube.';
  end if;
  select auth_user_id into v_user from member_access where member_id = v_member and club_id = v_club;
  if v_user is null then
    raise exception 'FALHOU: o associado aprovado ficou sem acesso.';
  end if;
  if not exists (select 1 from auth.users where id = v_user and email = '69999990001@clube.invalid') then
    raise exception 'FALHOU: o acesso do João não aponta para a conta do WhatsApp dele.';
  end if;

  perform set_config('test.am_member', v_member::text, true);
  perform set_config('test.am_user', v_user::text, true);
end;
$$;

-- REQ-013 C2: the board approves João's request: 1 new member in the club, João signs in and marks attendance
-- (the approved account marks attendance: 1 pending attendance)
do $$
declare
  v_activity uuid := current_setting('test.am_activity')::uuid;
  v_outcome  text;
  n          int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.am_user'))::text, true);
  set local role authenticated;
  v_outcome := mark_my_attendance(v_activity, current_setting('test.am_day')::date);
  reset role;
  perform set_config('request.jwt.claims', null, true);

  if v_outcome is distinct from 'marked' then
    raise exception 'FALHOU: o associado aprovado recebeu % ao marcar presença.', v_outcome;
  end if;
  select count(*) into n from attendance
   where activity_id = v_activity
     and member_id = current_setting('test.am_member')::uuid
     and club_id = current_setting('test.club_a')::uuid
     and status = 'pending'
     and day = current_setting('test.am_day')::date
     and created_by = current_setting('test.am_user')::uuid;
  if n <> 1 then
    raise exception 'FALHOU: há % presenças pendentes do João com os valores certos, e não 1.', n;
  end if;
  select count(*) into n from attendance where activity_id = v_activity;
  if n <> 1 then
    raise exception 'FALHOU: o evento ficou com % presenças, e não 1.', n;
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint antes_do_associado_aprovado_marca_presenca;

savepoint antes_da_situacao_da_enquete;

-- ═════ member_activities() says whether the member already answered the poll (REQ-090) ═════

reset role;
select set_config('request.jwt.claims', null, true);

-- Club A with João and Carlos (member access) and Pedro (president); Club B with Ana (member access). In Club A, a
-- dinner in 4 days and a campaign in 6 days, both with a poll, and a meeting today without a poll. In Club B, a
-- dinner in 4 days with a poll.
do $$
declare
  v_club_a   uuid;
  v_club_b   uuid;
  v_joao     uuid;
  v_carlos   uuid;
  v_pedro    uuid;
  v_ana      uuid;
  v_type_a   uuid;
  v_type_b   uuid;
  v_dinner   uuid;
  v_campaign uuid;
  v_meeting  uuid;
  v_dinner_b uuid;
  v_user_j   uuid := gen_random_uuid();
  v_user_c   uuid := gen_random_uuid();
  v_user_p   uuid := gen_random_uuid();
  v_user_a   uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values
    (v_user_j, 'pbs-joao@example.test'),
    (v_user_c, 'pbs-carlos@example.test'),
    (v_user_p, 'pbs-board@example.test'),
    (v_user_a, 'pbs-ana@example.test');

  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Situação Enquete A', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80690000000101', 'Rua Um, 1',
          'Pedro Lima', '69955690001', 'Marta Costa', '69955690002', 'test-poll-status-a')
  returning id into v_club_a;
  insert into club (name, city, state, division, district, cnpj, address, president_name, president_whatsapp,
                    secretary_name, secretary_whatsapp, slug)
  values ('Clube Situação Enquete B', 'Cidade Exemplo', 'RO', 'A', 'LD-4', '80690000000102', 'Rua Dois, 2',
          'Paulo Reis', '69955690003', 'Rita Alves', '69955690004', 'test-poll-status-b')
  returning id into v_club_b;

  insert into member (club_id, first_name, last_name) values (v_club_a, 'João', 'Silva') returning id into v_joao;
  insert into member (club_id, first_name, last_name)
  values (v_club_a, 'Carlos', 'Menezes') returning id into v_carlos;
  insert into member (club_id, first_name, last_name) values (v_club_a, 'Pedro', 'Lima') returning id into v_pedro;
  insert into member (club_id, first_name, last_name) values (v_club_b, 'Ana', 'Souza') returning id into v_ana;

  insert into member_access (club_id, member_id, auth_user_id, whatsapp) values
    (v_club_a, v_joao, v_user_j, '69955690005'),
    (v_club_a, v_carlos, v_user_c, '69955690006'),
    (v_club_b, v_ana, v_user_a, '69955690007');
  insert into club_access (club_id, role, member_id, auth_user_id) values
    (v_club_a, 'president', v_pedro, v_user_p);

  select id into strict v_type_a from activity_type where club_id = v_club_a and archived_at is null
   order by name limit 1;
  select id into strict v_type_b from activity_type where club_id = v_club_b and archived_at is null
   order by name limit 1;

  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Jantar de confraternização', club_today(v_club_a) + 4, 10)
  returning id into v_dinner;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Campanha do agasalho', club_today(v_club_a) + 6, 10)
  returning id into v_campaign;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_a, v_type_a, 'Reunião sem enquete', club_today(v_club_a), 10)
  returning id into v_meeting;
  insert into activity (club_id, activity_type_id, name, date, points)
  values (v_club_b, v_type_b, 'Jantar do Clube B', club_today(v_club_b) + 4, 10)
  returning id into v_dinner_b;
  insert into activity_poll (club_id, activity_id, deadline) values
    (v_club_a, v_dinner, now() + interval '3 days'),
    (v_club_a, v_campaign, now() + interval '3 days'),
    (v_club_b, v_dinner_b, now() + interval '3 days');

  perform set_config('test.pbs_carlos', v_carlos::text, true);
  perform set_config('test.pbs_dinner', v_dinner::text, true);
  perform set_config('test.pbs_campaign', v_campaign::text, true);
  perform set_config('test.pbs_meeting', v_meeting::text, true);
  perform set_config('test.pbs_dinner_b', v_dinner_b::text, true);
  perform set_config('test.pbs_day', to_char(club_today(v_club_a) + 4, 'YYYY-MM-DD'), true);
  perform set_config('test.pbs_user_j', v_user_j::text, true);
  perform set_config('test.pbs_user_c', v_user_c::text, true);
  perform set_config('test.pbs_user_p', v_user_p::text, true);
  perform set_config('test.pbs_user_a', v_user_a::text, true);
end
$$;

savepoint caso_situacao_sem_resposta;
-- REQ-090: without an answer the dinner comes as not answered; so does a meeting without a poll (false, never null)
do $$
declare
  v_user     text;
  v_dinner   boolean;
  v_meeting  boolean;
begin
  foreach v_user in array array[current_setting('test.pbs_user_j'), current_setting('test.pbs_user_c')] loop
    perform set_config('request.jwt.claims', json_build_object('sub', v_user)::text, true);
    set local role authenticated;
    select a.poll_answered into v_dinner from member_activities() a
     where a.id = current_setting('test.pbs_dinner')::uuid;
    select a.poll_answered into v_meeting from member_activities() a
     where a.id = current_setting('test.pbs_meeting')::uuid;
    reset role;

    if v_dinner is distinct from false then
      raise exception 'FALHOU: a dinner without an answer came with poll_answered %', v_dinner;
    end if;
    if v_meeting is distinct from false then
      raise exception 'FALHOU: a meeting without a poll came with poll_answered %', v_meeting;
    end if;
  end loop;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_situacao_sem_resposta;

savepoint caso_situacao_respondida;
-- REQ-090: after João answers "Vou", only his dinner comes as answered, even after the deadline; his other poll and
-- Carlos's list stay not answered; Ana, of Club B, does not see the rows of Club A
do $$
declare
  v_result   text;
  v_dinner   boolean;
  v_campaign boolean;
  v_own      boolean;
  v_foreign  int;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pbs_user_j'))::text, true);
  set local role authenticated;
  v_result := answer_activity_poll(current_setting('test.pbs_dinner')::uuid,
                                   jsonb_build_object(current_setting('test.pbs_day'), 'going'), 0);
  if v_result is distinct from 'answered' then
    raise exception 'FALHOU: João answered % instead of answered', v_result;
  end if;
  select a.poll_answered into v_dinner from member_activities() a
   where a.id = current_setting('test.pbs_dinner')::uuid;
  select a.poll_answered into v_campaign from member_activities() a
   where a.id = current_setting('test.pbs_campaign')::uuid;
  reset role;
  if v_dinner is distinct from true or v_campaign is distinct from false then
    raise exception 'FALHOU: after answering the dinner João got dinner % and campaign %', v_dinner, v_campaign;
  end if;

  update activity_poll set deadline = now() - interval '1 hour'
   where activity_id = current_setting('test.pbs_dinner')::uuid;
  set local role authenticated;
  select a.poll_answered into v_dinner from member_activities() a
   where a.id = current_setting('test.pbs_dinner')::uuid;
  reset role;
  if v_dinner is distinct from true then
    raise exception 'FALHOU: after the deadline the answered dinner came with poll_answered %', v_dinner;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pbs_user_c'))::text, true);
  set local role authenticated;
  select a.poll_answered into v_dinner from member_activities() a
   where a.id = current_setting('test.pbs_dinner')::uuid;
  reset role;
  if v_dinner is distinct from false then
    raise exception 'FALHOU: Carlos got poll_answered % from the answer of João', v_dinner;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pbs_user_a'))::text, true);
  set local role authenticated;
  select count(*) into v_foreign from member_activities() a
   where a.id in (current_setting('test.pbs_dinner')::uuid, current_setting('test.pbs_campaign')::uuid,
                  current_setting('test.pbs_meeting')::uuid);
  select a.poll_answered into v_own from member_activities() a
   where a.id = current_setting('test.pbs_dinner_b')::uuid;
  reset role;
  if v_foreign <> 0 then
    raise exception 'FALHOU: Ana of Club B read % activities of Club A', v_foreign;
  end if;
  if v_own is distinct from false then
    raise exception 'FALHOU: the dinner of Club B came to Ana with poll_answered %', v_own;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_situacao_respondida;

savepoint caso_situacao_marcada_pela_diretoria;
-- REQ-090: the board marks "Não vou" for Carlos: his dinner comes as answered, João's does not
do $$
declare
  v_result text;
  v_carlos boolean;
  v_joao   boolean;
begin
  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pbs_user_p'))::text, true);
  set local role authenticated;
  v_result := mark_poll_response(current_setting('test.pbs_dinner')::uuid, current_setting('test.pbs_carlos')::uuid,
                                 jsonb_build_object(current_setting('test.pbs_day'), 'not_going'), 0);
  reset role;
  if v_result is distinct from 'marked' then
    raise exception 'FALHOU: the board marked Carlos with % instead of marked', v_result;
  end if;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pbs_user_c'))::text, true);
  set local role authenticated;
  select a.poll_answered into v_carlos from member_activities() a
   where a.id = current_setting('test.pbs_dinner')::uuid;
  reset role;

  perform set_config('request.jwt.claims', json_build_object('sub', current_setting('test.pbs_user_j'))::text, true);
  set local role authenticated;
  select a.poll_answered into v_joao from member_activities() a
   where a.id = current_setting('test.pbs_dinner')::uuid;
  reset role;

  if v_carlos is distinct from true or v_joao is distinct from false then
    raise exception 'FALHOU: after the board marked Carlos, Carlos got % and João got %', v_carlos, v_joao;
  end if;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_situacao_marcada_pela_diretoria;

savepoint caso_situacao_anonimo;
-- REQ-090: without sign in nobody reads who answered; signed-in users keep the execute grant after the recreation
do $$
begin
  if has_function_privilege('anon', 'member_activities()', 'execute') then
    raise exception 'FALHOU: anon may execute member_activities()';
  end if;
  if not has_function_privilege('authenticated', 'member_activities()', 'execute') then
    raise exception 'FALHOU: authenticated lost execute on member_activities()';
  end if;

  set local role anon;
  begin
    perform member_activities();
    raise exception 'FALHOU: anon read member_activities()';
  exception
    when insufficient_privilege then null;
  end;
  reset role;
end
$$;
reset role;
select set_config('request.jwt.claims', null, true);
rollback to savepoint caso_situacao_anonimo;

rollback to savepoint antes_da_situacao_da_enquete;

-- Nada é preservado: a massa do teste existe só dentro desta transação.
rollback;

\echo 'RLS: todos os casos passaram.'
