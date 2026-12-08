# Database Heartbeat Utility

A lightweight PostgreSQL utility that records a heartbeat on a scheduled interval using `pg_cron`.

## What it does

- Creates an isolated `database_utility` schema and heartbeat table.
- Records the last execution time and total run count.
- Schedules a daily heartbeat at 02:00 in the `pg_cron` scheduler's timezone.
- Removes this job's run history after 30 days.
- Runs an initial heartbeat when the script is installed.

## Requirements

- PostgreSQL.
- The `pg_cron` extension must be available and configured.
- A database administrator role with permission to install the extension and create the required objects.

## Installation

1. Review `database-heartbeat.sql` and confirm that its permissions and scheduler settings suit your environment.
2. Run the script against your database using an appropriately privileged role.
3. Verify the recorded heartbeat:

   ```sql
   select * from database_utility.heartbeat;
   ```

## Important

This utility records database activity. It does **not** guarantee that a managed database provider will prevent inactivity-based pausing. Provider-specific policies may still pause the database.

The scheduled time uses the timezone configured for `pg_cron`, which may differ from your local timezone.
