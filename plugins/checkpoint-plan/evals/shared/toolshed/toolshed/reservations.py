from toolshed import items, mail, members, terms
from toolshed.app import ApiError
from toolshed.clock import plus_days, today

HOLD_DAYS = 3


def next_in_line(conn, item_id):
    return conn.execute(
        "SELECT * FROM reservations WHERE item_id = ? AND ready_on IS NULL ORDER BY id", (item_id,)
    ).fetchone()


def is_ready_for(conn, item_id, member_id):
    return conn.execute(
        "SELECT 1 FROM reservations WHERE item_id = ? AND member_id = ? AND ready_on IS NOT NULL",
        (item_id, member_id),
    ).fetchone()


def reserve(conn, member, item_id):
    terms.require_current(conn, member["id"])
    items.find(conn, item_id)
    if items.whereabouts(conn, item_id) == "on the shelf":
        raise ApiError(409, "this item is on the shelf")
    if conn.execute(
        "SELECT 1 FROM reservations WHERE item_id = ? AND member_id = ?", (item_id, member["id"])
    ).fetchone():
        raise ApiError(409, "you are already in the queue")
    return conn.execute(
        "INSERT INTO reservations (item_id, member_id, made_on) VALUES (?, ?, ?)", (item_id, member["id"], today())
    ).lastrowid


def remove(conn, item_id, member_id):
    conn.execute("DELETE FROM reservations WHERE item_id = ? AND member_id = ?", (item_id, member_id))


def cancel(conn, member, reservation_id):
    reservation = conn.execute(
        "SELECT * FROM reservations WHERE id = ? AND member_id = ?", (reservation_id, member["id"])
    ).fetchone()
    if reservation is None:
        raise ApiError(404, "no such reservation")
    remove(conn, reservation["item_id"], member["id"])
    if reservation["ready_on"]:
        hold_for_next(conn, reservation["item_id"])


def hold_for_next(conn, item_id):
    waiting = next_in_line(conn, item_id)
    if waiting is None:
        return
    conn.execute("UPDATE reservations SET ready_on = ? WHERE id = ?", (today(), waiting["id"]))
    member = members.find(conn, waiting["member_id"])
    mail.queue(
        conn, member["email"], "ready",
        name=member["name"], item=items.find(conn, item_id)["name"], until=plus_days(today(), HOLD_DAYS),
    )
