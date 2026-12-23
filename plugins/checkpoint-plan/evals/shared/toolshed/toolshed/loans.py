from toolshed import fees, items, mail, members, reservations, terms
from toolshed.app import ApiError
from toolshed.clock import plus_days, today

LOAN_DAYS = 7
MOST_LOANS = 5
MOST_EXTENSIONS = 2


def find(conn, loan_id):
    loan = conn.execute("SELECT * FROM loans WHERE id = ?", (loan_id,)).fetchone()
    if loan is None:
        raise ApiError(404, "no such loan")
    return loan


def open_loans(conn, member_id):
    return conn.execute(
        """
        SELECT loans.id, item_id, items.name, due_on FROM loans JOIN items ON items.id = item_id
        WHERE member_id = ? AND returned_on IS NULL ORDER BY due_on
        """,
        (member_id,),
    ).fetchall()


def borrow(conn, member, item_id):
    terms.require_current(conn, member["id"])
    item = items.find(conn, item_id)
    if fees.owed(conn, member["id"]) >= fees.LIMIT:
        raise ApiError(403, "pay your fees first")
    if len(open_loans(conn, member["id"])) >= MOST_LOANS:
        raise ApiError(409, f"you already have {MOST_LOANS} items")
    place = items.whereabouts(conn, item_id)
    if place == "held for a member" and reservations.is_ready_for(conn, item_id, member["id"]):
        reservations.remove(conn, item_id, member["id"])
    elif place != "on the shelf":
        raise ApiError(409, f"this item is {place}")
    due_on = plus_days(today(), LOAN_DAYS)
    loan_id = conn.execute(
        "INSERT INTO loans (item_id, member_id, borrowed_on, due_on) VALUES (?, ?, ?, ?)",
        (item_id, member["id"], today(), due_on),
    ).lastrowid
    mail.queue(
        conn, member["email"], "borrowed",
        name=member["name"], item=item["name"], due_on=due_on, manual=item["manual_url"] or "none",
    )
    return find(conn, loan_id)


def extend(conn, member, loan_id):
    terms.require_current(conn, member["id"])
    loan = find(conn, loan_id)
    if loan["member_id"] != member["id"] or loan["returned_on"]:
        raise ApiError(404, "no such loan")
    if loan["extensions"] >= MOST_EXTENSIONS or reservations.next_in_line(conn, loan["item_id"]):
        raise ApiError(409, "this loan cannot be extended")
    conn.execute(
        "UPDATE loans SET due_on = ?, extensions = extensions + 1 WHERE id = ?",
        (plus_days(loan["due_on"], LOAN_DAYS), loan_id),
    )
    return find(conn, loan_id)


def give_back(conn, loan_id):
    loan = find(conn, loan_id)
    if loan["returned_on"]:
        raise ApiError(409, "already returned")
    conn.execute("UPDATE loans SET returned_on = ? WHERE id = ?", (today(), loan_id))
    fees.charge_late(conn, loan)
    reservations.hold_for_next(conn, loan["item_id"])
    return find(conn, loan_id)
