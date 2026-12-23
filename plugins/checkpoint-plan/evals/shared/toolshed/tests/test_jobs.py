import tempfile
from pathlib import Path

from toolshed.clock import plus_days, today
from toolshed.jobs import door, feeds, reminders
from tests.support import ShedTest


class JobsTest(ShedTest):
    def setUp(self):
        super().setUp()
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)

    def test_the_stock_feed_adds_and_renames_items(self):
        (self.folder / "stock.csv").write_text(
            "Asset,Title,Class,Make,Manual,Cost (p),Bought\n"
            "1,Hammer drill 18V,power,bosch,,9500,2026-10-02\n3,Tile saw,power,,,20000,2026-10-02\n"
        )
        feeds.load(self.conn, self.folder)
        names = [row["name"] for row in self.conn.execute("SELECT name FROM items ORDER BY id")]
        self.assertEqual(names, ["Hammer drill 18V", "Long ladder", "Tile saw"])

    def test_the_door_list_leaves_out_lapsed_members(self):
        self.conn.execute("UPDATE terms SET ends_on = ? WHERE member_id = 1", (plus_days(today(), -1),))
        door.write(self.conn, self.folder / "cards.txt")
        self.assertNotIn(self.ana["card"], (self.folder / "cards.txt").read_text())

    def test_a_member_who_renewed_is_not_told_it_ends(self):
        self.conn.execute("UPDATE terms SET ends_on = ? WHERE member_id = 1", (plus_days(today(), 14),))
        self.call(self.ana, "POST", "/account/renewal")
        reminders.expiring(self.conn)
        self.assertNotIn("Your membership ends soon", self.subjects("ana@example.com"))
