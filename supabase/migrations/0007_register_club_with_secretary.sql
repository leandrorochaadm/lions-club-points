-- ============================================================================
-- 0007 — O cadastro do clube já deixa o secretário pronto
--
-- Antes, o cadastro criava só o presidente como associado. O nome do
-- secretário ficava no cadastro do clube como informação de contato, e quem
-- fosse dar acesso a ele não o encontrava na lista de associados — sem
-- nenhuma pista de que era preciso cadastrá-lo antes.
--
-- O formulário já pergunta nome e WhatsApp das duas pessoas. Agora os dois
-- viram associados e os dois recebem acesso, e o clube sai do cadastro pronto
-- para lançar presença.
-- ============================================================================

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
returns club
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user         uuid := auth.uid();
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
      using errcode = '42501';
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
    end if;
  end if;

  return v_club;
end;
$$;

grant execute on function register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, uuid
) to authenticated;

-- A assinatura anterior deixa de existir: manter as duas faria o PostgREST
-- escolher pela contagem de parâmetros, e um cadastro sem secretário passaria
-- despercebido.
drop function if exists register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text
);
