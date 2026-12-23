import csv
from pathlib import Path

from toolshed import mail
from toolshed.db import put

FOLDER = Path("/srv/feeds")
FEEDS = {
    "makers.csv": ("makers", {"Code": "id", "Name": "name", "Support": "support_url"}),
    "stock.csv": ("items", {
        "Asset": "id", "Title": "name", "Class": "category", "Make": "maker",
        "Manual": "manual_url", "Cost (p)": "replacement_price", "Bought": "bought_on",
    }),
}


def load(conn, folder=None):
    folder = folder or FOLDER
    for filename, (table, columns) in FEEDS.items():
        path = folder / filename
        if not path.exists():
            continue
        with path.open(newline="", encoding="utf-8-sig") as lines:
            for line in csv.DictReader(lines):
                put(conn, table, {column: line[heading].strip() or None for heading, column in columns.items()})


def announce(conn, item_ids):
    """Tell every active member about new items. Run by hand after a big delivery."""
    marks = ", ".join("?" for _ in item_ids)
    names = [row[0] for row in conn.execute(f"SELECT name FROM items WHERE id IN ({marks}) ORDER BY name", item_ids)]
    active = conn.execute(
        """
        SELECT DISTINCT name, email FROM members JOIN terms ON member_id = members.id
        WHERE date('now') BETWEEN starts_on AND ends_on
        """
    ).fetchall()
    for member in active:
        mail.queue(conn, member["email"], "new_items", name=member["name"], items="\n".join(names))
