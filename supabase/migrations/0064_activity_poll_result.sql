-- ============================================================================
-- 0064 — Result of an activity poll
--
-- **What this migration is for.** The board of the club reads the answers of
-- every active member to the poll of an activity: one row per member, with the
-- choice of each day and the number of guests, or nulls when the member has
-- not answered. Members and the board of another club are refused.
-- ============================================================================

-- REQ-067
create function activity_poll_result(p_activity_id uuid)
returns table (member_id uuid, full_name text, guest_count int, choices jsonb)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_club_id uuid;
begin
  select a.club_id into v_club_id from activity a where a.id = p_activity_id;

  -- REQ-067: only the board of the club of the activity. Does not reveal
  -- whether an activity of another club exists.
  if v_club_id is null or v_club_id is distinct from current_club_id() then
    raise exception 'Esta atividade não é do seu clube.' using errcode = '42501';
  end if;

  -- REQ-067: every active member of the club, with nulls when there is no answer
  return query
  select m.id,
         member_full_name(m)::text,
         r.guest_count,
         (select jsonb_object_agg(to_char(d.day, 'YYYY-MM-DD'), d.choice)
            from poll_response_day d
           where d.poll_response_id = r.id)
    from member m
    left join activity_poll p on p.activity_id = p_activity_id and p.club_id = v_club_id
    left join poll_response r on r.activity_poll_id = p.id and r.member_id = m.id
   where m.club_id = v_club_id
     and m.active
   order by member_full_name(m);
end;
$$;

revoke execute on function activity_poll_result(uuid) from public, anon, authenticated;
grant execute on function activity_poll_result(uuid) to authenticated;

notify pgrst, 'reload schema';
