-- ============================================================================
-- 0066 — The board marks the poll answer of a member
--
-- **What this migration is for.** The board of the club saves "going" (with the
-- number of guests) or "not going" for any member of the club, itself included,
-- even after the deadline of the poll. Marking again replaces the answer, and
-- `updated_by` keeps who saved it. Members, the board of another club and a
-- member of another club are refused.
-- ============================================================================

-- REQ-069: mirrors `MarkPollResponse`: the checks of `PollResponseRules.check`,
-- without the deadline
create function mark_poll_response(p_activity_id uuid, p_member_id uuid, p_choices jsonb, p_guest_count int)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  -- Mirror of `PollAnswerError.pollNotFound`.
  c_poll_not_found constant text := 'poll_not_found';
  -- Mirror of `PollAnswerError.activityCanceled`.
  c_activity_canceled constant text := 'activity_canceled';
  -- Mirror of `PollAnswerError.choiceMissing`.
  c_choice_missing constant text := 'choice_missing';
  -- Mirror of `PollAnswerError.guestCountMissing`.
  c_guest_count_missing constant text := 'guest_count_missing';
  -- Mirror of `PollChoice.going`.
  c_going constant text := 'going';
  -- Mirror of `PollChoice.notGoing`.
  c_not_going constant text := 'not_going';
  -- Mirror of `PollResponseRules.minGuestCount`.
  c_min_guest_count constant int := 0;

  v_club_id       uuid;
  v_poll_id       uuid;
  v_activity_date date;
  v_end_date      date;
  v_canceled_at   timestamptz;
  v_days          text[];
  v_is_going      boolean;
  v_response_id   uuid;
begin
  select a.club_id into v_club_id from activity a where a.id = p_activity_id;

  -- REQ-069: only the board of the club of the activity. Does not reveal
  -- whether an activity of another club exists.
  if v_club_id is null or v_club_id is distinct from current_club_id() then
    raise exception 'Esta atividade não é do seu clube.' using errcode = '42501';
  end if;

  -- REQ-069: only a member of the same club
  if not exists (select 1 from member m where m.id = p_member_id and m.club_id = v_club_id) then
    raise exception 'Este associado não é do seu clube.' using errcode = '42501';
  end if;

  select p.id, a.date, coalesce(a.end_date, a.date), a.canceled_at
    into v_poll_id, v_activity_date, v_end_date, v_canceled_at
    from activity a
    join activity_poll p on p.activity_id = a.id and p.club_id = a.club_id
   where a.id = p_activity_id;

  if v_poll_id is null then
    return c_poll_not_found;
  end if;

  -- REQ-066: a canceled activity takes no answer
  if v_canceled_at is not null then
    return c_activity_canceled;
  end if;

  -- REQ-069: no deadline check: the board marks even after it

  -- REQ-062: every day of the activity needs a choice, and no other day is accepted
  if p_choices is null or jsonb_typeof(p_choices) <> 'object' then
    return c_choice_missing;
  end if;

  select array_agg(to_char(d, 'YYYY-MM-DD')) into v_days
    from generate_series(v_activity_date::timestamp, v_end_date::timestamp, interval '1 day') d;

  -- Keys are compared as text, so a key that is not a date raises no error.
  if not (p_choices ?& v_days)
     or (select count(*) from jsonb_object_keys(p_choices)) <> cardinality(v_days)
     or exists (
       select 1 from jsonb_each_text(p_choices) c
        where c.value is null or c.value not in (c_going, c_not_going)
     ) then
    return c_choice_missing;
  end if;

  v_is_going := exists (select 1 from jsonb_each_text(p_choices) c where c.value = c_going);

  -- REQ-062: the number of guests is only asked when going on some day
  if v_is_going and (p_guest_count is null or p_guest_count < c_min_guest_count) then
    return c_guest_count_missing;
  end if;

  -- REQ-069: marking again replaces the answer; not going takes nobody
  insert into poll_response (club_id, activity_poll_id, member_id, guest_count, updated_by)
  values (v_club_id, v_poll_id, p_member_id,
          case when v_is_going then p_guest_count else c_min_guest_count end, auth.uid())
  on conflict on constraint poll_response_poll_member_key do update
     set guest_count = excluded.guest_count, updated_at = now(), updated_by = auth.uid()
  returning id into v_response_id;

  delete from poll_response_day where poll_response_id = v_response_id;

  insert into poll_response_day (poll_response_id, day, choice)
  select v_response_id, c.key::date, c.value
    from jsonb_each_text(p_choices) c;

  return 'marked';
end;
$$;

revoke execute on function mark_poll_response(uuid, uuid, jsonb, int) from public, anon, authenticated;
grant execute on function mark_poll_response(uuid, uuid, jsonb, int) to authenticated;

notify pgrst, 'reload schema';
