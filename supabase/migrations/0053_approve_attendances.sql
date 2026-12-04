-- =============================================================================
-- 0053 — Approve attendances
--
-- **What this migration is for.** The board approves pending attendances, and an
-- attendance that is already decided must not be decided again. The policy
-- `attendance_all` says who may update an attendance; this trigger says which
-- status changes exist, for every role. Mirror of `AttendanceStatus.canBeApproved`
-- in the domain.
--
-- The next transitions (pending -> rejected, rejected -> approved and the
-- cancellation of REQ-057 of activities) are added with `create or replace`.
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

  raise exception 'attendance status transition not allowed' using errcode = '23514';
end;
$$;

-- A trigger function, never called directly.
revoke execute on function assert_attendance_status_transition() from public, anon, authenticated;

create or replace trigger attendance_status_transition
  before update of status on attendance
  for each row
  execute function assert_attendance_status_transition();
