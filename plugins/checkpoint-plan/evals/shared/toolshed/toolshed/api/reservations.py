from toolshed import reservations
from toolshed.app import Response, require_member, route


@route("POST", "/items/<item_id>/reservation")
def reserve(conn, request, item_id):
    return Response(201, {"id": reservations.reserve(conn, require_member(request), item_id)})


@route("DELETE", "/reservations/<reservation_id>")
def cancel(conn, request, reservation_id):
    reservations.cancel(conn, require_member(request), reservation_id)
    return Response(204)
