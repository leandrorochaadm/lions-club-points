-- =============================================================================
-- 0055 — Board launches an approved attendance
--
-- **What this migration is for.** An attendance registered by the board is
-- always approved (REQ-042). The policy `attendance_all` lets the board write
-- any status straight through the API, so this trigger overrides it on insert.
--
-- **Why `current_user`.** The board inserts into the table directly, as the
-- role `authenticated`. `mark_my_attendance` is `security definer`, so inside it
-- `current_user` is the function owner and the member's attendance stays
-- `pending` (REQ-022). Inserts made by `postgres` (migrations, test fixtures)
-- are not touched either. The role cannot be forged through the API.
-- =============================================================================

create or replace function force_board_attendance_approved()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  c_board_role constant text := 'authenticated';
  -- Mirror of `AttendanceStatus.approved` in the domain.
  c_approved constant text := 'approved';
begin
  -- REQ-042
  if current_user = c_board_role then
    new.status := c_approved;
  end if;
  return new;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function force_board_attendance_approved() from public, anon, authenticated;

create or replace trigger attendance_board_launch_approved
  before insert on attendance
  for each row
  execute function force_board_attendance_approved();

notify pgrst, 'reload schema';
