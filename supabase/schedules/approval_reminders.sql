-- ============================================================================
-- Schedule of the approval reminder (REQ-039)
--
-- Not a migration: it needs `pg_cron`, `pg_net` and Vault, which only the hosted
-- project has. Apply it by hand, after the function is deployed and the two
-- secrets are in the Vault (see `supabase/SETUP.md`):
--
--   ./tool/db.sh file supabase/schedules/approval_reminders.sql
--
-- Secrets read by name: `approval_reminders_url` and
-- `approval_reminders_service_role_key`. No key lives in this file.
-- ============================================================================

create extension if not exists pg_cron;
create extension if not exists pg_net with schema extensions;

-- Every minute, so there is no time zone to convert: the time of the reminder is
-- decided in the database, on the club clock. Scheduling the same job name again
-- replaces the job instead of duplicating it.
select cron.schedule(
  'approval-reminders',
  '* * * * *',
  $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'approval_reminders_url'),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || (
        select decrypted_secret from vault.decrypted_secrets where name = 'approval_reminders_service_role_key'
      )
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 10000
  );
  $$
);
