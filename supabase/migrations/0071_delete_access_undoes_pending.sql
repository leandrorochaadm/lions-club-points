-- ============================================================================
-- 0071 — Own access deletion undoes the pending attendances
--
-- **What this migration is for.** Deleting the own access now removes the
-- member's pending attendances before the account. The account can be deleted
-- even when it marked attendances: the others stay, without the author.
--
-- No new function is open to `anon`: there is no public exception.
-- ============================================================================

-- REQ-033: the approved attendance stays without the author when the account is
-- deleted.
alter table attendance drop constraint if exists attendance_created_by_fkey;
alter table attendance add constraint attendance_created_by_fkey
  foreign key (created_by) references auth.users(id) on delete set null;

-- The `set null` above is an `UPDATE` that does not change what the attendance
-- is worth. Without this split, an approved attendance of a closed year would
-- block the account deletion with `P0002`. An update that changes only
-- `created_by` is ignored; any other change stays locked.
create or replace trigger attendance_year_open
  before insert or delete on attendance
  for each row execute function assert_year_open();

create or replace trigger attendance_year_open_on_update
  before update on attendance
  for each row
  when ((to_jsonb(old) - 'created_by') is distinct from (to_jsonb(new) - 'created_by'))
  execute function assert_year_open();

create or replace trigger attendance_club_active
  before insert or delete on attendance
  for each row execute function assert_club_active();

create or replace trigger attendance_club_active_on_update
  before update on attendance
  for each row
  when ((to_jsonb(old) - 'created_by') is distinct from (to_jsonb(new) - 'created_by'))
  execute function assert_club_active();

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
  c_pending   constant text := 'pending';
  v_access    member_access%rowtype;
begin
  -- The row lock queues this behind a redemption of a new link or a removal by
  -- the board.
  select * into v_access from member_access a where a.auth_user_id = auth.uid() for update;
  if not found then
    return c_no_access;
  end if;

  delete from attendance t where t.member_id = v_access.member_id and t.status = c_pending; -- REQ-033

  -- Only the caller's own account. The cascade removes `member_access`, the
  -- identities and the sessions; the foreign key clears `attendance.created_by`.
  delete from auth.users u where u.id = v_access.auth_user_id;

  return c_deleted;
end;
$$;

revoke execute on function delete_my_member_access() from public, anon, authenticated;
grant execute on function delete_my_member_access() to authenticated;

notify pgrst, 'reload schema';
