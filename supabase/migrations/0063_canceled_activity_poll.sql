-- ============================================================================
-- 0063 — Poll of a canceled activity
--
-- **What this migration is for.** A canceled activity with a poll stays in the
-- member list until the end of its first day, and its poll refuses any answer
-- with `activity_canceled`. The cancel sends no notice to the phone.
-- ============================================================================

-- Same return type as 0060, so `create or replace` is enough.
-- REQ-018
-- REQ-022: each activity brings the attendances of the signed-in member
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
                                        'day', at.day, 'status', at.status)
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

-- REQ-062: mirrors `PollResponseRules.check`
create or replace function answer_activity_poll(p_activity_id uuid, p_choices jsonb, p_guest_count int)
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
  -- Mirror of `PollAnswerError.pollClosed`.
  c_poll_closed constant text := 'poll_closed';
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

  v_member_id     uuid;
  v_club_id       uuid;
  v_poll_id       uuid;
  v_deadline      timestamptz;
  v_activity_date date;
  v_end_date      date;
  v_canceled_at   timestamptz;
  v_days          text[];
  v_is_going      boolean;
  v_response_id   uuid;
begin
  select ma.member_id, ma.club_id into v_member_id, v_club_id
    from member_access ma
   where ma.auth_user_id = auth.uid();

  select p.id, p.deadline, a.date, coalesce(a.end_date, a.date), a.canceled_at
    into v_poll_id, v_deadline, v_activity_date, v_end_date, v_canceled_at
    from activity a
    join activity_poll p on p.activity_id = a.id and p.club_id = a.club_id
   where a.id = p_activity_id and a.club_id = v_club_id;

  -- Same answer for no member access, a missing activity, another club's one and
  -- no poll: it does not reveal that the activity exists.
  if v_member_id is null or v_poll_id is null then
    return c_poll_not_found;
  end if;

  -- REQ-066: a canceled activity takes no answer, whatever the deadline and the answer
  if v_canceled_at is not null then
    return c_activity_canceled;
  end if;

  -- REQ-063: mirrors ActivityPoll.isOpenAt
  if now() >= v_deadline then
    return c_poll_closed;
  end if;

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

  -- REQ-062: answering again replaces the answer; not going takes nobody
  insert into poll_response (club_id, activity_poll_id, member_id, guest_count, updated_by)
  values (v_club_id, v_poll_id, v_member_id,
          case when v_is_going then p_guest_count else c_min_guest_count end, auth.uid())
  on conflict on constraint poll_response_poll_member_key do update
     set guest_count = excluded.guest_count, updated_at = now(), updated_by = auth.uid()
  returning id into v_response_id;

  delete from poll_response_day where poll_response_id = v_response_id;

  insert into poll_response_day (poll_response_id, day, choice)
  select v_response_id, c.key::date, c.value
    from jsonb_each_text(p_choices) c;

  return 'answered';
end;
$$;

revoke execute on function answer_activity_poll(uuid, jsonb, int) from public, anon, authenticated;
grant execute on function answer_activity_poll(uuid, jsonb, int) to authenticated;

notify pgrst, 'reload schema';
