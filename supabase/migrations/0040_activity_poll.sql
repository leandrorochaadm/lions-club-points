-- ============================================================================
-- 0040 — Activity poll
--
-- **What this migration is for.** An activity may have a poll with a deadline.
-- Only the board of the club of the activity reads and writes it.
--
-- No date limit: the deadline may fall before or after the activity.
-- ============================================================================

-- Target of the composite foreign key below.
alter table activity add constraint activity_id_club_unique unique (id, club_id);

-- REQ-058
create table activity_poll (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null references club(id) on delete cascade,
  activity_id uuid not null unique,
  deadline    timestamptz not null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  -- The activity belongs to the same club.
  foreign key (activity_id, club_id) references activity (id, club_id) on delete cascade
);

alter table activity_poll enable row level security;

revoke all on activity_poll from public, anon, authenticated;
grant select, insert, update, delete on activity_poll to authenticated;

create policy activity_poll_select on activity_poll for select to authenticated
  using (club_id = current_club_id());
create policy activity_poll_insert on activity_poll for insert to authenticated
  with check (club_id = current_club_id());
create policy activity_poll_update on activity_poll for update to authenticated
  using (club_id = current_club_id())
  with check (club_id = current_club_id());
create policy activity_poll_delete on activity_poll for delete to authenticated
  using (club_id = current_club_id());

-- REQ-058: only the deadline of a poll changes.
create or replace function guard_activity_poll_update()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.club_id is distinct from old.club_id or new.activity_id is distinct from old.activity_id then
    raise exception 'activity poll cannot move' using errcode = '23514';
  end if;
  new.updated_at = now();
  return new;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function guard_activity_poll_update() from public, anon, authenticated;

create trigger activity_poll_update_guard
  before update on activity_poll
  for each row execute function guard_activity_poll_update();
