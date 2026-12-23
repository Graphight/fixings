# Operations

One small server runs the web process and cron. The schedule is `deploy/crontab`.

- `python3 -m toolshed.jobs.nightly <db>` runs the jobs listed in `toolshed/jobs/nightly.py`, each in its own transaction. A job that fails is logged and the rest still run.
- `python3 -m toolshed.jobs.post <db>` sends queued mail every five minutes.
- `/srv/feeds` receives CSV exports from the stock system at 01:30. When an item wears out, the one bought in its place takes over its asset number, so the shelf labels stay right.
- `/srv/door` is read by the door controller at 04:00.

To deploy, stop the web process, run `python3 -m toolshed.db <db>` to apply new migrations, and start it again.
