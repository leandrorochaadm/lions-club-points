-- ============================================================================
-- 0047 — Undo a pending attendance
--
-- **What this migration is for.** The member who marked an attendance by
-- mistake deletes it while it is still pending. Once approved, refused or
-- canceled, it stays.
-- ============================================================================

-- REQ-023: mirror of Attendance.canBeUndone
create or replace function undo_my_attendance(p_attendance_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  -- Mirror of `AttendanceUndoError.notPending`.
  c_not_pending constant text := 'not_pending';

  v_member_id uuid;
  v_club_id   uuid;
begin
  select ma.member_id, ma.club_id into v_member_id, v_club_id
    from member_access ma
   where ma.auth_user_id = auth.uid();

  -- The status condition lives in the delete itself: an approval that happens
  -- at the same time wins and nothing is deleted.
  delete from attendance
   where id = p_attendance_id
     and member_id = v_member_id
     and club_id = v_club_id
     and status = 'pending';

  if found then
    return 'undone';
  end if;

  -- Same answer for a missing attendance, someone else's one and one that is no
  -- longer pending: it does not reveal that the attendance exists.
  return c_not_pending;
end;
$$;

revoke execute on function undo_my_attendance(uuid) from public, anon, authenticated;
grant execute on function undo_my_attendance(uuid) to authenticated;

notify pgrst, 'reload schema';
