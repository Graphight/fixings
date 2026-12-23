CREATE TABLE reservations (
    id INTEGER PRIMARY KEY,
    item_id INTEGER NOT NULL REFERENCES items (id),
    member_id INTEGER NOT NULL REFERENCES members (id),
    made_on TEXT NOT NULL,
    ready_on TEXT,
    UNIQUE (item_id, member_id)
);
