CREATE TABLE users (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL CHECK (length(name) <= 256),
    email TEXT NOT NULL CHECK (length(email) <= 256),
    password TEXT NOT NULL CHECK (length(password) <= 256),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
) STRICT;