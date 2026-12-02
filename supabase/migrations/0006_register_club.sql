-- ============================================================================
-- 0006 — Cadastro do clube numa transação só
--
-- Cadastrar um clube são três escritas — clube, associado presidente e acesso —
-- e elas precisam acontecer juntas ou nenhuma. Feitas em chamadas separadas
-- pelo aplicativo, duas coisas dão errado:
--
-- 1. **O clube nasce invisível.** A política de leitura de `club` exige
--    `id = current_club_id()`, e o vínculo de acesso ainda não existe no
--    momento do `insert ... returning`. O clube é criado e a resposta é
--    recusada pela RLS.
-- 2. **Falha no meio deixa lixo permanente.** Um clube sem acesso não é
--    alcançável por caminho nenhum — e ocupa o CNPJ, impedindo o clube de
--    tentar de novo.
--
-- `security definer` porque as três escritas acontecem antes de existir o
-- vínculo que as políticas consultam.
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
  p_president_last_name  text
)
returns club
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user      uuid := auth.uid();
  v_club      club;
  v_member_id uuid;
begin
  -- Sem sessão não há a quem dar o acesso, e o clube ficaria órfão.
  if v_user is null then
    raise exception 'Entre no sistema antes de cadastrar o clube.'
      using errcode = '42501';
  end if;

  -- Uma conta pertence a um clube. Sem isto, quem já é presidente de um clube
  -- criaria outro e perderia o acesso ao primeiro — `club_access` tem índice
  -- único por conta.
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

  -- O presidente entra como o primeiro associado da lista: é ele quem lança, e
  -- o mandato precisa apontar para um associado de verdade.
  insert into member (club_id, first_name, last_name)
  values (v_club.id, p_president_first_name, p_president_last_name)
  returning id into v_member_id;

  -- O gatilho `register_term_for_access` registra o mandato do ano a partir
  -- daqui — é o que tira o presidente do ranking enquanto durar o mandato.
  insert into club_access (club_id, role, member_id, auth_user_id, created_by)
  values (v_club.id, 'president', v_member_id, v_user, v_user);

  return v_club;
end;
$$;

grant execute on function register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text
) to authenticated;
