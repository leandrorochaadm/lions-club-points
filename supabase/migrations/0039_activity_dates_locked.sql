-- ============================================================================
-- 0039 — Activity dates locked by attendance
--
-- **What this migration is for.** Once an activity has any attendance, its
-- start and end dates no longer change. The app already refuses it; this keeps
-- the rule for whoever writes straight to the database.
--
-- ── Why it compares with the old row ────────────────────────────────────────
--
-- The app sends `date` and `end_date` on every update, so the trigger also runs
-- when they stay the same, and only a real change is refused.
-- ============================================================================

-- REQ-075: `security definer` so that the attendance rows are seen despite RLS.
create or replace function assert_activity_dates_unlocked()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- This trigger runs before `activity_end_date_fill`, hence the `coalesce`.
  if (new.date is distinct from old.date or coalesce(new.end_date, new.date) is distinct from old.end_date)
     and exists (select 1 from attendance where activity_id = old.id)
  then
    raise exception 'activity has attendance' using errcode = '23514';
  end if;
  return new;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function assert_activity_dates_unlocked() from public, anon, authenticated;

create or replace trigger activity_dates_locked
  before update of date, end_date on activity
  for each row execute function assert_activity_dates_unlocked();
