-- ============================================================================
-- 0016 — "Esta conta pode cadastrar clube?"
--
-- **O que esta migration conserta.** Desde a `0014`, fundar um clube exige um
-- convite de fundador reivindicado: `register_club` procura a linha por
-- `claimed_by = auth.uid()` e recusa com `P0006` quando não acha. A regra
-- valia — e o aplicativo não tinha como consultá-la. O resultado é que a
-- interface **oferecia** o caminho a quem não podia segui-lo: o botão
-- "Cadastrar meu clube" da tela de conta sem clube, e o endereço
-- `/cadastrar-clube` digitado à mão. A pessoa preenchia sete campos para só
-- então tomar a recusa.
--
-- O caso não é hipotético. Quem abre um convite `partner`, cria a conta e tem
-- o `accept_invite` recusado logo depois — a violação `23505` do `insert into
-- member`, quando o nome completo colide — fica com conta em pé, sem
-- `club_access`, e é exatamente essa a pessoa que a tela mandava fundar um
-- clube.
--
-- **Por que uma função, e não uma política de leitura em `club_invite`.** A
-- tabela tem RLS ligada e nenhuma política, por decisão da `0014`: ninguém a
-- lê direto. Abrir uma política exporia linha inteira — código, quem emitiu,
-- anotação, dados de quem aceitou — para responder uma pergunta de sim ou
-- não. É a mesma escolha já feita em `invite_preview` e `club_partner_invite`.
--
-- **Devolve só `pending`.** O cargo já está na linha do convite e
-- `register_club` o lê de lá; nenhuma tela o exibe. Devolvê-lo aqui seria dado
-- sem consumidor, e dado sem consumidor é o que se preenche errado sem
-- ninguém notar.
--
-- **Não decide nada — informa.** Quem recusa o cadastro continua sendo
-- `register_club`, e é ela que vale. Esta função existe para o aplicativo
-- parar de convidar quem não pode entrar; se ela mentisse, o cadastro ainda
-- seria recusado na hora certa.
-- ============================================================================

create or replace function my_founder_invite()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_pending boolean;
begin
  -- Sem sessão não há convite a reivindicar. Responder `false` em vez de
  -- levantar exceção mantém a promessa de `invite_preview`: a tela sempre tem
  -- o que dizer.
  if auth.uid() is null then
    return jsonb_build_object('pending', false);
  end if;

  -- As três condições são as **mesmas** de `register_club`, e é obrigatório
  -- que sejam: uma resposta `true` aqui e uma recusa lá deixaria a pessoa
  -- diante de um formulário que nunca envia.
  --
  --   kind = 'founder'   — convite de parceiro dá acesso a clube que já
  --                        existe; não funda nada.
  --   club_id is null    — o carimbo que `register_club` grava no fim. Com ele
  --                        preenchido, este convite já fundou o seu clube.
  --   revoked_at is null — revogado não vale mais.
  --
  -- `claimed_at` não entra: `claimed_by` só é gravado junto com ele, no mesmo
  -- `update` de `accept_invite`.
  select exists (
    select 1
      from club_invite ci
     where ci.kind = 'founder'
       and ci.claimed_by = auth.uid()
       and ci.club_id is null
       and ci.revoked_at is null
  ) into v_pending;

  return jsonb_build_object('pending', v_pending);
end;
$$;

-- Só quem tem sessão. Ao contrário de `invite_preview`, esta não precisa ser
-- alcançável por `anon`: ela responde sobre a conta em uso, e sem conta não há
-- o que responder.
revoke execute on function my_founder_invite() from public, anon;
grant execute on function my_founder_invite() to authenticated;

notify pgrst, 'reload schema';
