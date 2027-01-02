import { readFile } from 'node:fs/promises';

// The tasks of a JSON file.
export async function readTasks(path) {
  const tasks = JSON.parse(await readFile(path, 'utf8'));
  if (!Array.isArray(tasks)) throw new Error(`Not a list of tasks: ${path}`);
  return tasks;
}
