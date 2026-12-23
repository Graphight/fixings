from toolshed.app import ApiError
from toolshed.clock import days_between, today

PER_DAY = 50
LIMIT = 500


def owed(conn, member_id):
    return conn.execute(
        "SELECT COALESCE(SUM(amount), 0) FROM fees WHERE member_id = ? AND paid_on IS NULL", (member_id,)
    ).fetchone()[0]


def charge_late(conn, loan):
    late = days_between(loan["due_on"], today())
    if late > 0:
        price = conn.execute("SELECT replacement_price FROM items WHERE id = ?", (loan["item_id"],)).fetchone()[0]
        conn.execute(
            "INSERT INTO fees (member_id, loan_id, amount, charged_on) VALUES (?, ?, ?, ?)",
            (loan["member_id"], loan["id"], min(late * PER_DAY, price), today()),
        )


def pay(conn, member_id):
    if not owed(conn, member_id):
        raise ApiError(409, "nothing to pay")
    conn.execute("UPDATE fees SET paid_on = ? WHERE member_id = ? AND paid_on IS NULL", (today(), member_id))
