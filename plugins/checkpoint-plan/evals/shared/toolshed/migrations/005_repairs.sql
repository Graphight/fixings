CREATE TABLE repairs (
    id INTEGER PRIMARY KEY,
    item_id INTEGER NOT NULL REFERENCES items (id),
    reason TEXT NOT NULL,
    sent_on TEXT NOT NULL,
    back_on TEXT
);
