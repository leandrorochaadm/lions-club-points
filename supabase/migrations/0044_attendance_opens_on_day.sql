-- ============================================================================
-- 0044 — Attendance opens on the activity day
--
-- **What this migration is for.** The member can only mark their own attendance
-- from the activity day on, counted on the club clock. The member list only
-- brings activities whose start date has come, and the own access brings the
-- club time zone so the app can compute the club day.
-- ============================================================================

-- REQ-073 / REQ-019: the day shown by the club clock at `p_at`
create or replace function club_today(p_club_id uuid, p_at timestamptz default now())
returns date
language sql
stable
set search_path = public
as $$
  select (p_at at time zone c.time_zone)::date from club c where c.id = p_club_id;
$$;

-- No `grant`: only the `security definer` functions below call it.
revoke execute on function club_today(uuid, timestamptz) from public, anon, authenticated;

-- REQ-022
-- REQ-019: the attendance opens on the activity day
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

  v_member_id     uuid;
  v_club_id       uuid;
  v_activity_date date;
begin
  select ma.member_id, ma.club_id into v_member_id, v_club_id
    from member_access ma
   where ma.auth_user_id = auth.uid();

  select a.date into v_activity_date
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

  insert into attendance (club_id, activity_id, member_id, day, status, created_by)
  values (v_club_id, p_activity_id, v_member_id, p_day, 'pending', auth.uid());

  return 'marked';
end;
$$;

-- REQ-018
-- REQ-022: each activity brings the attendances of the signed-in member
-- REQ-019: only activities whose start date has come on the club clock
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
   order by a.date desc, a.created_at desc;
$$;

-- The return type changes: `create or replace` cannot do it.
drop function if exists my_member_access();

-- REQ-001
-- REQ-019: brings the club clock
create function my_member_access()
returns table (
  id          uuid,
  club_id     uuid,
  club_name   text,
  club_slug   text,
  member_id   uuid,
  member_name text,
  whatsapp    text,
  created_at  timestamptz,
  club_time_zone text
)
language sql
stable
security definer
set search_path = public
as $$
  select a.id, a.club_id, c.name::text, c.slug::text, a.member_id,
         (m.first_name || ' ' || m.last_name)::text, a.whatsapp, a.created_at,
         c.time_zone::text
    from member_access a
    join member m on m.id = a.member_id
    join club c on c.id = a.club_id
   where a.auth_user_id = auth.uid();
$$;

-- Supabase grants `execute` to `anon` by name: revoking from `public` is not enough.
revoke execute on function my_member_access() from public, anon, authenticated;
grant execute on function my_member_access() to authenticated;

notify pgrst, 'reload schema';
