-- ============================================================================
-- 0032 — Access link preview
--
-- **What this migration is for.** Whoever opens an access link is only asked
-- for WhatsApp and password while the link is active. `access_link_preview`
-- answers the status of the link of a token.
--
-- Public exception: `anon` needs it because whoever opens the link has no
-- account yet. It requires the 256-bit token that only the board handed out,
-- returns only the status (no name, club nor WhatsApp), lists nothing and
-- writes nothing.
-- ============================================================================

-- REQ-017
create or replace function access_link_preview(p_token text)
returns text
language plpgsql
stable
security definer
set search_path = public, extensions
as $$
declare
  c_active         constant text := 'active';
  c_used           constant text := 'used';
  c_expired        constant text := 'expired';
  c_revoked        constant text := 'revoked';
  c_hash_algorithm constant text := 'sha256';
  -- REQ-048. Mirror of `AccessLink.validity` (Dart).
  c_link_validity  constant interval := interval '24 hours';
  v_link access_link%rowtype;
begin
  if p_token is null then
    return null;
  end if;

  select * into v_link
    from access_link l
   where l.token_hash = encode(extensions.digest(p_token, c_hash_algorithm), 'hex');

  if not found then
    return null;
  end if;

  -- Mirror of `AccessLink.statusAt` (Dart), in the same order.
  if v_link.used_at is not null then
    return c_used;
  end if;
  if v_link.revoked_at is not null then
    return c_revoked;
  end if;
  if now() >= v_link.created_at + c_link_validity then
    return c_expired;
  end if;
  return c_active;
end;
$$;

revoke execute on function access_link_preview(text) from public;
grant execute on function access_link_preview(text) to anon, authenticated;

notify pgrst, 'reload schema';
