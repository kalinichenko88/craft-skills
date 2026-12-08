// countWords gives the number of words of a Markdown text, outside its
// fenced code blocks.
export function countWords(text: string): number {
  let inCode = false;
  let count = 0;
  for (const line of text.split('\n')) {
    if (line.trimStart().startsWith('```')) {
      inCode = !inCode;
      continue;
    }
    if (!inCode) count += line.split(/\s+/).filter(Boolean).length;
  }
  return count;
}
