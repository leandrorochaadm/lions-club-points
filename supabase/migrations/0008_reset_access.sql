-- ============================================================================
-- 0008 — Devolver o acesso a quem perdeu a senha
--
-- Requisito: "o secretário esqueceu a senha; o presidente redefine o acesso
-- dele, e ele volta a entrar no mesmo dia, sem acionar o administrador da
-- plataforma".
--
-- Também cobre quem escolheu entrar pelo Google e perdeu a conta do Google:
-- nesse caso a senha foi trocada por uma aleatória que ninguém conhece, de
-- propósito, e este é o caminho de volta.
--
-- **Por que no banco, e não por função de borda.** Redefinir a senha de outra
-- pessoa exige privilégio administrativo, que o aplicativo não tem — a chave
-- publicável é pública. Uma função `security definer` roda como dono e alcança
-- `auth.users`, o que dispensa `service_role` e mantém tudo num lugar só,
-- versionado com o resto do esquema.
--
-- A senha volta a ser **o próprio login** — o WhatsApp da pessoa — e a conta é
-- remarcada como senha inicial, o que obriga a trocá-la já na entrada. Assim o
-- presidente não precisa comunicar nada: o número ela já sabe.
-- ============================================================================

create or replace function reset_club_access(p_role club_role)
returns text
language plpgsql
security definer
-- `extensions` entra no caminho porque a `pgcrypto` mora lá no Supabase, e é
-- dela que vêm `crypt` e `gen_salt`. Com `search_path` só em `public`, a função
-- falha com "gen_salt(unknown) does not exist" — e falha **antes** de escrever,
-- o que ao menos não deixa a conta pela metade.
set search_path = public, extensions
as $$
declare
  v_caller_club uuid := current_club_id();
  v_target      uuid;
  v_email       text;
  v_login       text;
begin
  -- Só quem tem acesso ao clube redefine acesso daquele clube. Sem isto, a
  -- função seria uma porta lateral para qualquer conta autenticada assumir o
  -- acesso de qualquer clube — contornando toda a RLS.
  if v_caller_club is null then
    raise exception 'Você não tem acesso a nenhum clube.' using errcode = '42501';
  end if;

  select ca.auth_user_id into v_target
    from club_access ca
   where ca.club_id = v_caller_club
     and ca.role = p_role;

  if v_target is null then
    raise exception 'Ninguém ocupa esse cargo neste clube.' using errcode = 'P0001';
  end if;

  select u.email into v_email from auth.users u where u.id = v_target;
  v_login := split_part(v_email, '@', 1);

  update auth.users
     set encrypted_password = extensions.crypt(
           v_login,
           extensions.gen_salt('bf')
         ),
         -- Remarcada como inicial: a pessoa entra com o número e o sistema
         -- exige que ela escolha uma senha na hora.
         raw_user_meta_data =
           coalesce(raw_user_meta_data, '{}'::jsonb)
           || jsonb_build_object('senha_inicial', true),
         updated_at = now()
   where id = v_target;

  -- A redefinição fica registrada: `club_access` tem gatilho de auditoria, e
  -- é por ele que o clube consegue responder quem devolveu o acesso e quando.
  update club_access
     set created_by = auth.uid()
   where club_id = v_caller_club
     and role = p_role;

  return v_login;
end;
$$;

grant execute on function reset_club_access(club_role) to authenticated;
