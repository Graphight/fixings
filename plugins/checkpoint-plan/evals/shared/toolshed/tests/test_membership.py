from toolshed.clock import plus_days, today
from tests.support import ShedTest


class MembershipTest(ShedTest):
    def test_renewing_early_adds_a_year_to_the_end(self):
        before = self.call(self.ana, "GET", "/account").body["ends_on"]
        term = self.call(self.ana, "POST", "/account/renewal").body
        self.assertEqual(term["starts_on"], plus_days(before, 1))

    def test_renewing_after_a_lapse_starts_today(self):
        self.conn.execute("UPDATE terms SET ends_on = ? WHERE member_id = 1", (plus_days(today(), -40),))
        self.assertEqual(self.call(self.ana, "POST", "/account/renewal").body["starts_on"], today())
