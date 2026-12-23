# Toolshed

The backend of a tool library: members borrow drills, ladders and sewing machines from one shed and bring them back. Python standard library and SQLite only. Money is whole pence, dates are `YYYY-MM-DD`.

| Route | Who | Does |
| --- | --- | --- |
| `GET /account` | member | show their membership, loans and fees |
| `POST /account/renewal` | member | buy another year |
| `GET /items` | member | search the catalogue |
| `GET /items/<id>` | member | show one item |
| `POST /items/<id>/loan` | member | borrow an item |
| `POST /loans/<id>/extension` | member | keep an item another week |
| `POST /items/<id>/reservation` | member | queue for an item that is out |
| `DELETE /reservations/<id>` | member | leave the queue |
| `POST /desk/members` | staff | sign up a member |
| `POST /desk/loans/<id>/return` | staff | take an item back |
| `POST /desk/items/<id>/repair` | staff | send an item for repair |
| `DELETE /desk/items/<id>/repair` | staff | put it back on the shelf |
| `POST /desk/members/<id>/payment` | staff | record a fee being paid |

Run the tests with `python3 -m unittest discover -t . tests`. The jobs are described in `docs/operations.md`.
