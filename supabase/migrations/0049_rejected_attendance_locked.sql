-- ============================================================================
-- 0049 — A rejected attendance stays rejected
--
-- **What this migration is for.** A member whose attendance on the activity day
-- was rejected cannot mark that day again and gets a named answer. Nothing is
-- saved or changed.
-- ============================================================================

-- REQ-022
-- REQ-019: the attendance opens on the activity day
-- REQ-020: and closes after the deadline
-- REQ-021: one attendance for each day of the activity
-- REQ-024: mirror of MarkAttendance
-- REQ-025: a rejected day stays rejected
create or replace function mark_my_attendance(p_activity_id uuid, p_day date)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  -- Mirror of `AttendanceMarkError.notActivityDay`.
  c_not_activity_day constant text := 'not_activity_day';
  -- Mirror of `AttendanceMarkError.notOpenYet`.
  c_not_open_yet constant text := 'not_open_yet';
  -- Mirror of `AttendanceMarkError.deadlinePassed`.
  c_deadline_passed constant text := 'deadline_passed';
  -- Mirror of `AttendanceMarkError.alreadyMarked`.
  c_already_marked constant text := 'already_marked';
  -- Mirror of `AttendanceMarkError.rejected`.
  c_rejected constant text := 'rejected';

  v_member_id     uuid;
  v_club_id       uuid;
  v_activity_date date;
  v_end_date      date;
begin
  select ma.member_id, ma.club_id into v_member_id, v_club_id
    from member_access ma
   where ma.auth_user_id = auth.uid();

  select a.date, a.end_date into v_activity_date, v_end_date
    from activity a
   where a.id = p_activity_id and a.club_id = v_club_id;

  -- Same answer for a missing activity, another club's one and no member access:
  -- it does not reveal that the activity exists.
  if v_member_id is null or v_activity_date is null then
    return 'activity_not_found';
  end if;

  -- REQ-021: mirror of the Activity.days check in MarkAttendance
  if coalesce(p_day, v_activity_date) not between v_activity_date and v_end_date then
    return c_not_activity_day;
  end if;

  -- REQ-019: mirror of Activity.isSelfCheckInOpenOn
  -- REQ-021: each day opens on its own date
  if coalesce(p_day, v_activity_date) > club_today(v_club_id) then
    return c_not_open_yet;
  end if;

  -- REQ-020: mirror of Activity.isSelfCheckInDeadlinePassedOn
  -- REQ-021: all days close together, counted from the end date
  if club_today(v_club_id) > self_check_in_deadline(v_end_date) then
    return c_deadline_passed;
  end if;

  -- REQ-025: mirror of the rejected status check in MarkAttendance
  if exists (
    select 1 from attendance
     where activity_id = p_activity_id
       and member_id = v_member_id
       and day = coalesce(p_day, v_activity_date)
       and status = 'rejected'
  ) then
    return c_rejected;
  end if;

  insert into attendance (club_id, activity_id, member_id, day, status, created_by)
  values (v_club_id, p_activity_id, v_member_id, p_day, 'pending', auth.uid())
  on conflict on constraint attendance_activity_member_day_key do nothing;

  -- REQ-024: any other status counts; the insert itself also covers two requests at once
  if not found then
    return c_already_marked;
  end if;

  return 'marked';
end;
$$;

notify pgrst, 'reload schema';
