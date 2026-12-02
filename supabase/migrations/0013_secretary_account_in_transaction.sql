-- ============================================================================
-- 0013 — A conta do secretário nasce dentro da transação
--
-- **O que ficava de fora do tudo-ou-nada.** As escritas do clube sempre foram
-- uma transação: clube, associados e vínculos nascem juntos ou não nascem. A
-- criação das *contas*, não — ela era feita pelo aplicativo, contra a API do
-- provedor de autenticação, antes desta chamada. Duas operações, dois
-- sistemas, sem transação em comum.
--
-- O estrago aparecia quando a segunda falhava: a conta do secretário ficava,
-- sem clube e ocupando o número dele. Na tentativa seguinte o cadastro era
-- recusado — o presidente corrigia tudo o que sabia estar errado e continuava
-- barrado pelo rastro da própria tentativa anterior. O aplicativo passou a
-- desfazer isso à mão, com uma função que apagava conta por identificador;
-- esta migration torna esse conserto desnecessário, porque não há mais o que
-- desfazer.
--
-- **Por que dá para fazer aqui.** `auth.users` é uma tabela deste mesmo banco,
-- e a `0008` já escreve nela para redefinir senha, com `crypt` da `pgcrypto`.
-- O caminho é o mesmo, e o ganho é que a conta passa a nascer na transação do
-- clube: ou tudo existe, ou nada existe.
--
-- **A conta do presidente continua vindo do provedor**, e continua sendo
-- assim de propósito: é a sessão dela que autentica esta chamada. Trazer a
-- criação dela para cá exigiria abrir a função ao visitante anônimo, que é a
-- barreira que hoje impede cadastro em massa.
-- ============================================================================

-- ── Criar conta neste banco ─────────────────────────────────────────────────
--
-- **As colunas de token precisam de string vazia, não `null`.** O GoTrue falha
-- ao lê-las com `Database error querying schema` — mensagem que não diz nada
-- sobre a causa e custa horas. Está registrado em `supabase/SETUP.md`.
--
-- A linha em `auth.identities` acompanha: as versões recentes do GoTrue a
-- esperam para a entrada por senha, e sem ela a conta existe mas não entra.
create or replace function create_login(p_email text, p_password text)
returns uuid
language plpgsql
security definer
-- `extensions` no caminho pela `pgcrypto`, de onde vêm `crypt` e `gen_salt` —
-- mesmo motivo da `0008`.
set search_path = public, extensions
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  if p_email is null or p_password is null then
    raise exception 'Informe o acesso a criar.' using errcode = '22023';
  end if;

  -- Número já usado por outra conta. Código próprio, para o aplicativo poder
  -- apontar o campo do secretário em vez de exibir uma recusa genérica.
  if exists (select 1 from auth.users where email = p_email) then
    raise exception 'Este acesso já existe.' using errcode = 'P0005';
  end if;

  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at,
    confirmation_token, recovery_token,
    email_change, email_change_token_new
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id,
    'authenticated', 'authenticated', p_email,
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    -- Confirmado na criação: o endereço é técnico e nunca recebe mensagem, e
    -- o projeto não envia e-mail nenhum.
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    -- A senha inicial é o WhatsApp da pessoa; a marcação é o que obriga a
    -- trocá-la na primeira entrada.
    '{"senha_inicial": true}'::jsonb,
    now(), now(),
    '', '', '', ''
  );

  insert into auth.identities (
    provider_id, user_id, identity_data, provider,
    last_sign_in_at, created_at, updated_at
  ) values (
    v_id::text, v_id,
    jsonb_build_object('sub', v_id::text, 'email', p_email, 'email_verified', true),
    'email', now(), now(), now()
  );

  return v_id;
end;
$$;

-- Ninguém chama de fora: é usada só pela `register_club`, que é `security
-- definer` e roda como dono. Uma função que cria conta não pode estar ao
-- alcance de quem quer que seja.
revoke execute on function create_login(text, text) from public, anon, authenticated;

-- ── O cadastro, agora com a conta do secretário dentro ───────────────────────
--
-- A assinatura muda, então a anterior é removida: mantê-la faria o PostgREST
-- escolher pela contagem de parâmetros, e um cadastro pelo caminho antigo
-- passaria despercebido.
drop function if exists register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, uuid
);

create or replace function register_club(
  p_name                 text,
  p_city                 text,
  p_state                text,
  p_division             text,
  p_district             text,
  p_cnpj                 text,
  p_address              text,
  p_president_name       text,
  p_president_whatsapp   text,
  p_secretary_name       text,
  p_secretary_whatsapp   text,
  p_slug                 text,
  p_president_first_name text,
  p_president_last_name  text,
  p_secretary_first_name text,
  p_secretary_last_name  text,
  -- Endereço técnico e senha inicial do secretário. A conta dele nasce
  -- **aqui dentro**, na mesma transação do clube — ver o cabeçalho.
  --
  -- O e-mail vem montado pelo aplicativo porque é ele que conhece o domínio
  -- interno (`clube.invalid`): repetir a constante aqui criaria dois lugares
  -- para desencontrar.
  p_secretary_email    text default null,
  p_secretary_password text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user            uuid := auth.uid();
  v_secretary_access boolean := false;
  v_secretary_user  uuid;
  v_club         club;
  v_president_id uuid;
  v_secretary_id uuid;
begin
  if v_user is null then
    raise exception 'Entre no sistema antes de cadastrar o clube.'
      using errcode = '42501';
  end if;

  if exists (select 1 from club_access ca where ca.auth_user_id = v_user) then
    raise exception 'Esta conta já tem acesso a um clube.'
      using errcode = 'P0004';
  end if;

  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp,
    secretary_name, secretary_whatsapp, slug
  ) values (
    p_name, p_city, p_state, p_division, p_district, p_cnpj, p_address,
    p_president_name, p_president_whatsapp,
    p_secretary_name, p_secretary_whatsapp, p_slug
  )
  returning * into v_club;

  insert into member (club_id, first_name, last_name)
  values (v_club.id, p_president_first_name, p_president_last_name)
  returning id into v_president_id;

  insert into club_access (club_id, role, member_id, auth_user_id, created_by)
  values (v_club.id, 'president', v_president_id, v_user, v_user);

  -- O secretário entra como associado mesmo sem conta: é o que permite dar
  -- acesso a ele depois sem passar pela tela de associados.
  if length(btrim(coalesce(p_secretary_first_name, ''))) > 0
     and length(btrim(coalesce(p_secretary_last_name, ''))) > 0 then
    insert into member (club_id, first_name, last_name)
    values (v_club.id, p_secretary_first_name, p_secretary_last_name)
    -- Presidente e secretário com o mesmo nome é o clube pequeno em que uma
    -- pessoa acumula os dois cargos: o associado já existe, e serve.
    on conflict (club_id, first_name, last_name) do nothing
    returning id into v_secretary_id;

    if v_secretary_id is null then
      select id into v_secretary_id
        from member
       where club_id = v_club.id
         and first_name = p_secretary_first_name
         and last_name = p_secretary_last_name;
    end if;

    if p_secretary_email is not null
       and v_secretary_id is distinct from v_president_id then
      v_secretary_user := create_login(p_secretary_email, p_secretary_password);

      insert into club_access (club_id, role, member_id, auth_user_id, created_by)
      values (v_club.id, 'secretary', v_secretary_id, v_secretary_user, v_user);
      v_secretary_access := true;
    end if;
  end if;

  -- A resposta diz **se o secretário saiu com acesso**, e não só qual clube
  -- nasceu. O vínculo depende de condições avaliadas aqui dentro — nome e
  -- sobrenome preenchidos, associado distinto do presidente, conta informada
  -- —, e o aplicativo não tem como saber o desfecho sem perguntar. Sem isto
  -- ele deduzia pela conta criada e anunciava um acesso que não existia.
  return jsonb_build_object(
    'club', to_jsonb(v_club),
    'secretary_access', v_secretary_access
  );
end;
$$;


grant execute on function register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, text, text
) to authenticated;

notify pgrst, 'reload schema';
