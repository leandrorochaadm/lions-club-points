-- ============================================================================
-- 0038 — Activity end date
--
-- **What this migration is for.** An activity may last more than one day.
-- `activity.end_date` keeps its last day; whoever writes without it gets a
-- single-day activity.
--
-- ── Why `date` keeps its name ───────────────────────────────────────────────
--
-- `date` stays as the start date: the ranking, the statement,
-- `assert_year_open` and `seed.sql` already read it.
-- ============================================================================

-- REQ-051
alter table activity add column if not exists end_date date;

-- Existing activities. The triggers are off during this update only: an activity
-- of a closed year or of a blocked club would make it fail (P0002/P0003), and
-- the audit would get one row per activity without any change made by a user.
-- One transaction, so a failure never leaves the triggers off.
begin;

alter table activity disable trigger activity_year_open;
alter table activity disable trigger activity_club_active;
alter table activity disable trigger activity_audit;

update activity set end_date = date where end_date is null;

alter table activity enable trigger activity_year_open;
alter table activity enable trigger activity_club_active;
alter table activity enable trigger activity_audit;

commit;

alter table activity alter column end_date set not null;

-- Dropped first so that applying the file again does not fail.
alter table activity drop constraint if exists activity_end_date_not_before_start;
-- REQ-051
alter table activity add constraint activity_end_date_not_before_start check (end_date >= date);

-- REQ-051: runs before the checks, so a write without `end_date` passes them.
create or replace function fill_activity_end_date()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.end_date := coalesce(new.end_date, new.date);
  return new;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function fill_activity_end_date() from public, anon, authenticated;

create or replace trigger activity_end_date_fill
  before insert or update on activity
  for each row execute function fill_activity_end_date();
