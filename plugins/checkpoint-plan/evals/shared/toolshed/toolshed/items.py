from toolshed import repairs
from toolshed.app import ApiError


def find(conn, item_id):
    item = conn.execute("SELECT * FROM items WHERE id = ?", (item_id,)).fetchone()
    if item is None:
        raise ApiError(404, "no such item")
    return item


def search(conn, words, category):
    return conn.execute(
        """
        SELECT id, name, category FROM items
        WHERE name LIKE '%' || ? || '%' AND (? IS NULL OR category = ?)
        ORDER BY name LIMIT 50
        """,
        (words, category, category),
    ).fetchall()


def whereabouts(conn, item_id):
    if repairs.current(conn, item_id):
        return "in repair"
    if conn.execute("SELECT 1 FROM loans WHERE item_id = ? AND returned_on IS NULL", (item_id,)).fetchone():
        return "on loan"
    if conn.execute("SELECT 1 FROM reservations WHERE item_id = ? AND ready_on IS NOT NULL", (item_id,)).fetchone():
        return "held for a member"
    return "on the shelf"
