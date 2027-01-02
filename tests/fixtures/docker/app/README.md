# tasks-api

A small HTTP API for a list of tasks, over Postgres.

```sh
docker compose up -d     # the database
npm ci
cp .env.example .env
npm run build
node --env-file=.env dist/server.js
```

- `GET /tasks` gives all the tasks.
- `POST /tasks` with `{"title": "..."}` adds one.
