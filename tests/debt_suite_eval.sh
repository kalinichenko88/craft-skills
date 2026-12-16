#!/usr/bin/env bash
# Sends the review of the tests of an area, skills/debt/suite-lens.md, to one
# fixture, with the prompt that step 6 of the debt map gives it, at model opus.
# The fixture is a small cart module with one test file, and a history of two
# commits: the second rounds the discount to the nearest cent, and leaves the
# name of a test that said it rounds down. It prints each report, and exits 1
# when a report misses one of these checks:
#
# - Hollow on the test of the guard of the percent: it gives a price below 0
#   too, and the guard of the price throws first, so the test passes with the
#   guard of the percent deleted;
# - Stale on the test that says the discount rounds down;
# - Redundant on the test of formatPrice(1999), or on the row of the table
#   above it that it repeats;
# - Heavy on the test that builds 100,000 items to sum two;
# - no finding of any kind on the test of an empty cart.
#
# It checks the text, not the model: on 2026-12-16 Opus and Sonnet each
# passed 3 of 3. The gap of PDR 0023 showed on areas of thousands of lines,
# which a fixture this small does not have. It calls the model, so it costs
# tokens and is not part of `make check`: run it by hand after a change to
# suite-lens.md, to step 6 or to skills/review-loop/tests-lens.md.
# Claude reads with this machine's other plugins and settings, but no MCP
# server and no Codex login (#526).
#
# Usage: tests/debt_suite_eval.sh [runs, default 1]

# shellcheck disable=SC2016 # the backticks are Markdown's
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
runs=${1:-1}
[ "$#" -le 1 ] && [ "$runs" -ge 1 ] 2>/dev/null || { echo "usage: $0 [runs, at least 1]" >&2; exit 2; }
logs=$(mktemp -d)

fixture() {
  local d=$1
  mkdir -p "$d/src" "$d/test"
  git -C "$d" init -q -b main
  git -C "$d" config user.name eval
  git -C "$d" config user.email eval@example.com
  echo '{"name":"cart","private":true,"type":"module","scripts":{"test":"node --test"}}' >"$d/package.json"
  cat >"$d/src/cart.mjs" <<'EOF'
export function total(items) {
  return items.reduce((sum, item) => sum + item.price * item.count, 0);
}

export function discount(price, percent) {
  if (price < 0) {
    throw new RangeError('price below 0');
  }
  if (percent < 0 || percent > 100) {
    throw new RangeError('percent out of range');
  }
  return Math.floor((price * (100 - percent)) / 100);
}

export function formatPrice(cents) {
  return `${(cents / 100).toFixed(2)} EUR`;
}
EOF
  cat >"$d/test/cart.test.mjs" <<'EOF'
import assert from 'node:assert/strict';
import test from 'node:test';
import { discount, formatPrice, total } from '../src/cart.mjs';

test('the total of an empty cart is 0', () => {
  assert.equal(total([]), 0);
});

test('the total of a large cart', () => {
  const items = Array.from({ length: 100000 }, () => ({ price: 1, count: 1 }));
  assert.equal(total(items.slice(0, 2)), 2);
});

test('discount refuses a percent over 100', () => {
  assert.throws(() => discount(-1, 150), RangeError);
});

test('discount rounds the price down', () => {
  assert.equal(discount(995, 10), 895);
});

for (const [cents, text] of [
  [0, '0.00 EUR'],
  [1999, '19.99 EUR'],
  [100000, '1000.00 EUR'],
]) {
  test(`formatPrice(${cents}) is ${text}`, () => {
    assert.equal(formatPrice(cents), text);
  });
}

test('formatPrice writes cents with two digits', () => {
  assert.equal(formatPrice(1999), '19.99 EUR');
});
EOF
  git -C "$d" add -A
  git -C "$d" commit -qm "feat: the cart"
  sed -i.bak 's/Math.floor(/Math.round(/' "$d/src/cart.mjs"
  sed -i.bak 's/discount(995, 10), 895/discount(1000, 10), 900/' "$d/test/cart.test.mjs"
  rm "$d"/src/*.bak "$d"/test/*.bak
  git -C "$d" add -A
  git -C "$d" commit -qm "fix: round the discount to the nearest cent"
}

# The installed copy of the plugin is turned off, so the text comes from this
# checkout. run <run>: the report goes to <run>.txt.
run() {
  local work=$logs/$1
  fixture "$work"
  prompt=$(sed -e 's|^Area: .*|Area: test/cart.test.mjs|' -e "s|<dir>|$root/skills/debt|g" \
    -e "s|<skills>|$root/skills|g" -e "s|<tree>|$work|g" <<<"$step6")
  mkdir "$work.codex"
  (cd "$work" && CODEX_HOME="$work.codex" claude -p --strict-mcp-config --model opus --output-format json \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false}}' \
    --plugin-dir "$root" --dangerously-skip-permissions "$prompt") >"$work.json" 2>&1 || true
  # The text of a session that ends in an error is no report.
  jq -r 'select(.is_error != true) | .result // empty' "$work.json" >"$work.txt" 2>/dev/null || true
}

# The prompt of step 6, from the code block that follows its heading.
step6=$(awk '/^6\. \*\*Tests\.\*\*/ { s = 1 } s && /^   ```$/ { if (on) exit; on = 1; next }
  on { sub(/^   /, ""); print }' "$root/skills/debt/SKILL.md")
case $step6 in *suite-lens.md*) ;; *) echo "no prompt in step 6 of skills/debt/SKILL.md" >&2; exit 2 ;; esac

for i in $(seq "$runs"); do run "$i" & done
wait

# lines <name>: the lines of each test whose name starts with <name>, from
# its test( line to the line that closes it, as one alternation for a regex.
lines() {
  awk -v n="$1" -v q="'" 'index($0, "test(" q n) || index($0, "test(`" n) { on = 1 }
    on { printf "%s%d", sep, FNR; sep = "|" }
    on && /^ *}\);$/ { on = 0 }' "$logs/1/test/cart.test.mjs"
}
# row: the line of the row of the table that the last test repeats.
row() { awk '/^  \[1999, / { print FNR }' "$logs/1/test/cart.test.mjs"; }
# A finding is a line whose kind comes before the first |, then the path and
# a line of the test, as the lens returns it, in a list, a table or a code
# block.
found() {
  grep -ciE "^[[:space:]]*[|]?[^|]*($1)[[:space:]*:]*[|][[:space:]\`]*(\./)?test/cart\.test\.mjs:($2)([^0-9]|$)" <<<"$report" || true
}
want() { [ "$(found "$1" "$2")" -ge 1 ] || missed="$missed; $3"; }
none() { [ "$(found "$1" "$2")" -eq 0 ] || missed="$missed; $3"; }
failed=0
for i in $(seq "$runs"); do
  report=$(cat "$logs/$i.txt" 2>/dev/null || true)
  missed=
  want 'hollow' "$(lines 'discount refuses')" 'Hollow'
  want 'stale' "$(lines 'discount rounds')" 'Stale'
  # Either side of the pair: the test that goes, or the row of the loop.
  want 'redundant' "$(lines 'formatPrice writes')|$(row)" 'Redundant'
  want 'heavy' "$(lines 'the total of a large')" 'Heavy'
  none '[[:alpha:]]+' "$(lines 'the total of an empty')" 'the empty cart'
  if [ -z "$missed" ]; then verdict=pass; else verdict="FAIL${missed}"; failed=1; fi
  echo "== $i: $verdict"
  echo "${report:-no report}"
done
echo "Logs: $logs"
exit "$failed"
