-- ============================================================================
-- 0012 — O cadastro responde se o secretário saiu com acesso
--
-- **O que se deduzia errado.** A função devolvia a linha do clube, e o
-- aplicativo concluía que o secretário estava pronto porque a *conta* dele
-- havia sido criada no passo anterior. Conta criada e acesso concedido são
-- coisas diferentes: o vínculo só nasce aqui dentro, e depende de condições
-- avaliadas aqui — nome e sobrenome preenchidos, associado distinto do
-- presidente, conta informada.
--
-- Quando alguma não se cumpria, o cadastro terminava anunciando "o secretário
-- já pode entrar", o presidente mandava os dados pelo WhatsApp, e o secretário
-- caía numa sessão sem clube. O caso comum era o mais bobo: nome sem
-- sobrenome, que o banco recusa para criar o associado.
--
-- **O retorno passa a ser `jsonb`.** Um segundo valor não cabe em `returns
-- club`, e uma coluna a mais no clube guardaria no cadastro do clube um dado
-- que é do cadastro — não do clube.
--
-- O aplicativo passou a recusar antes o que produzia esses casos; isto é a
-- outra metade: quem grava o vínculo é quem responde se ele existe.
-- ============================================================================

-- Trocar o tipo de retorno exige remover a função antes: o Postgres recusa
-- `create or replace` que mude a assinatura de retorno. O `grant` é reaplicado
-- no fim, porque o `drop` leva junto o privilégio.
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
  -- Conta do secretário, criada pelo aplicativo antes desta chamada: só o
  -- provedor de autenticação sabe criar conta, e o banco não o alcança.
  -- Nulo quando a criação da conta falhou — o clube é cadastrado do mesmo
  -- jeito, e o presidente concede o acesso depois, pela tela.
  p_secretary_auth_user_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user            uuid := auth.uid();
  v_secretary_access boolean := false;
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

    if p_secretary_auth_user_id is not null
       and v_secretary_id is distinct from v_president_id then
      insert into club_access (club_id, role, member_id, auth_user_id, created_by)
      values (
        v_club.id, 'secretary', v_secretary_id,
        p_secretary_auth_user_id, v_user
      );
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
  text, text, text, text, text, text, text, text, text, uuid
) to authenticated;

notify pgrst, 'reload schema';
