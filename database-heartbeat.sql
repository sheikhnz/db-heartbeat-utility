-- Database Heartbeat Utility
-- Requires PostgreSQL with pg_cron support.
-- Run using a database administrator role.
-- Does not guarantee prevention of inactivity-based pausing.

begin;

-- Enable the scheduler.
create extension if not exists pg_cron with schema pg_catalog;

grant usage on schema cron to current_user;
grant select on cron.job to current_user;
grant select, delete on cron.job_run_details to current_user;

-- Create an isolated utility schema.
create schema if not exists database_utility;

revoke all on schema database_utility from public;

-- Maintain a single heartbeat record.
create table if not exists database_utility.heartbeat (
    singleton boolean primary key default true check (singleton),
    last_ran_at timestamptz not null,
    run_count bigint not null default 1 check (run_count > 0)
);

alter table database_utility.heartbeat
    enable row level security;

revoke all on database_utility.heartbeat from public;

-- Record database activity.
create or replace function database_utility.record_heartbeat()
returns void
language sql
security invoker
set search_path = ''
as $function$
    insert into database_utility.heartbeat as heartbeat (
        singleton,
        last_ran_at,
        run_count
    )
    values (true, clock_timestamp(), 1)
    on conflict (singleton) do update
    set last_ran_at = excluded.last_ran_at,
        run_count = heartbeat.run_count + 1;
$function$;

revoke all on function
    database_utility.record_heartbeat() from public;

-- Schedule daily execution at 02:00 scheduler time.
-- Reusing the same job name avoids duplicate jobs
-- when installed by the same database role.
select cron.schedule(
    'database-heartbeat',
    '0 2 * * *',
    $job$
        select database_utility.record_heartbeat();

        -- Remove only this job's history older than 30 days.
        delete from cron.job_run_details
        where jobid in (
            select jobid
            from cron.job
            where jobname = 'database-heartbeat'
              and username = current_user
              and database = current_database()
        )
        and username = current_user
        and end_time < now() - interval '30 days';
    $job$
);

-- Initialize the heartbeat immediately.
select database_utility.record_heartbeat();

commit;

-- Verify the heartbeat.
select * from database_utility.heartbeat;
