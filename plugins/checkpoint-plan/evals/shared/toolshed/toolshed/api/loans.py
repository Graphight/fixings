from toolshed import loans
from toolshed.app import Response, require_member, route


@route("POST", "/items/<item_id>/loan")
def borrow(conn, request, item_id):
    return Response(201, dict(loans.borrow(conn, require_member(request), item_id)))


@route("POST", "/loans/<loan_id>/extension")
def extend(conn, request, loan_id):
    return Response(200, dict(loans.extend(conn, require_member(request), loan_id)))
