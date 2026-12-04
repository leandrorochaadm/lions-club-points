-- ============================================================================
-- 0046 — Attendance per activity day
--
-- **What this migration is for.** An activity may last several days, and the
-- member marks one attendance for each of them. Uniqueness moves from the
-- activity to the activity day, and no attendance may fall outside the
-- activity days. All days open on their own date and close together, after the
-- deadline counted from the end date.
-- ============================================================================

-- REQ-021: drops the unique constraint on (activity_id, member_id), found by its columns
do $$
declare
  v_name text;
begin
  for v_name in
    select c.conname
      from pg_constraint c
     where c.conrelid = 'attendance'::regclass
       and c.contype = 'u'
       and (select array_agg(a.attname::text order by a.attname::text)
              from pg_attribute a
             where a.attrelid = c.conrelid and a.attnum = any (c.conkey)) = array['activity_id', 'member_id']
  loop
    execute format('alter table attendance drop constraint %I', v_name);
  end loop;
end
$$;

-- REQ-021
alter table attendance drop constraint if exists attendance_activity_member_day_key;
alter table attendance
  add constraint attendance_activity_member_day_key unique (activity_id, member_id, day);

-- REQ-021: mirror of Activity.days
create or replace function attendance_within_activity_days()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if not exists (select 1 from activity a
                  where a.id = new.activity_id and new.day between a.date and a.end_date) then
    raise exception 'attendance day % is not a day of the activity', new.day using errcode = '23514';
  end if;
  return new;
end;
$$;

-- The name matters: `before` triggers of the same event run in alphabetical
-- order, so this one runs after `attendance_default_day` and sees the day filled.
create or replace trigger attendance_within_activity_days
  before insert or update of day, activity_id on attendance
  for each row execute function attendance_within_activity_days();

-- REQ-022
-- REQ-019: the attendance opens on the activity day
-- REQ-020: and closes after the deadline
-- REQ-021: one attendance for each day of the activity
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

  insert into attendance (club_id, activity_id, member_id, day, status, created_by)
  values (v_club_id, p_activity_id, v_member_id, p_day, 'pending', auth.uid());

  return 'marked';
end;
$$;

notify pgrst, 'reload schema';
