-- ============================================================================
-- 0042 — Member activities
--
-- **What this migration is for.** The member reads the activities of their own
-- club.
--
-- `security definer` because the RLS of `activity` only opens to the board
-- (`current_club_id()`). The club comes from `member_access` of `auth.uid()`,
-- never from the caller, and the member gains no access to the tables: they
-- cannot create or change activities or attendance.
-- ============================================================================

-- REQ-018
create or replace function member_activities()
returns table (
  id          uuid,
  name        text,
  type_name   text,
  date        date,
  end_date    date,
  points      int,
  canceled_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select a.id, a.name::text, t.name::text, a.date, a.end_date, a.points::int, a.canceled_at
    from activity a
    join activity_type t on t.id = a.activity_type_id
   where a.club_id in (select ma.club_id from member_access ma where ma.auth_user_id = auth.uid())
   order by a.date desc, a.created_at desc;
$$;

-- Supabase grants `execute` to `anon` by name: revoking from `public` is not enough.
revoke execute on function member_activities() from public, anon, authenticated;
grant execute on function member_activities() to authenticated;

notify pgrst, 'reload schema';
