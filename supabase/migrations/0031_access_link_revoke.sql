-- ============================================================================
-- 0031 — Access link revocation
--
-- **What this migration is for.** The board cancels an access link of its own
-- club while the link is still active (not used, canceled or expired).
--
-- No function here is open to `anon`: there is no public exception.
-- ============================================================================

-- REQ-049
create or replace function revoke_access_link(p_link_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
declare
  c_revoked       constant text := 'revoked';
  c_not_active    constant text := 'not_active';
  -- REQ-048. Mirror of `AccessLink.validity` (Dart): the database is the guard.
  c_link_validity constant interval := interval '24 hours';
  v_link          access_link%rowtype;
begin
  -- The row lock makes a cancellation and a redemption of the same link wait for
  -- each other.
  select * into v_link from access_link l where l.id = p_link_id for update;

  -- Does not reveal whether a link of another club exists.
  if not found or v_link.club_id is distinct from current_club_id() then
    raise exception 'Este link não é do seu clube.' using errcode = '42501';
  end if;

  -- REQ-049: only an active link is canceled.
  if v_link.used_at is not null or v_link.revoked_at is not null
     or now() >= v_link.created_at + c_link_validity then
    return c_not_active;
  end if;

  update access_link set revoked_at = now() where id = v_link.id;

  return c_revoked;
end;
$$;

revoke execute on function revoke_access_link(uuid) from public, anon, authenticated;
grant execute on function revoke_access_link(uuid) to authenticated;

notify pgrst, 'reload schema';
