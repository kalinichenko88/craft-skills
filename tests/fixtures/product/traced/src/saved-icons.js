import { readdirSync, readFileSync } from 'node:fs';

const folder = new URL('../data/icons/', import.meta.url);

// The icons that a person saved from the brands' own sites, by domain.
export const savedIcons = new Map(
  readdirSync(folder)
    .filter((file) => file.endsWith('.svg'))
    .map((file) => [file.slice(0, -'.svg'.length), readFileSync(new URL(file, folder))]),
);
