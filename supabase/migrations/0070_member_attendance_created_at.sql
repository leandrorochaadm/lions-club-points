-- ============================================================================
-- 0070 — The member sees how long the attendance waits
--
-- **What this migration is for.** The member list and "Minhas presenças" bring
-- the instant each attendance was marked, so the app counts the days it waits
-- for approval on the club clock.
-- ============================================================================

-- Same return type as 0063, so `create or replace` is enough.
-- REQ-018
-- REQ-022: each activity brings the attendances of the signed-in member
-- REQ-086: with the instant each one was marked
-- REQ-019: activities whose start date has come on the club clock
-- REQ-052: and, from their registration, the ones with a poll
-- REQ-020: and whose deadline has not passed
-- REQ-066: a canceled one with a poll only until the end of its first day
create or replace function member_activities()
returns table (
  id          uuid,
  name        text,
  type_name   text,
  date        date,
  end_date    date,
  points      int,
  canceled_at timestamptz,
  attendances   jsonb,
  poll_id       uuid,
  poll_deadline timestamptz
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
                                        'day', at.day, 'status', at.status, 'created_at', at.created_at)
                     order by at.day),
                   '[]'::jsonb)
            from attendance at
           where at.activity_id = a.id
             and at.member_id = ma.member_id),
         p.id, p.deadline
    from activity a
    join activity_type t on t.id = a.activity_type_id
    join member_access ma on ma.club_id = a.club_id and ma.auth_user_id = auth.uid()
    left join activity_poll p on p.activity_id = a.id and p.club_id = a.club_id
   -- REQ-019: without a poll, only from the activity day on
   -- REQ-052: an activity with a poll shows up before its day
   where (a.date <= club_today(a.club_id) or p.id is not null)
     -- REQ-020
     and club_today(a.club_id) <= self_check_in_deadline(a.end_date)
     -- REQ-066: mirrors ListMemberActivities
     and not (a.canceled_at is not null and p.id is not null and club_today(a.club_id) > a.date)
   order by a.date desc, a.created_at desc;
$$;

revoke execute on function member_activities() from public, anon, authenticated;
grant execute on function member_activities() to authenticated;

-- The return type changes, so the function is dropped and created again.
drop function my_attendances(int, int, text);

-- REQ-027
-- REQ-086: each row brings the instant the attendance was marked
create function my_attendances(p_limit int, p_offset int, p_status text default null)
returns table (
  id uuid,
  activity_id uuid,
  member_id uuid,
  activity_name text,
  day date,
  status text,
  points int,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select at.id, at.activity_id, at.member_id, a.name, at.day, at.status::text, a.points::int, at.created_at
    from member_access ma
    join attendance at on at.member_id = ma.member_id and at.club_id = ma.club_id
    join activity a on a.id = at.activity_id
   where ma.auth_user_id = auth.uid()
     -- REQ-028: the status is filtered here so that the pages count only matching attendances.
     and (p_status is null or at.status::text = p_status)
   -- The id breaks ties so that a page never repeats nor skips an item.
   order by at.day desc, at.created_at desc, at.id desc
   limit greatest(coalesce(p_limit, 0), 0)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

revoke execute on function my_attendances(int, int, text) from public, anon, authenticated;
grant execute on function my_attendances(int, int, text) to authenticated;

notify pgrst, 'reload schema';
