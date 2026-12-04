-- ============================================================================
-- 0041 — Restart of the activity poll
--
-- **What this migration is for.** The board that changes the date of an activity
-- gives its poll a new deadline, and the poll starts over. Only the board of the
-- club of the activity may do it.
--
-- No function here is open to `anon`: there is no public exception.
-- ============================================================================

-- REQ-059
create or replace function restart_activity_poll(p_activity_id uuid, p_deadline timestamptz)
returns activity_poll
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  v_poll activity_poll%rowtype;
begin
  if p_deadline is null then
    raise exception 'Informe a data e a hora do prazo da enquete.' using errcode = '23514';
  end if;

  select * into v_poll from activity_poll p where p.activity_id = p_activity_id for update;

  -- Does not reveal whether a poll of another club exists.
  if not found or v_poll.club_id is distinct from current_club_id() then
    raise exception 'Enquete não encontrada.' using errcode = '42501';
  end if;

  -- The activity_poll feature deletes the poll responses here (REQ-059).
  update activity_poll p set deadline = p_deadline where p.id = v_poll.id returning p.* into v_poll;

  return v_poll;
end;
$$;

revoke execute on function restart_activity_poll(uuid, timestamptz) from public, anon, authenticated;
grant execute on function restart_activity_poll(uuid, timestamptz) to authenticated;

notify pgrst, 'reload schema';
