-- ============================================================================
-- 0014 — Cadastro por convite
--
-- **O que esta migration encerra.** Até a `0013`, cadastrar um clube era uma
-- ação só: o aplicativo criava a conta do presidente no provedor de
-- autenticação e, em seguida, chamava `register_club`. Dois sistemas, sem
-- transação em comum. Quando a segunda escrita falhava, a conta ficava para
-- trás — e o remédio adotado foi apagá-la, código que chegou a apagar a conta
-- de um usuário real por engano.
--
-- A `0013` trouxe a conta do *secretário* para dentro da transação, escrevendo
-- direto em `auth.users` e `auth.identities`. Resolveu o sintoma ao preço de
-- reimplementar o provedor de autenticação: 35 colunas, quatro tokens que não
-- podem ser nulos, e uma senha inicial que é o WhatsApp da pessoa.
--
-- Aqui o cadastro passa a ter **duas etapas ligadas por um convite**:
--
--   1. a pessoa recebe um link, cria a própria conta pelo provedor (senha
--      escolhida por ela) e **reivindica** o convite;
--   2. já logada, cadastra o clube.
--
-- A consequência que importa: **conta sem clube deixa de ser resíduo e passa a
-- ser estado legítimo e retomável.** Fechar a aba no meio não perde nada — a
-- pessoa entra de novo e continua de onde parou. Não há o que desfazer, então
-- `create_login` é removida e nada mais escreve em `auth.users` no cadastro.
--
-- **Nenhuma conta nasce mais com senha conhecida por terceiro.** Sobra um
-- caminho em que a senha volta a ser o número: a redefinição da `0008`, que
-- esta migration deliberadamente não toca — é a única recuperação do sistema,
-- já que não há envio de e-mail.
-- ============================================================================

-- ── A tabela ────────────────────────────────────────────────────────────────
--
-- Dois tipos de convite, na mesma tabela e com a mesma função de aceite:
--
-- - `founder` — emitido pelo administrador da plataforma, no SQL Editor.
--   Nasce sem cargo e sem clube: quem o recebe **escolhe** se é presidente ou
--   secretário, e o clube é carimbado quando ele o funda. O cargo é escolha de
--   quem aceita porque presidente e secretário não têm poderes diferentes —
--   nenhuma política da `0005` menciona cargo. Ele serve para tirar a pessoa
--   do ranking, pelo `term`, e para nomear a linha na tela de acessos. Em
--   clube pequeno é comum que quem opere o sistema seja o secretário, e
--   obrigá-lo a se cadastrar como presidente seria pedir um dado falso.
--
-- - `partner` — emitido pela própria `register_club` ao fim do cadastro, para
--   o cargo **oposto** ao do fundador, já com o clube preenchido.
create table if not exists club_invite (
  -- Formato `LIONS-XXXXXX`, no alfabeto sem `0`/`O` e sem `1`/`I`/`L`: são os
  -- pares que produzem erro de leitura quando o link chega quebrado no
  -- WhatsApp e alguém digita o código à mão.
  --
  -- **Seis caracteres é requisito de segurança, não estética.** `invite_preview`
  -- é chamável por visitante anônimo — tem de ser, porque quem abre o link
  -- ainda não tem conta — e ela distingue "já usado" de "não existe", o que a
  -- torna um oráculo. Com quatro caracteres seriam 923.521 combinações, força
  -- bruta viável, e o prêmio é fundar um clube na plataforma. Com seis são
  -- 887.503.681.
  code        text primary key
                check (code ~ '^LIONS-[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$'),
  kind        text not null check (kind in ('founder', 'partner')),
  -- Nulo no `founder` até o aceite; sempre preenchido no `partner`.
  role        club_role,
  -- Nulo no `founder` até o clube nascer. É o carimbo que impede o mesmo
  -- convite de fundar um segundo clube.
  club_id     uuid references club(id) on delete cascade,
  -- Anotação livre de quem emitiu ("Lions Ji-Paraná — falei com o Carlos"),
  -- para saber depois qual convite foi para quem.
  note        text,
  created_at  timestamptz not null default now(),
  created_by  uuid references auth.users(id) on delete set null,
  expires_at  timestamptz,
  revoked_at  timestamptz,
  claimed_at  timestamptz,
  -- **`on delete set null` é obrigatório**, não preferência. A linha é
  -- registro histórico do que aconteceu: sem a cláusula, apagar uma conta que
  -- reivindicou convite falharia por violação de chave estrangeira, e
  -- `delete_orphan_account` passaria a errar em silêncio.
  claimed_by  uuid references auth.users(id) on delete set null,
  -- Os dados da pessoa moram **na linha do convite**, e não na metadata da
  -- conta. A metadata é editável pelo próprio usuário via `auth.updateUser`, e
  -- `register_club` precisa do nome do fundador *depois*, na etapa seguinte.
  -- Ler de um campo que o interessado pode reescrever entre uma etapa e outra
  -- é frágil sem ganho: esta linha só é escrita pelas funções abaixo.
  first_name  text,
  last_name   text,
  whatsapp    text
);

-- **Um único convite `partner` pendente por clube.** É o que torna "emitir
-- outro" uma operação sem ambiguidade: não há como haver dois em circulação
-- disputando o mesmo cargo.
create unique index if not exists club_invite_one_pending_partner
  on club_invite (club_id)
  where kind = 'partner' and claimed_at is null and revoked_at is null;

create index if not exists club_invite_claimed_by_idx on club_invite (claimed_by);

-- RLS ligada e **nenhuma política**: ninguém lê nem escreve esta tabela
-- direto. Todo acesso passa pelas funções `security definer` abaixo. É a mesma
-- escolha de `delete_orphan_account` na `0009`.
alter table club_invite enable row level security;

-- ── Gerar código ────────────────────────────────────────────────────────────
--
-- Tenta até achar um código livre. A colisão é improvável em 887 milhões, mas
-- "improvável" numa chave primária é uma exceção crua na cara de quem estava
-- cadastrando o clube.
create or replace function new_invite_code()
returns text
language plpgsql
volatile
set search_path = public
as $$
declare
  v_code text;
begin
  for i in 1..10 loop
    select 'LIONS-' || string_agg(
             substr('ABCDEFGHJKMNPQRSTUVWXYZ23456789',
                    1 + floor(random() * 31)::int, 1), '')
      into v_code
      from generate_series(1, 6);

    if not exists (select 1 from club_invite ci where ci.code = v_code) then
      return v_code;
    end if;
  end loop;

  raise exception 'Não foi possível gerar um código de convite.'
    using errcode = 'P0006';
end;
$$;

revoke execute on function new_invite_code() from public, anon, authenticated;

-- ── Prévia do convite ───────────────────────────────────────────────────────
--
-- **Devolve um estado, e não um booleano.** O link chega pelo WhatsApp e fica
-- lá para sempre: a pessoa toca nele de novo dias depois, o cônjuge abre o
-- mesmo link, o próprio fundador volta para conferir. Nessas horas, "este
-- convite não é válido" manda alguém procurar o administrador por um problema
-- que não existe.
--
-- Três decisões embutidas:
--
-- 1. **`revoked` e `unknown` respondem igual, de propósito.** Separá-los
--    confirmaria a um estranho que aquele código existiu um dia. É a mesma
--    escolha de `public_club`, que responde "não encontrado" tanto para slug
--    inexistente quanto para clube bloqueado.
-- 2. **`claimed_by_me` exige sessão** e só aparece para quem é o dono. É a
--    retomada de quem fechou a aba no meio.
-- 3. **`club_name` e `club_id` só acompanham `valid` e `claimed_by_me`.** Não
--    há motivo para dizer de que clube se tratava a quem não vai prosseguir. E
--    `club_id` tem razão concreta de existir: é ele que diz se um convite
--    `founder` já fundou clube, e portanto se o botão "Continuar" leva ao
--    cadastro ou ao ranking.
--
-- Nunca levanta exceção: a tela sempre tem o que dizer.
create or replace function invite_preview(p_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v club_invite;
begin
  select * into v
    from club_invite
   where code = upper(btrim(coalesce(p_code, '')));

  if not found or v.revoked_at is not null then
    return jsonb_build_object('status', 'unknown');
  end if;

  if v.claimed_at is not null then
    if v.claimed_by is not null and v.claimed_by = auth.uid() then
      return jsonb_build_object(
        'status',    'claimed_by_me',
        'kind',      v.kind,
        'role',      v.role,
        'club_id',   v.club_id,
        'club_name', (select c.name from club c where c.id = v.club_id)
      );
    end if;
    return jsonb_build_object('status', 'claimed');
  end if;

  if v.expires_at is not null and v.expires_at <= now() then
    return jsonb_build_object('status', 'expired');
  end if;

  -- Cargo ocupado entre a emissão e a abertura do link. Do ponto de vista de
  -- quem abre, "alguém já ocupou este lugar" e "alguém já usou este convite"
  -- pedem a mesma ação — daí o mesmo `claimed`.
  if v.kind = 'partner'
     and exists (select 1 from club_access ca
                  where ca.club_id = v.club_id and ca.role = v.role) then
    return jsonb_build_object('status', 'claimed');
  end if;

  return jsonb_build_object(
    'status',    'valid',
    'kind',      v.kind,
    'role',      v.role,
    'club_id',   v.club_id,
    'club_name', (select c.name from club c where c.id = v.club_id)
  );
end;
$$;

-- A única alcançável por `anon`, e por necessidade: quem abre o link ainda não
-- tem conta. Deliberadamente pobre — responde sobre **um** código por vez e
-- nunca lista.
revoke execute on function invite_preview(text) from public;
grant execute on function invite_preview(text) to anon, authenticated;

-- ── Aceitar o convite ───────────────────────────────────────────────────────
--
-- **Não é idempotente, e não deve ser**: a segunda chamada é recusada com
-- `P0006`, senão dois aceites concorrentes criariam dois vínculos. Quem precisa
-- ser idempotente é a tela, e é para isso que existe `invite_preview`.
create or replace function accept_invite(
  p_code       text,
  p_first_name text,
  p_last_name  text,
  p_whatsapp   text,
  p_role       text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user   uuid := auth.uid();
  v        club_invite;
  v_member uuid;
begin
  if v_user is null then
    raise exception 'Entre no sistema antes de aceitar o convite.'
      using errcode = '42501';
  end if;

  if length(btrim(coalesce(p_first_name, ''))) = 0
     or length(btrim(coalesce(p_last_name, ''))) = 0
     or length(btrim(coalesce(p_whatsapp, ''))) = 0 then
    raise exception 'Informe nome, sobrenome e WhatsApp.'
      using errcode = '22023';
  end if;

  if exists (select 1 from club_access ca where ca.auth_user_id = v_user) then
    raise exception 'Esta conta já tem acesso a um clube.'
      using errcode = 'P0004';
  end if;

  -- **A conta sem clube também precisa ser barrada.** Ela não tem linha em
  -- `club_access` e portanto passa pela verificação acima; sem esta, poderia
  -- reivindicar um segundo convite `founder`, e `register_club` acharia duas
  -- linhas candidatas e escolheria uma ao acaso.
  if exists (
    select 1 from club_invite ci
     where ci.kind = 'founder' and ci.claimed_by = v_user
       and ci.club_id is null and ci.revoked_at is null
  ) then
    raise exception 'Esta conta já usou um convite e ainda vai cadastrar o clube.'
      using errcode = 'P0004';
  end if;

  -- O `update` toma a trava da linha: dois aceites concorrentes não passam os
  -- dois, e o segundo não encontra linha.
  update club_invite ci
     set claimed_at = now(),
         claimed_by = v_user,
         first_name = btrim(p_first_name),
         last_name  = btrim(p_last_name),
         whatsapp   = regexp_replace(p_whatsapp, '\D', '', 'g'),
         role       = coalesce(
                        ci.role,
                        nullif(btrim(coalesce(p_role, '')), '')::club_role
                      )
   where ci.code = upper(btrim(coalesce(p_code, '')))
     and ci.claimed_at is null
     and ci.revoked_at is null
     and (ci.expires_at is null or ci.expires_at > now())
  returning * into v;

  if not found then
    raise exception 'Este convite não é válido.' using errcode = 'P0006';
  end if;

  if v.kind = 'founder' then
    -- A escrita acima já aconteceu, mas a exceção desfaz a transação inteira:
    -- o convite volta a estar livre.
    if v.role is null then
      raise exception 'Escolha o cargo que você ocupa no clube.'
        using errcode = '22023';
    end if;
    -- O clube ainda não existe: quem o cria é `register_club`, na etapa
    -- seguinte, achando este convite pelo `claimed_by`.
    return jsonb_build_object('kind', 'founder', 'role', v.role, 'club_id', null);
  end if;

  if v.club_id is null then
    raise exception 'Este convite não é válido.' using errcode = 'P0006';
  end if;

  if exists (select 1 from club_access ca
              where ca.club_id = v.club_id and ca.role = v.role) then
    raise exception 'Este cargo já está ocupado no clube.'
      using errcode = 'P0006';
  end if;

  -- **Sem `on conflict`, e isso é mudança de comportamento em relação à
  -- `0013`.** Lá o associado era reutilizado quando os nomes batiam, "o clube
  -- pequeno em que uma pessoa acumula os dois cargos". Essa hipótese deixou de
  -- ser possível: os dois cargos exigem duas contas, e duas contas exigem dois
  -- números de WhatsApp distintos — logo, são duas pessoas. Nome completo igual
  -- passa a ser coincidência ou erro de digitação, e reutilizar a linha
  -- creditaria a participação de uma pessoa à outra, em silêncio. A violação
  -- sobe como `23505`, que o aplicativo traduz pedindo a conferência do nome.
  insert into member (club_id, first_name, last_name)
  values (v.club_id, v.first_name, v.last_name)
  returning id into v_member;

  -- O gatilho `club_access_registers_term` da `0002` cria o mandato do ano
  -- neste `insert` — é ele que tira o dirigente do ranking. Nada a fazer aqui.
  insert into club_access (club_id, role, member_id, auth_user_id, created_by)
  values (v.club_id, v.role, v_member, v_user, v_user);

  if v.role = 'president' then
    update club
       set president_name = v.first_name || ' ' || v.last_name,
           president_whatsapp = v.whatsapp
     where id = v.club_id;
  else
    update club
       set secretary_name = v.first_name || ' ' || v.last_name,
           secretary_whatsapp = v.whatsapp
     where id = v.club_id;
  end if;

  return jsonb_build_object('kind', 'partner', 'role', v.role, 'club_id', v.club_id);
end;
$$;

revoke execute on function accept_invite(text, text, text, text, text)
  from public, anon;
grant execute on function accept_invite(text, text, text, text, text)
  to authenticated;

-- ── Cadastro do clube ───────────────────────────────────────────────────────
--
-- As assinaturas anteriores são removidas: mantê-las faria o PostgREST escolher
-- pela contagem de parâmetros, e um cadastro pelo caminho antigo passaria
-- despercebido. São três — a `0007`/`0011`, a `0012` e a `0013` — porque nem
-- todas chegaram a ser aplicadas em todo ambiente, e `drop ... if exists` é
-- barato.
drop function if exists register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, uuid
);
drop function if exists register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text
);
drop function if exists register_club(
  text, text, text, text, text, text, text,
  text, text, text, text, text, text, text, text, text, text, text
);

-- Sem chamador: era usada só pela `register_club` da `0013`, e o cadastro não
-- cria mais conta nenhuma. Uma função que escreve em `auth.users` não fica no
-- esquema "por via das dúvidas".
drop function if exists create_login(text, text);

-- Agora só dados do clube: **quem é o fundador vem do convite**, não do
-- formulário. Ele já criou a conta e já se identificou no aceite.
create or replace function register_club(
  p_name     text,
  p_city     text,
  p_state    text,
  p_division text,
  p_district text,
  p_cnpj     text,
  p_address  text,
  p_slug     text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user         uuid := auth.uid();
  v_invite       club_invite;
  v_club         club;
  v_member       uuid;
  v_partner_role club_role;
  v_partner      club_invite;
begin
  if v_user is null then
    raise exception 'Entre no sistema antes de cadastrar o clube.'
      using errcode = '42501';
  end if;

  if exists (select 1 from club_access ca where ca.auth_user_id = v_user) then
    raise exception 'Esta conta já tem acesso a um clube.'
      using errcode = 'P0004';
  end if;

  -- `for update` trava a linha contra uma segunda chamada simultânea. A linha
  -- é única por construção: o item que barra o segundo convite em
  -- `accept_invite` é o que garante isso.
  select * into v_invite
    from club_invite ci
   where ci.kind = 'founder'
     and ci.claimed_by = v_user
     and ci.club_id is null
     and ci.revoked_at is null
   for update;

  if not found then
    raise exception 'Esta conta não tem um convite para cadastrar clube.'
      using errcode = 'P0006';
  end if;

  -- O par de colunas do **outro** cargo nasce como string vazia e é preenchido
  -- quando o convite `partner` for aceito. As quatro são `not null` na `0001`,
  -- mas sem `check` de comprimento — ao contrário de `club.name` e de
  -- `member.first_name`/`last_name`, que exigem conteúdo.
  insert into club (
    name, city, state, division, district, cnpj, address,
    president_name, president_whatsapp,
    secretary_name, secretary_whatsapp, slug
  ) values (
    p_name, p_city, p_state, p_division, p_district, p_cnpj, p_address,
    case when v_invite.role = 'president'
         then v_invite.first_name || ' ' || v_invite.last_name else '' end,
    case when v_invite.role = 'president' then v_invite.whatsapp else '' end,
    case when v_invite.role = 'secretary'
         then v_invite.first_name || ' ' || v_invite.last_name else '' end,
    case when v_invite.role = 'secretary' then v_invite.whatsapp else '' end,
    p_slug
  )
  returning * into v_club;

  insert into member (club_id, first_name, last_name)
  values (v_club.id, v_invite.first_name, v_invite.last_name)
  returning id into v_member;

  -- Dispara `club_access_registers_term`: o mandato do ano em andamento sai
  -- daqui, e é ele que tira o fundador do ranking.
  insert into club_access (club_id, role, member_id, auth_user_id, created_by)
  values (v_club.id, v_invite.role, v_member, v_user, v_user);

  -- O carimbo que impede o mesmo convite de fundar um segundo clube.
  update club_invite ci set club_id = v_club.id where ci.code = v_invite.code;

  v_partner_role := case when v_invite.role = 'president'
                         then 'secretary' else 'president' end;

  insert into club_invite (code, kind, role, club_id, created_by, expires_at)
  values (new_invite_code(), 'partner', v_partner_role, v_club.id, v_user,
          now() + interval '7 days')
  returning * into v_partner;

  return jsonb_build_object(
    'club', to_jsonb(v_club),
    'partner_invite', to_jsonb(v_partner)
  );
end;
$$;

revoke execute on function register_club(
  text, text, text, text, text, text, text, text
) from public, anon;
grant execute on function register_club(
  text, text, text, text, text, text, text, text
) to authenticated;

-- ── O convite do outro dirigente, na tela de acessos ────────────────────────

-- O pendente do clube de quem chama, ou `null`. Vencido continua vindo: é o
-- que permite à tela dizer "o convite venceu, emita outro" em vez de "ninguém
-- foi convidado ainda", que seria falso.
create or replace function club_partner_invite()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_club uuid;
  v      club_invite;
begin
  select ca.club_id into v_club
    from club_access ca where ca.auth_user_id = auth.uid();

  if v_club is null then
    return null;
  end if;

  select * into v
    from club_invite ci
   where ci.club_id = v_club and ci.kind = 'partner'
     and ci.claimed_at is null and ci.revoked_at is null;

  if not found then
    return null;
  end if;

  return to_jsonb(v);
end;
$$;

revoke execute on function club_partner_invite() from public, anon;
grant execute on function club_partner_invite() to authenticated;

-- Emite o convite do cargo oposto ao de quem chama, revogando o pendente que
-- houver. É a substituição do "conceder acesso" que criava a conta na hora com
-- o número do secretário como senha.
create or replace function issue_partner_invite()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_club uuid;
  v_mine club_role;
  v_role club_role;
  v      club_invite;
begin
  select ca.club_id, ca.role into v_club, v_mine
    from club_access ca where ca.auth_user_id = v_user;

  if v_club is null then
    raise exception 'Só quem tem acesso a um clube pode convidar.'
      using errcode = '42501';
  end if;

  v_role := case when v_mine = 'president' then 'secretary' else 'president' end;

  -- **Avisar antes de a pessoa gastar esforço.** O limite de dois acessos já
  -- existe desde a `0001`, como `unique (club_id, role)`; sem esta verificação
  -- a violação só apareceria no `insert` final, depois de o convidado já ter
  -- criado a conta.
  if exists (select 1 from club_access ca
              where ca.club_id = v_club and ca.role = v_role) then
    raise exception 'O outro cargo do clube já está ocupado.'
      using errcode = '42501';
  end if;

  update club_invite ci set revoked_at = now()
   where ci.club_id = v_club and ci.kind = 'partner'
     and ci.claimed_at is null and ci.revoked_at is null;

  insert into club_invite (code, kind, role, club_id, created_by, expires_at)
  values (new_invite_code(), 'partner', v_role, v_club, v_user,
          now() + interval '7 days')
  returning * into v;

  return to_jsonb(v);
end;
$$;

revoke execute on function issue_partner_invite() from public, anon;
grant execute on function issue_partner_invite() to authenticated;

create or replace function revoke_partner_invite()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_club uuid;
begin
  select ca.club_id into v_club
    from club_access ca where ca.auth_user_id = auth.uid();

  if v_club is null then
    raise exception 'Só quem tem acesso a um clube pode cancelar o convite.'
      using errcode = '42501';
  end if;

  update club_invite ci set revoked_at = now()
   where ci.club_id = v_club and ci.kind = 'partner'
     and ci.claimed_at is null and ci.revoked_at is null;
end;
$$;

revoke execute on function revoke_partner_invite() from public, anon;
grant execute on function revoke_partner_invite() to authenticated;

notify pgrst, 'reload schema';
