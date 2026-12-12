-- ============================================================================
-- Nightly reset of the demo club (migration 0074)
--
-- Not a migration: it needs `pg_cron`, which only the hosted project has.
-- Apply it by hand, after the 0074:
--
--   ./tool/db.sh file supabase/schedules/demo_reset.sql
--
-- Check the runs with:
--
--   select status, return_message, start_time
--     from cron.job_run_details
--    where jobid = (select jobid from cron.job where jobname = 'demo-reset')
--    order by start_time desc limit 5;
-- ============================================================================

create extension if not exists pg_cron;

-- 06:00 UTC = 03:00 in Brasília. Scheduling the same job name again replaces it.
select cron.schedule('demo-reset', '0 6 * * *', $$select reset_demo_club()$$);
