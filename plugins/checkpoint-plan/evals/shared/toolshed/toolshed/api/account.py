from toolshed import fees, loans, terms
from toolshed.app import Response, require_member, route


@route("GET", "/account")
def show(conn, request):
    member = require_member(request)
    term = terms.current(conn, member["id"])
    return Response(200, {
        "name": member["name"],
        "active": term is not None,
        "ends_on": term["ends_on"] if term else None,
        "loans": [dict(loan) for loan in loans.open_loans(conn, member["id"])],
        "fees": fees.owed(conn, member["id"]),
    })


@route("POST", "/account/renewal")
def renew(conn, request):
    member = require_member(request)
    return Response(201, dict(terms.buy(conn, member["id"])))
