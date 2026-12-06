-- ============================================================================
-- 0073 — The member sees whether the poll was answered
--
-- **What this migration is for.** The member list brings, for each activity,
-- whether the signed-in member already answered its poll, so the app shows the
-- poll status on the activity card.
--
-- No new function is open to `anon`: there is no public exception.
-- ============================================================================

-- The return type changes, so the function is dropped and created again.
drop function member_activities();

-- REQ-018
-- REQ-022: each activity brings the attendances of the signed-in member
-- REQ-086: with the instant each one was marked
-- REQ-019: activities whose start date has come on the club clock
-- REQ-052: and, from their registration, the ones with a poll
-- REQ-020: and whose deadline has not passed
-- REQ-066: a canceled one with a poll only until the end of its first day
-- REQ-090: and whether the signed-in member already answered the poll
create function member_activities()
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
  poll_deadline timestamptz,
  poll_answered boolean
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
         p.id, p.deadline,
         -- REQ-090
         exists (select 1
                   from poll_response r
                  where r.activity_poll_id = p.id
                    and r.member_id = ma.member_id)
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

notify pgrst, 'reload schema';
