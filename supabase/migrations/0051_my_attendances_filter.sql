-- ============================================================================
-- 0051 — The member filters their own attendances by status
--
-- **What this migration is for.** "Minhas presenças" is paged, so the status
-- filter has to run on the server. A null status keeps every attendance.
-- ============================================================================

-- The signature changes: keeping the old one would leave an ambiguous overload for PostgREST.
drop function my_attendances(int, int);

-- REQ-027
create function my_attendances(p_limit int, p_offset int, p_status text default null)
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
