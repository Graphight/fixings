from toolshed import reservations
from toolshed.clock import plus_days, today


def release(conn):
    """Pass on items nobody collected."""
    stale = conn.execute(
        "SELECT * FROM reservations WHERE ready_on < ?", (plus_days(today(), -reservations.HOLD_DAYS),)
    ).fetchall()
    for reservation in stale:
        reservations.remove(conn, reservation["item_id"], reservation["member_id"])
        reservations.hold_for_next(conn, reservation["item_id"])
