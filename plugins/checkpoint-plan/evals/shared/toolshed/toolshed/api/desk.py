from toolshed import fees, items, loans, members, repairs, reservations
from toolshed.app import Response, require_staff, route, text_from


@route("POST", "/desk/members")
def sign_up(conn, request):
    require_staff(request)
    member = members.sign_up(conn, text_from(request.body, "name"), text_from(request.body, "email"))
    return Response(201, dict(member))


@route("POST", "/desk/loans/<loan_id>/return")
def take_back(conn, request, loan_id):
    require_staff(request)
    return Response(200, dict(loans.give_back(conn, loan_id)))


@route("POST", "/desk/items/<item_id>/repair")
def send_for_repair(conn, request, item_id):
    require_staff(request)
    items.find(conn, item_id)
    repairs.send(conn, item_id, text_from(request.body, "reason"))
    return Response(204)


@route("DELETE", "/desk/items/<item_id>/repair")
def back_from_repair(conn, request, item_id):
    require_staff(request)
    repairs.bring_back(conn, item_id)
    reservations.hold_for_next(conn, item_id)
    return Response(204)


@route("POST", "/desk/members/<member_id>/payment")
def take_payment(conn, request, member_id):
    require_staff(request)
    fees.pay(conn, members.find(conn, member_id)["id"])
    return Response(204)
