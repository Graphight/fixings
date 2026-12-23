import re
from dataclasses import dataclass, field

from toolshed.db import transaction

ROUTES = []


class ApiError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


@dataclass
class Request:
    method: str
    path: str
    member: dict | None = None
    query: dict = field(default_factory=dict)
    body: dict = field(default_factory=dict)


@dataclass
class Response:
    status: int
    body: object = None


def route(method, path):
    pattern = re.compile(re.sub(r"<(\w+)>", r"(?P<\1>\\d+)", path) + r"\Z")

    def register(handler):
        ROUTES.append((method, pattern, handler))
        return handler

    return register


def require_member(request):
    if request.member is None:
        raise ApiError(401, "sign in first")
    return request.member


def require_staff(request):
    if not require_member(request)["staff"]:
        raise ApiError(403, "staff only")
    return request.member


def text_from(body, name, longest=200):
    value = body.get(name)
    if not isinstance(value, str) or not value.strip():
        raise ApiError(400, f"{name} is required")
    if len(value.strip()) > longest:
        raise ApiError(400, f"{name} is longer than {longest} characters")
    return value.strip()


def dispatch(conn, request):
    for method, pattern, handler in ROUTES:
        match = pattern.match(request.path)
        if match and method == request.method:
            try:
                with transaction(conn):
                    return handler(conn, request, **{name: int(value) for name, value in match.groupdict().items()})
            except ApiError as error:
                return Response(error.status, {"error": error.message})
    return Response(404, {"error": "no such page"})
