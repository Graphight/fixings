from toolshed.app import ApiError
from toolshed.clock import plus_days, today

YEAR = 365
PRICE = 3000


def current(conn, member_id):
    return conn.execute(
        "SELECT * FROM terms WHERE member_id = ? AND ? BETWEEN starts_on AND ends_on", (member_id, today())
    ).fetchone()


def require_current(conn, member_id):
    term = current(conn, member_id)
    if term is None:
        raise ApiError(403, "your membership is not active")
    return term


def buy(conn, member_id):
    """Add a year: from today, or from the day after the last term when there is time left."""
    last = conn.execute("SELECT MAX(ends_on) FROM terms WHERE member_id = ?", (member_id,)).fetchone()[0]
    starts_on = today() if last is None or last < today() else plus_days(last, 1)
    term_id = conn.execute(
        "INSERT INTO terms (member_id, starts_on, ends_on, price) VALUES (?, ?, ?, ?)",
        (member_id, starts_on, plus_days(starts_on, YEAR - 1), PRICE),
    ).lastrowid
    return conn.execute("SELECT * FROM terms WHERE id = ?", (term_id,)).fetchone()
