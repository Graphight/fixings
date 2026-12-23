CREATE TABLE makers (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    support_url TEXT
);

CREATE TABLE figures (
    month TEXT PRIMARY KEY,
    members INTEGER NOT NULL,
    loans INTEGER NOT NULL,
    income INTEGER NOT NULL
);
