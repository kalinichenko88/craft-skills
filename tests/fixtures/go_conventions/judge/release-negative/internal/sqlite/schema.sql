-- The table of the bookmarks. The store runs this file at each open, so it is safe to repeat.
CREATE TABLE IF NOT EXISTS bookmarks (
	id    INTEGER PRIMARY KEY AUTOINCREMENT, -- AUTOINCREMENT: no id comes back after a delete
	url   TEXT NOT NULL CHECK (url LIKE 'http://_%' OR url LIKE 'https://_%'),
	title TEXT NOT NULL,
	added DATETIME NOT NULL
);
