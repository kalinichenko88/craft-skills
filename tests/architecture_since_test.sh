#!/usr/bin/env bash
# Runs the architecture skill's invariants.sh --new-since on a repository it
# builds, commit by commit: a base with no architecture file, a branch that
# renames and adds hits under rules it keeps, a branch that changes its rules,
# and a base file that the script cannot read. A second repository holds a check
# with a narrower path at the base, and a commit that git cannot read.

# shellcheck disable=SC2016 # the backticks are Markdown's
set -eu

# shellcheck source=tests/architecture_harness.sh
. "$(dirname "$0")/architecture_harness.sh"

# --new-since: a file renamed with no edit stays old, a hit that the branch
# adds to an old file or in a new one is new, a known debt that grows is new
# debt, and a file that moves into the checked folder is new. The base has the
# same rules, with the old name of the renamed debt file. The commit before it
# has no architecture file, so against it each hit is new.
repo3=$tmp/repo3
new_repo "$repo3"
mkdir -p "$repo3/src/api" "$repo3/src/feature" "$repo3/src/legacy" "$repo3/tools" "$repo3/docs"
echo 'export const get = (u) => fetch(u);' >"$repo3/src/api/client.ts"
printf '%s\n' 'const x = 1;' 'fetch(u);' >"$repo3/src/feature/a.ts"
seq 11 >"$repo3/src/legacy/report.ts"
echo 'fetch(x);' >>"$repo3/src/legacy/report.ts"
printf '%s\n' 'todo(1);' 2 3 4 >"$repo3/src/legacy/grow.ts"
printf '%s\n' 'todo(5);' 6 7 8 >"$repo3/tools/migrate.ts"
commit "$repo3" 'add the code'
first=$(git -C "$repo3" rev-parse HEAD)
cat >"$tmp/rules" <<'EOF'
- **I-1.** Only `src/api/client.ts` calls `fetch`.
  Check: grep `fetch\(` in `src/` except `src/api/client.ts` debt `src/legacy/report.ts`.
- **I-2.** Nothing calls `todo`.
  Check: grep `todo\(` in `src/`
  debt `src/legacy/grow.ts`.
- **I-3.** No code file in `src/` has more than 10 lines.
  Check: lines 10 in `src/` debt `src/legacy/report.ts`.
EOF
cp "$tmp/rules" "$repo3/docs/ARCHITECTURE.md"
commit "$repo3" 'add the rules'
base=$(git -C "$repo3" rev-parse HEAD)
run "$repo3" --new-since "$first" "$base"
check 'no file at the base' "1 $(printf '%s\n' 'I-1 FAIL' '  new src/feature/a.ts:2:fetch(u);' \
  '  new debt src/legacy/report.ts:12:fetch(x);' \
  'I-2 PASS' '  new debt src/legacy/grow.ts:1:todo(1);' 'I-3 size check, not run')" "$code $out"
check 'no file at the base, on stderr' "invariants.sh: at $first: no architecture file, so each hit is new" "$err"
mkdir -p "$repo3/src/cli"
git -C "$repo3" mv src/legacy/report.ts src/legacy/summary.ts
git -C "$repo3" mv tools/migrate.ts src/cli/migrate.ts
echo 'todo(9);' >>"$repo3/src/legacy/grow.ts"
echo 'fetch(u);' >>"$repo3/src/feature/a.ts"
echo 'fetch(v);' >"$repo3/src/feature/b.ts"
sed 's/report\.ts/summary.ts/' "$tmp/rules" >"$repo3/docs/ARCHITECTURE.md"
commit "$repo3" 'add the branch'
want=$(printf '%s\n' 'I-1 FAIL' \
  '  src/feature/a.ts:2:fetch(u);' \
  '  new src/feature/a.ts:3:fetch(u);' \
  '  new src/feature/b.ts:1:fetch(v);' \
  '  debt src/legacy/summary.ts:12:fetch(x);' \
  'I-2 FAIL' '  new src/cli/migrate.ts:1:todo(5);' \
  '  debt src/legacy/grow.ts:1:todo(1);' '  new debt src/legacy/grow.ts:5:todo(9);' \
  'I-3 size check, not run')
run "$repo3" --new-since "$base" HEAD
check 'new since the base' "1 $want" "$code $out"
# A run lists the code files of the branch once, whatever the count of checks,
# and those of the base never.
GIT_TRACE=$tmp/trace run "$repo3" --new-since "$base" HEAD
check 'one listing of the code files' 1 "$(grep -c 'built-in: git grep .* -l -e' "$tmp/trace")"
run "$repo3" --new-since "$base"
check 'new since the base, working tree' "1 $want" "$code $out"
run "$repo3" --new-since "$first" "$first"
check 'no file at the ref' "0 No architecture file at $first." "$code $out"

# A branch that changes its rules: I-1 loses its except path, I-2 takes a
# folder as debt, I-3 had a size check, and I-4 is new. A hit is new when the
# base does not have it with the same status: a file moved out from under a
# debt path is a hit outside the list now, and a file that failed is now debt.
mid=$(git -C "$repo3" rev-parse HEAD)
git -C "$repo3" mv src/cli/migrate.ts src/legacy/migrate.ts
git -C "$repo3" mv src/legacy/grow.ts src/feature/grow.ts
cat >"$repo3/docs/ARCHITECTURE.md" <<'EOF'
- **I-1.** Nothing calls `fetch`.
  Check: grep `fetch\(` in `src/` debt `src/legacy/summary.ts`.
- **I-2.** Nothing calls `todo`.
  Check: grep `todo\(` in `src/` debt `src/legacy/`.
- **I-3.** No line of `src/feature/` is only a 4.
  Check: grep `^4$` in `src/feature/`.
- **I-4.** No `const`.
  Check: grep `const` in `src/`.
EOF
commit "$repo3" 'change the rules'
run "$repo3" --new-since "$mid" HEAD
check 'changed rules' "1 $(printf '%s\n' 'I-1 FAIL' \
  '  new src/api/client.ts:1:export const get = (u) => fetch(u);' \
  '  src/feature/a.ts:2:fetch(u);' '  src/feature/a.ts:3:fetch(u);' '  src/feature/b.ts:1:fetch(v);' \
  '  debt src/legacy/summary.ts:12:fetch(x);' \
  'I-2 FAIL' '  new src/feature/grow.ts:1:todo(1);' '  new src/feature/grow.ts:5:todo(9);' \
  '  new debt src/legacy/migrate.ts:1:todo(5);' 'I-3 FAIL' '  new src/feature/grow.ts:4:4' \
  'I-4 FAIL' '  new src/api/client.ts:1:export const get = (u) => fetch(u);' \
  '  new src/feature/a.ts:1:const x = 1;')" "$code $out"

# A base file whose I-1 has a pattern that git rejects and whose I-2 the
# script cannot read: each hit of I-1 and I-2 is new, I-3 after them is
# compared as before, and stderr says why, at the base.
printf '%s\n' '- **I-1.** a' '  Check: grep `fetch(u` in `src/feature/`.' \
  '- **I-2.** b' '  Check: grep fetch in src/' \
  '- **I-3.** c' '  Check: grep `const` in `src/feature/`.' >"$repo3/docs/ARCHITECTURE.md"
commit "$repo3" 'break the rules'
printf '%s\n' '- **I-1.** a' '  Check: grep `fetch\(u\)` in `src/feature/`.' \
  '- **I-2.** b' '  Check: grep `fetch\(v\)` in `src/feature/`.' \
  '- **I-3.** c' '  Check: grep `const` in `src/feature/`.' >"$repo3/docs/ARCHITECTURE.md"
run "$repo3" --new-since HEAD
check 'a base file it cannot read' "1 $(printf '%s\n' 'I-1 FAIL' \
  '  new src/feature/a.ts:2:fetch(u);' '  new src/feature/a.ts:3:fetch(u);' \
  'I-2 FAIL' '  new src/feature/b.ts:1:fetch(v);' 'I-3 FAIL' '  src/feature/a.ts:1:const x = 1;')" "$code $out"
for line in 'invariants.sh: at HEAD: I-2: cannot read: Check: grep fetch in src/' \
  'invariants.sh: at HEAD: each hit of an invariant that the script did not read whole there is new' \
  'invariants.sh: at HEAD: I-1: git grep failed' 'invariants.sh: at HEAD: each hit of I-1 is new'; do
  grep -qxF "$line" <<<"$err" || fail "no line on stderr: $line" "$err"
done

# A base file whose I-2 holds, after its Check: line, a code fence that does
# not close: I-1 is compared, and I-2, which holds the fence, is not whole,
# as I-3 after it.
cp "$repo3/docs/ARCHITECTURE.md" "$tmp/head"
printf '%s\n' '- **I-1.** a' '  Check: grep `fetch\(u\)` in `src/feature/`.' \
  '- **I-2.** b' '  Check: grep `fetch\(v\)` in `src/feature/`.' '  ```text' \
  '- **I-3.** c' '  Check: grep `const` in `src/feature/`.' >"$repo3/docs/ARCHITECTURE.md"
commit "$repo3" 'open a fence'
cp "$tmp/head" "$repo3/docs/ARCHITECTURE.md"
run "$repo3" --new-since HEAD
check 'a base fence that does not close' "1 $(printf '%s\n' 'I-1 FAIL' \
  '  src/feature/a.ts:2:fetch(u);' '  src/feature/a.ts:3:fetch(u);' 'I-2 FAIL' \
  '  new src/feature/b.ts:1:fetch(v);' 'I-3 FAIL' '  new src/feature/a.ts:1:const x = 1;')" "$code $out"
grep -qxF 'invariants.sh: at HEAD: a code fence at line 5 does not close before line 6' <<<"$err" ||
  fail 'no line on stderr for the fence' "$err"

run "$repo3" --new-since nosuchref
check 'a base that is not a commit' '2 invariants.sh: not a commit: nosuchref' "$code $err"

# A check whose path at the base is narrower: a hit outside the base's path is
# new.
repo4=$tmp/repo4
new_repo "$repo4"
mkdir -p "$repo4/src/a" "$repo4/src/b" "$repo4/docs"
seq 3 >"$repo4/src/a/x.ts"
seq 3 >"$repo4/src/b/y.ts"
printf '%s\n' '- **I-1.** a' '  Check: grep `3` in `src/a/`.' >"$repo4/docs/ARCHITECTURE.md"
commit "$repo4" 'check src/a'
printf '%s\n' '- **I-1.** a' '  Check: grep `3` in `src/`.' >"$repo4/docs/ARCHITECTURE.md"
run "$repo4" --new-since HEAD
check 'a path that the base does not check' "1 $(printf '%s\n' 'I-1 FAIL' '  src/a/x.ts:3:3' '  new src/b/y.ts:3:3')" "$code $out"

# A corrupt blob: git grep fails on that commit, so each of its invariants
# stops, and against it as the base each hit is new. A lost blob does not do
# this: git grep leaves it out and exits 0.
seq 4 >"$repo4/src/b/z.ts"
commit "$repo4" 'add z'
lost=$(git -C "$repo4" rev-parse HEAD)
blob=$(git -C "$repo4" rev-parse HEAD:src/b/z.ts)
git -C "$repo4" rm -q src/b/z.ts
commit "$repo4" 'remove z'
obj=$repo4/.git/objects/${blob:0:2}/${blob:2}
chmod u+w "$obj"
echo corrupt >"$obj"
run "$repo4" "$lost"
check 'a commit that git cannot list' "2 " "$code $out"
grep -qxF 'invariants.sh: git grep failed' <<<"$err" || fail 'no line on stderr for the listing' "$err"
run "$repo4" --new-since "$lost" HEAD
check 'a base that git cannot read' "1 $(printf '%s\n' 'I-1 FAIL' '  new src/a/x.ts:3:3' '  new src/b/y.ts:3:3')" "$code $out"
grep -qxF "invariants.sh: at $lost: each hit of I-1 is new" <<<"$err" || fail 'no line on stderr for the base' "$err"

echo 'architecture_since_test: ok'
