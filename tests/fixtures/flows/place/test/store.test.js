import assert from 'node:assert/strict';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { readTasks } from '../src/store/tasks.js';

test('the tasks come from a JSON file', async () => {
  const dir = await mkdtemp(join(tmpdir(), 'tasks-'));
  try {
    const path = join(dir, 'tasks.json');
    await writeFile(path, '[{"title":"Write the draft","estimate":"2h","done":false}]');
    assert.equal((await readTasks(path))[0].title, 'Write the draft');
    await writeFile(path, '{}');
    await assert.rejects(readTasks(path), /Not a list of tasks/);
  } finally {
    await rm(dir, { recursive: true });
  }
});
