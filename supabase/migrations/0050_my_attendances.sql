-- ============================================================================
-- 0050 — The member reads their own attendances
--
-- **What this migration is for.** "Minhas presenças" lists every attendance of
-- the signed-in member, of every year, status and activity, one page at a time.
--
-- `security definer` because the RLS of `attendance` and `activity` only opens
-- to the board: the function filters by the `member_access` of `auth.uid()`.
-- ============================================================================

-- REQ-027
create or replace function my_attendances(p_limit int, p_offset int)
returns table (
  id uuid,
  activity_id uuid,
  member_id uuid,
  activity_name text,
  day date,
  status text,
  points int
)
language sql
stable
security definer
set search_path = public
as $$
  select at.id, at.activity_id, at.member_id, a.name, at.day, at.status::text, a.points::int
    from member_access ma
    join attendance at on at.member_id = ma.member_id and at.club_id = ma.club_id
    join activity a on a.id = at.activity_id
   where ma.auth_user_id = auth.uid()
   -- The id breaks ties so that a page never repeats nor skips an item.
   order by at.day desc, at.created_at desc, at.id desc
   limit greatest(coalesce(p_limit, 0), 0)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

revoke execute on function my_attendances(int, int) from public, anon, authenticated;
grant execute on function my_attendances(int, int) to authenticated;

notify pgrst, 'reload schema';
