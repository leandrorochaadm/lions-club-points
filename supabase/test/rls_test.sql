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
  select id into v_club_a from club where slug = 'lions-clube-modelo-7k2m';
  select id into v_club_b from club where slug = 'lions-clube-vizinho-3p9x';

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
    'member', 'term', 'activity_type', 'bonus_reason', 'activity',
    'attendance', 'bonus_entry', 'lions_year_status', 'club_access', 'audit_log'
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
    'club', 'member', 'club_access', 'term', 'activity_type', 'bonus_reason',
    'activity', 'attendance', 'bonus_entry', 'lions_year_status',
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
    from public_ranking('lions-clube-modelo-7k2m', current_setting('test.year')::int);
  if n = 0 then
    raise exception
      'FALHOU: o ranking público não devolveu linha alguma com o slug certo — '
      'as recusas abaixo passariam por engano.';
  end if;

  select count(*) into n from public_club('lions-clube-modelo-7k2m');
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
      'lions-clube-modelo-7k2m',
      current_setting('test.year')::int,
      current_setting('test.left')::uuid
    );
  if n <> 0 then
    raise exception
      'FALHOU: o extrato público expôs quem saiu do clube (% linha(s)).', n;
  end if;

  select count(*) into n
    from public_statement_header(
      'lions-clube-modelo-7k2m',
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
      'lions-clube-modelo-7k2m',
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
update club set blocked_at = now() where slug = 'lions-clube-modelo-7k2m';
set local role anon;

do $$
declare n int;
begin
  select count(*) into n from public_club('lions-clube-modelo-7k2m');
  if n <> 0 then
    raise exception 'FALHOU: clube bloqueado continuou visível na leitura pública.';
  end if;
  select count(*) into n
    from public_ranking('lions-clube-modelo-7k2m', current_setting('test.year')::int);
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
       'lions_year'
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

-- ── O cadastro do clube, do começo ao fim ───────────────────────────────────
--
-- Cobre o que a `0013` trouxe para dentro da transação: a conta do secretário
-- nasce aqui, junto com o clube. São três coisas que só a execução prova —
-- que a conta é criada com o formato que o provedor de autenticação espera,
-- que o número repetido é recusado, e que a recusa **não deixa nada para
-- trás**.

-- Uma conta de presidente, como o aplicativo cria antes de chamar a função.
insert into auth.users (id, email, aud, role, is_sso_user, is_anonymous)
values (
  '00000000-0000-0000-0000-0000000000c1', 'presidente-novo@clube.invalid',
  'authenticated', 'authenticated', false, false
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c1')::text,
  true
);
set local role authenticated;

-- A chamada roda como `authenticated`, que é como o aplicativo chama. As
-- conferências vêm depois, **fora desse papel**: no Supabase `authenticated`
-- não lê `auth.users`, e é justamente essa restrição que o teste precisa
-- respeitar para não afirmar mais do que a produção permite.
do $$
declare
  v_resposta jsonb;
begin
  v_resposta := register_club(
    'Lions Clube do Teste', 'Ji-Paraná', 'RO', 'A', 'LD-4',
    '99888777000166', 'Rua do Teste, 1',
    'Ana Souza', '69999990101',
    'Carlos Lima', '69999990102',
    'lions-clube-do-teste-9z9z',
    'Ana', 'Souza', 'Carlos', 'Lima',
    '69999990102@clube.invalid', '69999990102'
  );

  if not (v_resposta -> 'secretary_access')::boolean then
    raise exception
      'FALHOU: o cadastro não deu acesso ao secretário — é o que a tela lê '
      'para dizer que ele já pode entrar.';
  end if;

  perform set_config(
    'test.club_novo', v_resposta -> 'club' ->> 'id', true
  );
end;
$$;

reset role;

do $$
declare
  n      int;
  v_club uuid := current_setting('test.club_novo')::uuid;
begin
  -- A conta do secretário nasceu, e com o que o GoTrue exige para a entrada.
  select count(*) into n
    from auth.users u
   where u.email = '69999990102@clube.invalid'
     and u.encrypted_password is not null
     and u.email_confirmed_at is not null
     -- As quatro colunas de token: `null` faz o GoTrue falhar com
     -- "Database error querying schema", que não diz nada sobre a causa.
     and u.confirmation_token = ''
     and u.recovery_token = ''
     and u.email_change = ''
     and u.email_change_token_new = ''
     -- A marcação que obriga a trocar a senha inicial.
     and (u.raw_user_meta_data ->> 'senha_inicial')::boolean;
  if n <> 1 then
    raise exception 'FALHOU: a conta do secretário não nasceu como o provedor espera.';
  end if;

  -- A senha inicial é o próprio número, e precisa conferir de verdade: é com
  -- ela que o secretário entra da primeira vez.
  select count(*) into n
    from auth.users u
   where u.email = '69999990102@clube.invalid'
     and u.encrypted_password = extensions.crypt('69999990102', u.encrypted_password);
  if n <> 1 then
    raise exception 'FALHOU: a senha inicial do secretário não é o número dele.';
  end if;

  select count(*) into n
    from auth.identities i
    join auth.users u on u.id = i.user_id
   where u.email = '69999990102@clube.invalid' and i.provider = 'email';
  if n <> 1 then
    raise exception
      'FALHOU: a conta do secretário nasceu sem identidade — ela existe e não entra.';
  end if;

  -- E o vínculo com o clube, que é o que tira ele da tela "sem clube".
  select count(*) into n
    from club_access ca
    join auth.users u on u.id = ca.auth_user_id
   where ca.club_id = v_club and ca.role = 'secretary'
     and u.email = '69999990102@clube.invalid';
  if n <> 1 then
    raise exception 'FALHOU: o secretário ficou sem vínculo com o clube.';
  end if;

  -- O mandato do ano sai do mesmo cadastro, por gatilho: é o que tira os dois
  -- dirigentes do ranking sem ninguém precisar lembrar.
  select count(*) into n from term where club_id = v_club;
  if n <> 2 then
    raise exception
      'FALHOU: o cadastro registrou % mandato(s) dos dois esperados.', n;
  end if;
end;
$$;

-- ── A recusa não deixa rastro ───────────────────────────────────────────────
--
-- Era o buraco que fechou: a conta do secretário ficava para trás quando o
-- cadastro falhava, ocupando o número dele, e a tentativa seguinte era
-- recusada pelo rastro da anterior.
reset role;
insert into auth.users (id, email, aud, role, is_sso_user, is_anonymous)
values (
  '00000000-0000-0000-0000-0000000000c2', 'presidente-outro@clube.invalid',
  'authenticated', 'authenticated', false, false
);
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000c2')::text,
  true
);
set local role authenticated;

do $$
begin
  begin
    perform register_club(
      'Lions Clube Repetido', 'Ji-Paraná', 'RO', 'A', 'LD-4',
      '44555666000199', 'Rua do Teste, 2',
      'Bia Alves', '69999990103',
      'Dino Melo', '69999990104',
      'lions-clube-repetido-8y8y',
      'Bia', 'Alves', 'Dino', 'Melo',
      -- O mesmo número do secretário do cadastro anterior.
      '69999990102@clube.invalid', '69999990102'
    );
    raise exception 'FALHOU: o cadastro aceitou um número de secretário já usado.';
  exception
    when sqlstate 'P0005' then
      null;  -- É o esperado: o código que a tela traduz no campo do secretário.
  end;
end;
$$;

reset role;

do $$
declare n int;
begin
  -- Nada do cadastro recusado sobreviveu.
  select count(*) into n from club where cnpj = '44555666000199';
  if n <> 0 then
    raise exception 'FALHOU: o clube do cadastro recusado ficou no banco.';
  end if;

  select count(*) into n from auth.users where email = '69999990104@clube.invalid';
  if n <> 0 then
    raise exception
      'FALHOU: a conta do secretário sobreviveu a um cadastro recusado — é o '
      'rastro que barra a tentativa seguinte.';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claims', null, true);

-- Nada é preservado: a massa do teste existe só dentro desta transação.
rollback;

\echo 'RLS: todos os casos passaram.'
