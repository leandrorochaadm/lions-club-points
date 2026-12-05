-- ============================================================================
-- 0057 — Approval reminder schedule
--
-- **What this migration is for.** The board gets one reminder of the pending
-- approvals, 1 hour after the last pending item and again every day at 9h00 on
-- the club clock. The database keeps the last reminder of each club and decides
-- which clubs have a reminder due. Nothing here is reachable from the app.
-- ============================================================================

-- REQ-039
create table approval_reminder (
  club_id      uuid primary key references club (id) on delete cascade,
  last_sent_at timestamptz not null
);

-- No policy: only the `security definer` function below reads and writes it.
alter table approval_reminder enable row level security;
revoke all on approval_reminder from public, anon, authenticated;

-- REQ-039: mirrors `S.pendingApprovalsSummary`
create or replace function approval_reminder_text(p_attendances int, p_requests int)
returns text
language sql
immutable
set search_path = public
as $$
  -- `concat_ws` skips the null parts; with no part at all there is no text.
  select coalesce(
    nullif(
      concat_ws(
        ' e ',
        case
          when p_attendances = 1 then '1 presença'
          when p_attendances > 1 then p_attendances || ' presenças'
        end,
        case
          when p_requests = 1 then '1 cadastro'
          when p_requests > 1 then p_requests || ' cadastros'
        end
      ),
      ''
    ) || ' para aprovar',
    ''
  );
$$;

-- REQ-039: mirrors `ApprovalReminderSchedule.isDue`
create or replace function approval_reminder_is_due(
  p_now           timestamptz,
  p_pending_count int,
  p_last_item_at  timestamptz,
  p_last_sent_at  timestamptz,
  p_time_zone     text
)
returns boolean
language plpgsql
stable
set search_path = public
as $$
declare
  c_quiet_period constant interval := '1 hour';
  c_daily_time   constant time := '09:00';

  v_local    timestamp := p_now at time zone p_time_zone;
  v_day      date;
  v_daily_at timestamptz;
begin
  v_day := v_local::date - case when v_local::time >= c_daily_time then 0 else 1 end;
  v_daily_at := (v_day + c_daily_time) at time zone p_time_zone;

  return coalesce(
    p_pending_count > 0
      and p_last_item_at is not null
      and p_now >= p_last_item_at + c_quiet_period
      and (p_last_sent_at is null or p_last_sent_at < greatest(p_last_item_at, v_daily_at)),
    false
  );
end;
$$;

-- No `grant`: only the `security definer` function below calls them.
revoke execute on function approval_reminder_text(int, int) from public, anon, authenticated;
revoke execute on function approval_reminder_is_due(timestamptz, int, timestamptz, timestamptz, text)
  from public, anon, authenticated;

-- REQ-039
-- Returns the clubs with a reminder due at `p_at` and records it as sent.
create or replace function claim_due_approval_reminders(p_at timestamptz default now())
returns table (club_id uuid, attendance_count int, request_count int, body text)
language plpgsql
volatile
security definer
set search_path = public
as $$
-- The output columns share their names with table columns.
#variable_conflict use_column
begin
  -- Two calls at the same time must not send the same reminder twice.
  perform pg_advisory_xact_lock(hashtext('claim_due_approval_reminders'));

  return query
  with pending_item as (
    select a.club_id, a.created_at, true as is_attendance
      from attendance a
      join activity ac on ac.id = a.activity_id
     where a.status = 'pending' and ac.canceled_at is null
    union all
    select r.club_id, r.created_at, false
      from membership_request r
     where r.status = 'pending'
  ),
  pending_club as (
    select p.club_id,
           (count(*) filter (where p.is_attendance))::int     as attendances,
           (count(*) filter (where not p.is_attendance))::int as requests,
           max(p.created_at)                                  as last_item_at
      from pending_item p
     group by p.club_id
  ),
  due as (
    select p.club_id, p.attendances, p.requests
      from pending_club p
      join club c on c.id = p.club_id
      left join approval_reminder s on s.club_id = p.club_id
     where approval_reminder_is_due(p_at, p.attendances + p.requests, p.last_item_at, s.last_sent_at, c.time_zone)
  ),
  sent as (
    insert into approval_reminder (club_id, last_sent_at)
    select d.club_id, p_at from due d
    on conflict (club_id) do update set last_sent_at = excluded.last_sent_at
  )
  select d.club_id, d.attendances, d.requests, approval_reminder_text(d.attendances, d.requests)
    from due d;
end;
$$;

revoke execute on function claim_due_approval_reminders(timestamptz) from public, anon, authenticated;
grant execute on function claim_due_approval_reminders(timestamptz) to service_role;

notify pgrst, 'reload schema';
