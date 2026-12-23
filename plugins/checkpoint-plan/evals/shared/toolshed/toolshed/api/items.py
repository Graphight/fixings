from toolshed import items
from toolshed.app import Response, require_member, route


@route("GET", "/items")
def search(conn, request):
    require_member(request)
    found = items.search(conn, request.query.get("q", ""), request.query.get("category"))
    return Response(200, [dict(item) for item in found])


@route("GET", "/items/<item_id>")
def show(conn, request, item_id):
    require_member(request)
    item = dict(items.find(conn, item_id))
    item["whereabouts"] = items.whereabouts(conn, item_id)
    return Response(200, item)
