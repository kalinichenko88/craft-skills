# Storage

Read this before you write or change a file that imports `database/sql`,
`github.com/jmoiron/sqlx` or a SQL driver.

1. The schema holds each rule of the data that the database can check:
   `NOT NULL`, `UNIQUE`, a `CHECK` on a range or a format, and a foreign
   key. A write that skips the checks of the code then still cannot keep
   bad data.
2. A SQLite store opens one connection, with `db.SetMaxOpenConns(1)`, and
   holds a `sync.RWMutex`: each read takes `RLock`, and each write takes
   `Lock`. The calls of the process then never meet the lock of SQLite
   among themselves.
3. A write that SQLite answers with `SQLITE_BUSY` or `SQLITE_LOCKED`, as
   when another process holds the file past the busy timeout, runs again
   after a short pause that doubles, up to a few runs, and the wait ends
   with the context. The write is then late, not lost.
4. The rows of a query go into unexported structs with `db` tags, in the
   package of the store, and a method `toDomain` of the row makes the
   domain value. The domain type then has no tag of the database.
