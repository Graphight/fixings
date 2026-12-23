CREATE TABLE members (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    card TEXT NOT NULL UNIQUE,
    staff INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE terms (
    id INTEGER PRIMARY KEY,
    member_id INTEGER NOT NULL REFERENCES members (id),
    starts_on TEXT NOT NULL,
    ends_on TEXT NOT NULL,
    price INTEGER NOT NULL
);

CREATE INDEX terms_by_member ON terms (member_id, ends_on);

CREATE TABLE items (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    category TEXT NOT NULL,
    maker TEXT,
    manual_url TEXT,
    replacement_price INTEGER NOT NULL,
    bought_on TEXT
);

CREATE TABLE loans (
    id INTEGER PRIMARY KEY,
    item_id INTEGER NOT NULL REFERENCES items (id),
    member_id INTEGER NOT NULL REFERENCES members (id),
    borrowed_on TEXT NOT NULL,
    due_on TEXT NOT NULL,
    extensions INTEGER NOT NULL DEFAULT 0,
    returned_on TEXT
);

CREATE UNIQUE INDEX one_open_loan ON loans (item_id) WHERE returned_on IS NULL;
