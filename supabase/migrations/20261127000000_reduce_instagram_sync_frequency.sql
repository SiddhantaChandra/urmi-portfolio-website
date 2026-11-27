-- Reduce Meta API traffic: retire hourly Stories and sync account data every 48 hours.
begin;

-- Retired: stop the hourly Story collector without deleting saved observations.
-- Safe to run again, including on projects that never enabled this job.
create extension if not exists pg_cron;

select cron.unschedule(jobid)
from cron.job
where jobname = 'instagram-story-sync';

-- Run after the deployed function has published its first verified snapshot.
-- Supabase Cron uses UTC: 16:00 UTC is 21:30 (9:30 PM) Asia/Kolkata.
-- The UTC epoch-day guard fetches every 48 hours across month/year boundaries.
-- Do not use */2 in the day-of-month field: that resets at each month boundary.
create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule(
  'instagram-mediakit-sync',
  '0 16 * * *',
  $$
  select net.http_post(
    url := (
      select decrypted_secret from vault.decrypted_secrets
      where name = 'instagram_mediakit_project_url'
    ) || '/functions/v1/sync-instagram-stats',
    headers := jsonb_build_object(
      'x-instagram-sync-secret', (
        select decrypted_secret from vault.decrypted_secrets
        where name = 'instagram_mediakit_sync_secret'
      )
    ),
    timeout_milliseconds := 60000
  )
  where mod(floor(extract(epoch from now()) / 86400)::bigint, 2) = 0;
  $$
);

commit;
