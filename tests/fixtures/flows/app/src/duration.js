// The minutes of an estimate, as "1h 30m".
export function parseDuration(text) {
  const parts = /^(?=.)(?:(\d+(?:\.\d+)?)h)?(?: ?(\d+)m)?$/.exec(text);
  if (!parts) throw new Error(`Not an estimate: ${text}`);
  return Math.round(Number(parts[1] ?? 0) * 60) + Number(parts[2] ?? 0);
}

export function formatDuration(minutes) {
  return `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
}
