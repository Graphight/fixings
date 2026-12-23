from datetime import date, datetime, timedelta, timezone


def today():
    return datetime.now(timezone.utc).date().isoformat()


def timestamp():
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def plus_days(day, days):
    return (date.fromisoformat(day) + timedelta(days=days)).isoformat()


def days_between(first, last):
    return (date.fromisoformat(last) - date.fromisoformat(first)).days
