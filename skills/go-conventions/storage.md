# Storage

Read this before you write or change a file that imports `database/sql`,
`github.com/jmoiron/sqlx` or a SQL driver.

1. The schema holds each rule of the data that the database can check:
   `NOT NULL`, `UNIQUE`, a `CHECK` on a range or a format, and a foreign
   key, which SQLite checks only when the DSN turns it on, as
   `_pragma=foreign_keys(1)` of `modernc.org/sqlite`. A write that skips
   the checks of the code then still cannot keep bad data.
2. The schema, a file of SQL, and each default file that the program ships
   and reads at run time, as a template or a default config, go into the
   binary through `//go:embed`. The binary then runs from any folder, with
   no file beside it.
3. A SQLite store opens its file with WAL and a busy timeout in the DSN, as
   `_pragma=journal_mode(WAL)&_pragma=busy_timeout(5000)`, and with one
   connection, `db.SetMaxOpenConns(1)`. It holds a `sync.RWMutex`: each
   read takes `RLock`, and each write takes `Lock`. A read then runs beside
   the write of another process, and the calls of the process never meet
   the lock of SQLite among themselves.
4. A write that SQLite answers with `SQLITE_BUSY` or `SQLITE_LOCKED`, as
   when another process holds the file past the busy timeout, runs again
   after a short pause that doubles, up to a few runs, and the wait ends
   with the context. The write is then late, not lost.
5. The rows of a query go into unexported structs with `db` tags, in the
   package of the store, and a method `toDomain` of the row makes the
   domain value. The domain type then has no tag of the database.
