-- ============================================================================
-- 0061 — Poll response
--
-- **What this migration is for.** A member answers the poll of an activity with
-- "going" or "not going" for each of its days and the number of guests. There is
-- one answer per member and poll; answering again replaces it. Both tables are
-- locked: only the functions below reach them.
-- ============================================================================

create table poll_response (
  id               uuid        primary key default gen_random_uuid(),
  club_id          uuid        not null references club (id) on delete cascade,
  activity_poll_id uuid        not null references activity_poll (id) on delete cascade,
  member_id        uuid        not null,
  -- REQ-062
  guest_count      int         not null default 0 check (guest_count >= 0),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  updated_by       uuid,
  foreign key (member_id, club_id) references member (id, club_id) on delete cascade,
  -- REQ-062: one answer per member
  constraint poll_response_poll_member_key unique (activity_poll_id, member_id)
);

create table poll_response_day (
  poll_response_id uuid not null references poll_response (id) on delete cascade,
  day              date not null,
  choice           text not null check (choice in ('going', 'not_going')),
  primary key (poll_response_id, day)
);

alter table poll_response enable row level security;
alter table poll_response_day enable row level security;

revoke all on table poll_response from public, anon, authenticated;
revoke all on table poll_response_day from public, anon, authenticated;

-- REQ-062: mirrors `PollResponseRules.check`
create function answer_activity_poll(p_activity_id uuid, p_choices jsonb, p_guest_count int)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  -- Mirror of `PollAnswerError.pollNotFound`.
  c_poll_not_found constant text := 'poll_not_found';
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
  v_activity_date date;
  v_end_date      date;
  v_days          text[];
  v_is_going      boolean;
  v_response_id   uuid;
begin
  select ma.member_id, ma.club_id into v_member_id, v_club_id
    from member_access ma
   where ma.auth_user_id = auth.uid();

  select p.id, a.date, coalesce(a.end_date, a.date) into v_poll_id, v_activity_date, v_end_date
    from activity a
    join activity_poll p on p.activity_id = a.id and p.club_id = a.club_id
   where a.id = p_activity_id and a.club_id = v_club_id;

  -- Same answer for no member access, a missing activity, another club's one and
  -- no poll: it does not reveal that the activity exists.
  if v_member_id is null or v_poll_id is null then
    return c_poll_not_found;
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

-- REQ-062: the saved answer of the signed-in member
create function my_poll_response(p_activity_id uuid)
returns table (member_id uuid, guest_count int, choices jsonb)
language sql
stable
security definer
set search_path = public
as $$
  select r.member_id, r.guest_count, jsonb_object_agg(to_char(d.day, 'YYYY-MM-DD'), d.choice)
    from member_access ma
    join activity_poll p on p.club_id = ma.club_id and p.activity_id = p_activity_id
    join poll_response r on r.activity_poll_id = p.id and r.member_id = ma.member_id
    join poll_response_day d on d.poll_response_id = r.id
   where ma.auth_user_id = auth.uid()
   group by r.id;
$$;

revoke execute on function answer_activity_poll(uuid, jsonb, int) from public, anon, authenticated;
grant execute on function answer_activity_poll(uuid, jsonb, int) to authenticated;

revoke execute on function my_poll_response(uuid) from public, anon, authenticated;
grant execute on function my_poll_response(uuid) to authenticated;

notify pgrst, 'reload schema';
