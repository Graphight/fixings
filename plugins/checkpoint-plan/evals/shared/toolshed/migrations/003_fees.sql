CREATE TABLE fees (
    id INTEGER PRIMARY KEY,
    member_id INTEGER NOT NULL REFERENCES members (id),
    loan_id INTEGER REFERENCES loans (id),
    amount INTEGER NOT NULL,
    charged_on TEXT NOT NULL,
    paid_on TEXT
);
