import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { read, write, check } from './store.js';

const files = {
  '/': ['public/settings.html', 'text/html'],
  '/settings.js': ['public/settings.js', 'text/javascript'],
};

function send(res, code, type, body) {
  res.writeHead(code, { 'Content-Type': type });
  res.end(body);
}

export const server = createServer((req, res) => {
  if (req.url === '/api/settings' && req.method === 'GET') {
    return send(res, 200, 'application/json', JSON.stringify(read()));
  }
  if (req.url === '/api/settings' && req.method === 'PUT') {
    let raw = '';
    req.on('data', (chunk) => (raw += chunk));
    req.on('end', () => {
      const settings = JSON.parse(raw);
      const error = check(settings);
      if (error) return send(res, 400, 'application/json', JSON.stringify({ error }));
      write(settings);
      send(res, 200, 'application/json', JSON.stringify(settings));
    });
    return;
  }
  const file = files[req.url];
  if (!file) return send(res, 404, 'text/plain', 'not found');
  send(res, 200, file[1], readFileSync(new URL('../' + file[0], import.meta.url)));
});

if (process.argv[1] === new URL(import.meta.url).pathname) server.listen(3000);
