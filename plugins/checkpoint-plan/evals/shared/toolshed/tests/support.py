import unittest

import toolshed.api
from toolshed import members
from toolshed.app import Request, dispatch
from toolshed.db import connect, migrate, put


class ShedTest(unittest.TestCase):
    def setUp(self):
        self.conn = connect(":memory:")
        self.addCleanup(self.conn.close)
        migrate(self.conn)
        put(self.conn, "items", {"id": 1, "name": "Hammer drill", "category": "power", "replacement_price": 9000})
        put(self.conn, "items", {"id": 2, "name": "Long ladder", "category": "access", "replacement_price": 15000})
        self.ana = members.sign_up(self.conn, "Ana", "ana@example.com")
        self.ben = members.sign_up(self.conn, "Ben", "ben@example.com")
        self.conn.execute("INSERT INTO members (name, email, card, staff) VALUES ('Sol', 'sol@example.com', 's', 1)")
        self.sol = members.find(self.conn, 3)

    def call(self, member, method, path, **body):
        return dispatch(self.conn, Request(method, path, member, body=body))

    def subjects(self, email):
        rows = self.conn.execute("SELECT subject FROM mail WHERE recipient = ? ORDER BY id", (email,))
        return [row["subject"] for row in rows]
