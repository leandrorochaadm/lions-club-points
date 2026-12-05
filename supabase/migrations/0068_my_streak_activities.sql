-- ============================================================================
-- 0068 — The meetings of the signed-in member's streak
--
-- **What this migration is for.** `my_streak_activities()` gives the signed-in
-- member the activities of their club whose type counts in the streak
-- (`counts_for_streak`), with only their own attendances. The app counts the
-- streak (REQ-081) in the domain; the server only chooses the rows.
--
-- - The member comes from `member_access` of `auth.uid()`: the board without a
--   member access gets no rows, and nobody reads another member's attendances.
-- - The flag is read from the type as it is now: unmarking a type takes its
--   past activities out too, and an archived type still marked keeps counting
--   (REQ-082).
-- - Every year, canceled included: the streak does not reset at the turn of
--   the year, and a canceled meeting is skipped by the app, not here.
--
-- Re-runnable on purpose: `create or replace`, no `begin`/`commit`.
-- ============================================================================

-- REQ-081, REQ-082
create or replace function my_streak_activities()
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
    join activity_type t on t.id = a.activity_type_id and t.club_id = a.club_id
    join member_access ma on ma.club_id = a.club_id and ma.auth_user_id = auth.uid()
   where t.counts_for_streak
   order by a.date desc, a.created_at desc;
$$;
revoke execute on function my_streak_activities() from public, anon, authenticated;
grant execute on function my_streak_activities() to authenticated;

notify pgrst, 'reload schema';
