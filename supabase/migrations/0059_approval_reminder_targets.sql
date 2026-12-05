-- ============================================================================
-- 0059 — Approval reminder targets
--
-- **What this migration is for.** The Edge Function that delivers the reminder
-- of the pending approvals needs the subscribed devices of the due clubs, and
-- needs to remove a subscription the push service no longer accepts. Both are
-- reachable by the `service_role` only, never from the app.
-- ============================================================================

-- REQ-039
-- A device receives only while its account still has access to the same club:
-- leaving the board or moving to another club stops it, even with the row kept.
create or replace function approval_reminder_targets(p_club_ids uuid[])
returns table (club_id uuid, endpoint text, p256dh text, auth text)
language plpgsql
stable
security definer
set search_path = public
as $$
-- The output columns share their names with table columns.
#variable_conflict use_column
begin
  return query
  select s.club_id, s.endpoint, s.p256dh, s.auth
    from push_subscription s
   where s.club_id = any(p_club_ids)
     and exists (
       select 1 from club_access a
        where a.auth_user_id = s.auth_user_id and a.club_id = s.club_id
     )
   order by s.club_id, s.endpoint;
end;
$$;

-- REQ-039
create or replace function forget_push_subscription(p_endpoint text)
returns void
language sql
volatile
security definer
set search_path = public
as $$
  delete from push_subscription where endpoint = p_endpoint;
$$;

revoke execute on function approval_reminder_targets(uuid[]) from public, anon, authenticated;
revoke execute on function forget_push_subscription(text) from public, anon, authenticated;
grant execute on function approval_reminder_targets(uuid[]) to service_role;
grant execute on function forget_push_subscription(text) to service_role;

notify pgrst, 'reload schema';
