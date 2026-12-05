-- =============================================================================
-- 0056 — Fix a rejected attendance
--
-- **What this migration is for.** The board fixes a rejection made by mistake:
-- this adds the change rejected -> approved to the status transition trigger.
-- Mirror of `AttendanceStatus.canBeApproved` in the domain.
--
-- The next transition (the cancellation of REQ-057 of activities) is added with
-- `create or replace`.
-- =============================================================================

create or replace function assert_attendance_status_transition()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.status is not distinct from old.status then
    return new;
  end if;

  -- REQ-035
  if old.status = 'pending' and new.status = 'approved' then
    return new;
  end if;

  -- REQ-036
  if old.status = 'pending' and new.status = 'rejected' then
    return new;
  end if;

  -- REQ-046
  if old.status = 'rejected' and new.status = 'approved' then
    return new;
  end if;

  raise exception 'attendance status transition not allowed' using errcode = '23514';
end;
$$;

-- A trigger function, never called directly.
revoke execute on function assert_attendance_status_transition() from public, anon, authenticated;
