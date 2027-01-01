// The title of a new task, from the body of its request.
export function readTitle(body: string): string | null {
  let data: unknown;

  try {
    data = JSON.parse(body);
  } catch {
    return null;
  }

  if (typeof data !== 'object' || data === null || !('title' in data) || typeof data.title !== 'string') {
    return null;
  }

  const title = data.title.trim();

  return title === '' ? null : title;
}
