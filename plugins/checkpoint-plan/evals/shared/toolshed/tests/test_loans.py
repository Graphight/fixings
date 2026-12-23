from toolshed.clock import plus_days, today
from tests.support import ShedTest


class LoansTest(ShedTest):
    def test_borrowing_sets_the_due_date_and_sends_mail(self):
        loan = self.call(self.ana, "POST", "/items/1/loan").body
        self.assertEqual(loan["due_on"], plus_days(today(), 7))
        self.assertIn("You borrowed: Hammer drill", self.subjects("ana@example.com"))

    def test_an_item_on_loan_cannot_be_borrowed(self):
        self.call(self.ana, "POST", "/items/1/loan")
        self.assertEqual(self.call(self.ben, "POST", "/items/1/loan").status, 409)

    def test_a_lapsed_member_cannot_borrow(self):
        self.conn.execute("UPDATE terms SET ends_on = ? WHERE member_id = 1", (plus_days(today(), -1),))
        self.assertEqual(self.call(self.ana, "POST", "/items/1/loan").status, 403)

    def test_a_late_return_is_charged(self):
        loan = self.call(self.ana, "POST", "/items/1/loan").body
        self.conn.execute("UPDATE loans SET due_on = ?", (plus_days(today(), -3),))
        self.call(self.sol, "POST", f"/desk/loans/{loan['id']}/return")
        self.assertEqual(self.call(self.ana, "GET", "/account").body["fees"], 150)

    def test_a_loan_with_a_queue_cannot_be_extended(self):
        loan = self.call(self.ana, "POST", "/items/1/loan").body
        self.call(self.ben, "POST", "/items/1/reservation")
        self.assertEqual(self.call(self.ana, "POST", f"/loans/{loan['id']}/extension").status, 409)
