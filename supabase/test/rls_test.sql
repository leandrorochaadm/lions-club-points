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
       'lions_year',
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

-- Nada é preservado: a massa do teste existe só dentro desta transação.
rollback;

\echo 'RLS: todos os casos passaram.'
