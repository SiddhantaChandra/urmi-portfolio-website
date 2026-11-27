-- Retired: stop the hourly Story collector without deleting saved observations.
-- Safe to run again, including on projects that never enabled this job.
create extension if not exists pg_cron;

select cron.unschedule(jobid)
from cron.job
where jobname = 'instagram-story-sync';
