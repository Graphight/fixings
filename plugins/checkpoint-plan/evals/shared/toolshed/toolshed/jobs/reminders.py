from toolshed import mail, terms
from toolshed.clock import plus_days, today

NOTICE_DAYS = 14
COME_BACK_DAYS = 30


def overdue(conn):
    rows = conn.execute(
        """
        SELECT members.name, email, items.name AS item, due_on
        FROM loans JOIN members ON members.id = member_id JOIN items ON items.id = item_id
        WHERE returned_on IS NULL AND due_on = ?
        """,
        (plus_days(today(), -1),),
    ).fetchall()
    for row in rows:
        mail.queue(conn, row["email"], "overdue", name=row["name"], item=row["item"], due_on=row["due_on"])


def expiring(conn):
    for row in ending_on(conn, plus_days(today(), NOTICE_DAYS)):
        if terms.current(conn, row["id"]):
            mail.queue(conn, row["email"], "expiring", name=row["name"], ends_on=row["ends_on"])


def come_back(conn):
    for row in ending_on(conn, plus_days(today(), -COME_BACK_DAYS)):
        mail.queue(conn, row["email"], "come_back", name=row["name"], ends_on=row["ends_on"])


def ending_on(conn, day):
    return conn.execute(
        """
        SELECT members.id, name, email, MAX(ends_on) AS ends_on FROM members JOIN terms ON member_id = members.id
        GROUP BY members.id HAVING MAX(ends_on) = ?
        """,
        (day,),
    ).fetchall()
