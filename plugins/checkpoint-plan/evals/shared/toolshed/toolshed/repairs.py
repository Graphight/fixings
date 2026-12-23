from toolshed.app import ApiError
from toolshed.clock import today


def current(conn, item_id):
    return conn.execute("SELECT * FROM repairs WHERE item_id = ? AND back_on IS NULL", (item_id,)).fetchone()


def send(conn, item_id, reason):
    if current(conn, item_id):
        raise ApiError(409, "already in repair")
    conn.execute("INSERT INTO repairs (item_id, reason, sent_on) VALUES (?, ?, ?)", (item_id, reason, today()))


def bring_back(conn, item_id):
    if not current(conn, item_id):
        raise ApiError(409, "not in repair")
    conn.execute("UPDATE repairs SET back_on = ? WHERE item_id = ? AND back_on IS NULL", (today(), item_id))
