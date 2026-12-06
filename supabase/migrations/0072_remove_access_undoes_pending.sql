-- ============================================================================
-- 0072 — Access removal undoes the pending attendances
--
-- **What this migration is for.** When the board removes an access, the pending
-- attendances marked with it are removed before the account. The others stay,
-- without the author.
--
-- No new function is open to `anon`: there is no public exception.
-- ============================================================================

-- REQ-050
create or replace function remove_member_access(p_link_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  c_removed   constant text := 'removed';
  c_no_access constant text := 'no_access';
  c_pending   constant text := 'pending';
  v_link      access_link%rowtype;
  v_access    member_access%rowtype;
  v_last_used uuid;
begin
  -- The row lock makes a removal wait for a redemption or a cancellation of the
  -- same link.
  select * into v_link from access_link l where l.id = p_link_id for update;

  -- Does not reveal whether a link of another club exists.
  if not found or v_link.club_id is distinct from current_club_id() then
    raise exception 'Este link não é do seu clube.' using errcode = '42501';
  end if;

  select * into v_access from member_access a where a.member_id = v_link.member_id for update;
  if not found or v_link.used_at is null then
    return c_no_access;
  end if;

  -- Read after the access is locked, so a newer redemption is already visible.
  select l.id into v_last_used
    from access_link l
   where l.member_id = v_link.member_id and l.used_at is not null
   order by l.used_at desc, l.id desc
   limit 1;
  if v_last_used is distinct from v_link.id then
    return c_no_access;
  end if;

  -- Locks the account, so a marking in progress either finishes first (and is
  -- caught by the delete below) or waits and fails because the account is gone.
  -- Without the lock, a pending attendance marked in between would be left
  -- without an author by the `set null`.
  perform 1 from auth.users u where u.id = v_access.auth_user_id for update;

  delete from attendance t where t.created_by = v_access.auth_user_id and t.status = c_pending; -- REQ-050

  -- The cascade removes `member_access`, the identities and the sessions; the
  -- foreign key clears `attendance.created_by` on the ones that stay.
  delete from auth.users u where u.id = v_access.auth_user_id;

  return c_removed;
end;
$$;

revoke execute on function remove_member_access(uuid) from public, anon, authenticated;
grant execute on function remove_member_access(uuid) to authenticated;

notify pgrst, 'reload schema';
