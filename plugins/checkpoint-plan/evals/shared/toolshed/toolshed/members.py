import secrets

from toolshed import mail, terms
from toolshed.app import ApiError


def find(conn, member_id):
    member = conn.execute("SELECT * FROM members WHERE id = ?", (member_id,)).fetchone()
    if member is None:
        raise ApiError(404, "no such member")
    return member


def sign_up(conn, name, email):
    if conn.execute("SELECT 1 FROM members WHERE email = ?", (email,)).fetchone():
        raise ApiError(409, "that email address is already a member")
    member_id = conn.execute(
        "INSERT INTO members (name, email, card) VALUES (?, ?, ?)", (name, email, secrets.token_hex(4))
    ).lastrowid
    term = terms.buy(conn, member_id)
    mail.queue(conn, email, "welcome", name=name, ends_on=term["ends_on"])
    return find(conn, member_id)
