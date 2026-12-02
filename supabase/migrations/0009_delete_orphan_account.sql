-- ============================================================================
-- 0009 — Apagar a conta que o Google criou sem querer
--
-- **O beco sem saída que esta função fecha.** `signInWithOAuth` não sabe
-- "entrar sem criar": quando o Gmail não corresponde a conta nenhuma, o GoTrue
-- cria uma conta nova. Quem toca em "Entrar com o Google" antes de ligar o
-- Google ao acesso do clube ganha, então, uma conta órfã — sem `club_access`.
--
-- O problema não é a conta em si: é que ela passa a ser **dona da identidade
-- Google daquele Gmail**. Depois, quando a pessoa faz a coisa certa (entra com
-- o WhatsApp e escolhe "Usar a minha conta Google"), o `linkIdentity` é
-- recusado — a identidade já pertence à órfã que ela mesma criou. Ela não entra
-- pelo Google e não consegue ligar o Google. Sem esta função, só um
-- administrador com acesso ao painel do Supabase destrava.
--
-- **Por que apagar é seguro.** A função só alcança a conta de quem chama
-- (`auth.uid()`), e só quando ela não tem vínculo com clube nenhum. Uma conta
-- sem `club_access` não é dona de dado algum no esquema: presenças, atividades
-- e lançamentos pertencem ao clube, e o histórico de quem lançou está no
-- `audit_log`, que não referencia `auth.users`. Não há o que preservar.
--
-- **Por que no banco.** Apagar conta exige privilégio administrativo, que o
-- aplicativo não tem — a chave publicável é pública. `security definer` roda
-- como dono e alcança `auth.users`, no mesmo lugar versionado do resto.
-- ============================================================================

create or replace function delete_orphan_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  -- A trava que torna a função inofensiva. Sem ela, qualquer conta autenticada
  -- poderia apagar a si mesma — inclusive a do presidente, levando junto o
  -- acesso do clube por engano.
  if exists (
    select 1 from club_access where auth_user_id = auth.uid()
  ) then
    raise exception 'Esta conta está ligada a um clube e não pode ser apagada aqui.'
      using errcode = '42501';
  end if;

  delete from auth.users where id = auth.uid();
end;
$$;

grant execute on function delete_orphan_account() to authenticated;

notify pgrst, 'reload schema';
