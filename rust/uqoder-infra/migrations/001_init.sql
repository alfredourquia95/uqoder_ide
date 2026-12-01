CREATE TABLE session (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    workspace_root TEXT NOT NULL,
    active_file TEXT,
    updated_at INTEGER NOT NULL
);

CREATE TABLE recent_file (
    path TEXT PRIMARY KEY,
    position INTEGER NOT NULL,
    opened_at INTEGER NOT NULL
);

CREATE TABLE setting (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

PRAGMA user_version = 1;
