-- ============================================================================
-- 0017 — O painel do administrador da plataforma
--
-- **O que esta migration encerra.** A `0014` criou o convite `founder` e
-- registrou, no próprio comentário da tabela, que ele é "emitido pelo
-- administrador da plataforma, **no SQL Editor**". Era a única porta de entrada
-- de um clube novo na plataforma, e ela exigia abrir o painel do Supabase e
-- escrever um `insert` à mão — inclusive para consultar o que já havia sido
-- emitido, ou para cancelar um convite que foi para a pessoa errada.
--
-- Aqui o administrador ganha as funções que faltavam, em duas frentes:
--
--   1. **os convites de fundação** — emitir com uma anotação de quem é,
--      listar com o estado de cada um, e cancelar o que ainda não foi usado;
--   2. **o socorro a um clube** — ver quem tem acesso, devolver o acesso a um
--      associado indicado, revogar um acesso e emitir o convite do cargo vago.
--
-- **Nenhuma tabela nova, nenhuma coluna nova.** Tudo isto já cabia em
-- `club_invite` e `club_access` como a `0014` e a `0001` as deixaram. O que
-- faltava era o caminho.
--
-- ── Por que funções, e não RLS direta ───────────────────────────────────────
--
-- `club_invite` tem RLS ligada e **nenhuma política**, por decisão da `0014`:
-- ninguém a lê direto, todo acesso passa por função `security definer`. Esta
-- migration não abre exceção — abriria a linha inteira (código, quem emitiu,
-- dados de quem aceitou) para responder perguntas que cabem em três campos.
--
-- Já `club_access` **tem** política que alcança o administrador
-- (`club_access_write`, da `0005`, é `for all ... or is_platform_admin()`), e
-- portanto um `delete` direto funcionaria. Ainda assim `admin_revoke_access`
-- existe, por três motivos que a política não resolve: um `delete` que não
-- encontra linha não é erro — devolveria sucesso ao revogar um cargo vago;
-- a política também vale para o clube, que **não** deve revogar acesso; e é
-- preciso um lugar para o comentário sobre o mandato preservado, que é a
-- decisão menos óbvia deste arquivo.
--
-- ── A guarda ────────────────────────────────────────────────────────────────
--
-- Toda função abre com `is_platform_admin()` e recusa com `42501`. O `grant` é
-- para `authenticated` — quem restringe é a guarda, não o privilégio, do mesmo
-- jeito que `accept_invite` e `register_club` fazem desde a `0014`.
--
-- **`P0007` é código novo** e foi acrescentado ao `error_mapper` do aplicativo
-- na mesma alteração. Sem isso ele cairia na classificação por mensagem e
-- viraria "erro inesperado", engolindo o texto escrito aqui. Não se usa `P0001`
-- para isto: ele é o código padrão de todo `raise exception` sem `errcode`, e
-- mapeá-lo faria qualquer exceção não classificada mentir sobre o que houve.
-- ============================================================================

-- ── Emitir convite de fundação ──────────────────────────────────────────────
--
-- **A anotação é o que torna a lista utilizável.** Sem ela, trinta convites
-- viram trinta códigos anônimos e o administrador não sabe mais qual foi para
-- quem. Ela é livre de propósito: "Lions Ji-Paraná — falei com o Carlos" diz
-- mais do que qualquer campo estruturado que se pudesse inventar aqui.
--
-- **Trinta dias, e não os sete do `partner`.** Os dois prazos medem coisas
-- diferentes: o convite de parceiro é entregue a alguém que está do lado,
-- naquele dia; o de fundação atravessa uma negociação com um clube que ainda
-- está decidindo entrar.
create or replace function issue_founder_invite(
  p_note text,
  p_days int default 30
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v club_invite;
begin
  if not is_platform_admin() then
    raise exception 'Área restrita.' using errcode = '42501';
  end if;

  -- `role` e `club_id` nascem nulos **por definição** do convite de fundação
  -- (`0014`): quem aceita é que escolhe o cargo, e o clube é carimbado por
  -- `register_club` quando ele nasce.
  insert into club_invite (code, kind, role, club_id, note, created_by, expires_at)
  values (
    new_invite_code(),
    'founder',
    null,
    null,
    nullif(btrim(coalesce(p_note, '')), ''),
    auth.uid(),
    now() + make_interval(days => p_days)
  )
  returning * into v;

  return to_jsonb(v);
end;
$$;

revoke execute on function issue_founder_invite(text, int) from public, anon;
grant execute on function issue_founder_invite(text, int) to authenticated;

-- ── Listar os convites de fundação ──────────────────────────────────────────
--
-- **Devolve os campos crus, e nenhum estado calculado.** Quem decide se um
-- convite está pendente, vencido, aceito ou já fundou é a entidade `AdminInvite`
-- no aplicativo. Se o estado viesse pronto daqui, a mesma regra existiria em
-- duas linguagens, e a tela passaria a depender do relógio do servidor para uma
-- decisão que ela sabe tomar sozinha.
--
-- **A ordenação, essa sim, é daqui.** Pendentes primeiro, o resto por data
-- decrescente: com trinta clubes serão sessenta e tantos convites, e o que o
-- administrador procura é sempre o que ainda está em aberto. Isto é ordem de
-- transporte, da mesma natureza do `order by name` de qualquer listagem — não
-- é a regra de estado voltando para o banco.
create or replace function list_founder_invites()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not is_platform_admin() then
    raise exception 'Área restrita.' using errcode = '42501';
  end if;

  -- `coalesce` sobre o agregado: sem nenhum convite, `jsonb_agg` devolve nulo,
  -- e a lista vazia precisa chegar como `[]` para o aplicativo percorrê-la sem
  -- caso especial.
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'code',       ci.code,
        'note',       ci.note,
        'created_at', ci.created_at,
        'expires_at', ci.expires_at,
        'revoked_at', ci.revoked_at,
        'claimed_at', ci.claimed_at,
        'club_id',    ci.club_id,
        'club_name',  c.name,
        'first_name', ci.first_name,
        'last_name',  ci.last_name
      )
      order by
        case
          when ci.revoked_at is null
           and ci.claimed_at is null
           and (ci.expires_at is null or ci.expires_at > now()) then 0
          else 1
        end,
        ci.created_at desc
    ),
    '[]'::jsonb
  )
  into v_result
  from club_invite ci
  left join club c on c.id = ci.club_id
  where ci.kind = 'founder';

  return v_result;
end;
$$;

revoke execute on function list_founder_invites() from public, anon;
grant execute on function list_founder_invites() to authenticated;

-- ── Cancelar um convite de fundação ─────────────────────────────────────────
--
-- **Só o que ainda não foi usado.** Um convite já aceito não é cancelado aqui,
-- e isso não é omissão: quem o aceitou pode estar no meio do cadastro do clube,
-- e revogá-lo o deixaria com uma conta em pé, sem clube e sem caminho de volta
-- — exatamente o estado que a `0016` veio evitar que a interface produzisse.
create or replace function revoke_founder_invite(p_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not is_platform_admin() then
    raise exception 'Área restrita.' using errcode = '42501';
  end if;

  update club_invite ci
     set revoked_at = now()
   where ci.code = upper(btrim(coalesce(p_code, '')))
     and ci.kind = 'founder'
     and ci.claimed_at is null
     and ci.revoked_at is null;

  -- Cobre os três casos numa resposta só — código inexistente, já aceito e já
  -- revogado —, porque a ação do administrador é a mesma nos três: nenhuma.
  if not found then
    raise exception 'Este convite não pode mais ser cancelado.'
      using errcode = 'P0006';
  end if;
end;
$$;

revoke execute on function revoke_founder_invite(text) from public, anon;
grant execute on function revoke_founder_invite(text) to authenticated;

-- ── O clube, como o administrador precisa vê-lo ─────────────────────────────
--
-- **Uma chamada só, porque é uma tela só.** Quatro consultas separadas fariam
-- a tela de detalhe chegar em quatro tempos, cada seção piscando na sua vez.
--
-- **As linhas vão inteiras (`to_jsonb`), e não uma seleção de colunas.** O
-- aplicativo lê o clube com o mesmo `ClubModel` que usa em todo lugar, e ele
-- exige as treze colunas; uma seleção parcial quebraria a conversão com um erro
-- de tipo — que, por não ser erro do Postgres, escaparia da tradução e chegaria
-- à tela como "erro inesperado".
create or replace function admin_club_detail(p_club_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_club club;
begin
  if not is_platform_admin() then
    raise exception 'Área restrita.' using errcode = '42501';
  end if;

  select * into v_club from club c where c.id = p_club_id;

  if not found then
    raise exception 'Clube não encontrado.' using errcode = 'P0007';
  end if;

  return jsonb_build_object(
    'club', to_jsonb(v_club),

    -- `identity` é o nome de usuário, não o endereço inteiro: todo login é um
    -- e-mail sintético em `@clube.invalid`, e mostrar o domínio na tela seria
    -- exibir uma informação que não existe fora do provedor de autenticação. É
    -- o mesmo recorte de `reset_club_access`, na `0008`.
    'accesses', (
      select coalesce(
        jsonb_agg(
          jsonb_build_object(
            'role',         ca.role,
            'member_id',    ca.member_id,
            'member_name',  m.first_name || ' ' || m.last_name,
            'auth_user_id', ca.auth_user_id,
            'identity',     split_part(u.email, '@', 1)
          )
          order by ca.role
        ),
        '[]'::jsonb
      )
      from club_access ca
      join member m on m.id = ca.member_id
      left join auth.users u on u.id = ca.auth_user_id
      where ca.club_id = p_club_id
    ),

    -- Só os ativos: são os candidatos a ocupar um cargo, e quem saiu do clube
    -- não é um deles.
    'members', (
      select coalesce(jsonb_agg(to_jsonb(m) order by m.first_name, m.last_name), '[]'::jsonb)
      from member m
      where m.club_id = p_club_id and m.active
    ),

    -- **Só os anos de fato encerrados.** Sem esta lista, a tela ofereceria os
    -- últimos anos às cegas, e reabrir um ano que nunca foi encerrado é uma
    -- escrita que não afeta linha nenhuma e não avisa.
    'closed_years', (
      select coalesce(jsonb_agg(ys.lions_year order by ys.lions_year desc), '[]'::jsonb)
      from lions_year_status ys
      where ys.club_id = p_club_id and ys.closed_at is not null
    ),

    'pending_partner_invite', (
      select to_jsonb(ci)
      from club_invite ci
      where ci.club_id = p_club_id
        and ci.kind = 'partner'
        and ci.claimed_at is null
        and ci.revoked_at is null
    )
  );
end;
$$;

revoke execute on function admin_club_detail(uuid) from public, anon;
grant execute on function admin_club_detail(uuid) to authenticated;

-- ── Revogar o acesso de um dirigente ────────────────────────────────────────
--
-- **O mandato (`term`) do ano não é apagado, e isso é a decisão, não um
-- esquecimento.** O gatilho `club_access_registers_term` da `0002` é
-- `after insert or update of member_id` — não dispara em `delete` —, então o
-- mandato permanece por omissão. É o comportamento certo: a pessoa foi
-- dirigente de fato durante o ano e continua fora do ranking daquele ano.
-- Apagar o mandato mudaria um resultado em apuração por causa de uma decisão
-- administrativa tomada depois.
--
-- **A conta de login não é tocada.** Ela fica sem clube, que é estado legítimo
-- desde a `0014` e permite reaproveitá-la num convite futuro. Apagar conta é
-- irreversível, e este projeto já pagou o preço de automatizar essa decisão.
create or replace function admin_revoke_access(
  p_club_id uuid,
  p_role    text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not is_platform_admin() then
    raise exception 'Área restrita.' using errcode = '42501';
  end if;

  delete from club_access ca
   where ca.club_id = p_club_id
     and ca.role = p_role::club_role;

  if not found then
    raise exception 'Ninguém ocupa esse cargo neste clube.'
      using errcode = 'P0007';
  end if;
end;
$$;

revoke execute on function admin_revoke_access(uuid, text) from public, anon;
grant execute on function admin_revoke_access(uuid, text) to authenticated;

-- ── Emitir o convite de um cargo vago, por fora do clube ────────────────────
--
-- **Não é `issue_partner_invite` com outro nome.** Aquela deduz clube e cargo
-- do vínculo de quem chama (`club_access` por `auth.uid()`); o administrador
-- não tem vínculo com clube nenhum, então ela responderia "só quem tem acesso a
-- um clube pode convidar". São operações diferentes com nomes parecidos.
--
-- Este é o caminho de socorro para o clube que perdeu os dois acessos: o
-- administrador devolve um deles com `admin_revoke_access`/`club_access`, ou
-- emite daqui o convite do cargo que ficou vago.
create or replace function admin_issue_partner_invite(
  p_club_id uuid,
  p_role    text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role club_role := p_role::club_role;
  v      club_invite;
begin
  if not is_platform_admin() then
    raise exception 'Área restrita.' using errcode = '42501';
  end if;

  -- Avisar antes de a pessoa gastar esforço: o limite de dois acessos por clube
  -- é `unique (club_id, role)` desde a `0001`, e sem esta verificação a recusa
  -- só apareceria quando o convidado já tivesse criado a conta.
  if exists (
    select 1 from club_access ca
     where ca.club_id = p_club_id and ca.role = v_role
  ) then
    raise exception 'Este cargo já está ocupado no clube.'
      using errcode = '42501';
  end if;

  -- **Obrigatório antes do `insert`**: `club_invite_one_pending_partner` é um
  -- índice único parcial e recusaria o segundo pendente com `23505`, que
  -- chegaria à tela como violação de unicidade em vez de "convite emitido".
  update club_invite ci
     set revoked_at = now()
   where ci.club_id = p_club_id
     and ci.kind = 'partner'
     and ci.claimed_at is null
     and ci.revoked_at is null;

  -- Sete dias: aqui o prazo é o do convite de parceiro, e não os trinta do
  -- convite de fundação — quem recebe já está no clube.
  insert into club_invite (code, kind, role, club_id, created_by, expires_at)
  values (new_invite_code(), 'partner', v_role, p_club_id, auth.uid(),
          now() + interval '7 days')
  returning * into v;

  return to_jsonb(v);
end;
$$;

revoke execute on function admin_issue_partner_invite(uuid, text) from public, anon;
grant execute on function admin_issue_partner_invite(uuid, text) to authenticated;

notify pgrst, 'reload schema';
