from tests.support import ShedTest


class ReservationsTest(ShedTest):
    def test_a_returned_item_is_held_for_the_next_member(self):
        loan = self.call(self.ana, "POST", "/items/1/loan").body
        self.call(self.ben, "POST", "/items/1/reservation")
        self.call(self.sol, "POST", f"/desk/loans/{loan['id']}/return")
        self.assertIn("Hammer drill is ready for you", self.subjects("ben@example.com"))
        self.assertEqual(self.call(self.ana, "POST", "/items/1/loan").status, 409)
        self.assertEqual(self.call(self.ben, "POST", "/items/1/loan").status, 201)

    def test_an_item_on_the_shelf_cannot_be_reserved(self):
        self.assertEqual(self.call(self.ana, "POST", "/items/1/reservation").status, 409)
