from pathlib import Path

FILE = Path("/srv/door/cards.txt")


def write(conn, path=None):
    """List the cards that open the shed today."""
    path = path or FILE
    cards = conn.execute(
        """
        SELECT card FROM members WHERE staff = 1 OR EXISTS (
            SELECT 1 FROM terms WHERE member_id = members.id AND date('now') BETWEEN starts_on AND ends_on
        ) ORDER BY card
        """
    ).fetchall()
    fresh = path.with_suffix(".new")
    fresh.write_text("".join(f"{row['card']}\n" for row in cards))
    fresh.replace(path)
