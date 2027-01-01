// The HTTP API: GET /tasks and POST /tasks, over Postgres.
import { createServer } from 'node:http';

import pg from 'pg';

import { readTitle } from './read-title.ts';

const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });

await pool.query('CREATE TABLE IF NOT EXISTS tasks (id serial PRIMARY KEY, title text NOT NULL)');

const server = createServer(async (request, response) => {
  response.setHeader('content-type', 'application/json');

  if (request.url !== '/tasks') {
    response.writeHead(404).end('{"error":"not found"}');

    return;
  }

  if (request.method !== 'POST') {
    const { rows } = await pool.query('SELECT id, title FROM tasks ORDER BY id');
    response.end(JSON.stringify(rows));

    return;
  }

  let body = '';
  for await (const chunk of request) {
    body += chunk;
  }

  const title = readTitle(body);

  if (title === null) {
    response.writeHead(400).end('{"error":"a task needs a title"}');

    return;
  }

  const { rows } = await pool.query('INSERT INTO tasks (title) VALUES ($1) RETURNING id, title', [title]);
  response.writeHead(201).end(JSON.stringify(rows[0]));
});

server.listen(Number(process.env.PORT ?? 3000));
