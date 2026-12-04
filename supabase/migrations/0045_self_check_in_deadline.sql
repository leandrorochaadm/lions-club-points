-- ============================================================================
-- 0045 — Self check-in deadline
--
-- **What this migration is for.** The member can only mark their own attendance
-- until the end of the 30th day after the activity end date, counted on the club
-- clock. After that the activity leaves the member list. The board may still
-- register attendances.
-- ============================================================================

-- REQ-020: mirror of Activity.selfCheckInDeadline
create or replace function self_check_in_deadline(p_end_date date)
returns date
language sql
immutable
set search_path = public
as $$
  -- 30 mirrors `Activity.selfCheckInWindowDays`.
  select p_end_date + 30;
$$;

-- No `grant`: only the `security definer` functions below call it.
revoke execute on function self_check_in_deadline(date) from public, anon, authenticated;

-- REQ-022
-- REQ-019: the attendance opens on the activity day
-- REQ-020: and closes after the deadline
create or replace function mark_my_attendance(p_activity_id uuid, p_day date)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  -- Mirror of `AttendanceMarkError.notOpenYet`.
  c_not_open_yet constant text := 'not_open_yet';
  -- Mirror of `AttendanceMarkError.deadlinePassed`.
  c_deadline_passed constant text := 'deadline_passed';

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

  -- REQ-019: mirror of Activity.isSelfCheckInOpenOn
  if coalesce(p_day, v_activity_date) > club_today(v_club_id) then
    return c_not_open_yet;
  end if;

  -- REQ-020: mirror of Activity.isSelfCheckInDeadlinePassedOn
  if club_today(v_club_id) > self_check_in_deadline(v_end_date) then
    return c_deadline_passed;
  end if;

  insert into attendance (club_id, activity_id, member_id, day, status, created_by)
  values (v_club_id, p_activity_id, v_member_id, p_day, 'pending', auth.uid());

  return 'marked';
end;
$$;

-- REQ-018
-- REQ-022: each activity brings the attendances of the signed-in member
-- REQ-019: only activities whose start date has come on the club clock
-- REQ-020: and whose deadline has not passed
create or replace function member_activities()
returns table (
  id          uuid,
  name        text,
  type_name   text,
  date        date,
  end_date    date,
  points      int,
  canceled_at timestamptz,
  attendances jsonb
)
language sql
stable
security definer
set search_path = public
as $$
  select a.id, a.name::text, t.name::text, a.date, a.end_date, a.points::int, a.canceled_at,
         (select coalesce(
                   jsonb_agg(
                     jsonb_build_object('id', at.id, 'activity_id', at.activity_id, 'member_id', at.member_id,
                                        'day', at.day, 'status', at.status)
                     order by at.day),
                   '[]'::jsonb)
            from attendance at
           where at.activity_id = a.id
             and at.member_id = ma.member_id)
    from activity a
    join activity_type t on t.id = a.activity_type_id
    join member_access ma on ma.club_id = a.club_id and ma.auth_user_id = auth.uid()
   -- REQ-019
   where a.date <= club_today(a.club_id)
     -- REQ-020
     and club_today(a.club_id) <= self_check_in_deadline(a.end_date)
   order by a.date desc, a.created_at desc;
$$;

notify pgrst, 'reload schema';
