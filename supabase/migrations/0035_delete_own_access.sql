-- ============================================================================
-- 0035 — Own access deletion
--
-- **What this migration is for.** The signed-in member deletes their own access
-- (WhatsApp and password). The member, the attendances and the ranking stay.
--
-- No function here is open to `anon`: there is no public exception.
-- ============================================================================

-- REQ-033
create or replace function delete_my_member_access()
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  c_deleted   constant text := 'deleted';
  c_no_access constant text := 'no_access';
  v_access    member_access%rowtype;
begin
  -- The row lock queues this behind a redemption of a new link or a removal by
  -- the board.
  select * into v_access from member_access a where a.auth_user_id = auth.uid() for update;
  if not found then
    return c_no_access;
  end if;

  -- Only the caller's own account. The cascade removes `member_access`, the
  -- identities and the sessions.
  delete from auth.users u where u.id = v_access.auth_user_id;

  return c_deleted;
end;
$$;

revoke execute on function delete_my_member_access() from public, anon, authenticated;
grant execute on function delete_my_member_access() to authenticated;

notify pgrst, 'reload schema';
