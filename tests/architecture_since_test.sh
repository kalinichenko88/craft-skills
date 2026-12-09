#!/usr/bin/env bash
# Runs the architecture skill's invariants.sh --new-since on a repository it
# builds, commit by commit: a base with no architecture file, a branch that
# renames and adds hits under rules it keeps, a branch that changes its rules,
# and a base file that the script cannot read. A second repository holds a
# subfolder of a debt folder in a files check.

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
mkdir -p "$repo3/src/api" "$repo3/src/feature" "$repo3/src/legacy" "$repo3/src/many" "$repo3/tools" "$repo3/docs"
echo 'export const get = (u) => fetch(u);' >"$repo3/src/api/client.ts"
printf '%s\n' 'const x = 1;' 'fetch(u);' >"$repo3/src/feature/a.ts"
seq 11 >"$repo3/src/legacy/report.ts"
echo 'fetch(x);' >>"$repo3/src/legacy/report.ts"
seq 11 >"$repo3/src/legacy/grow.ts"
for f in m1 m2 m3 m4; do echo 1 >"$repo3/src/many/$f.ts"; done
seq 15 >"$repo3/tools/migrate.ts"
commit "$repo3" 'add the code'
first=$(git -C "$repo3" rev-parse HEAD)
cat >"$tmp/rules" <<'EOF'
- **I-1.** Only `src/api/client.ts` calls `fetch`.
  Check: grep `fetch\(` in `src/` except `src/api/client.ts` debt `src/legacy/report.ts`.
- **I-2.** No code file in `src/` has more than 10 lines.
  Check: lines 10 in `src/` debt `src/legacy/report.ts`
  debt `src/legacy/grow.ts`.
- **I-3.** No folder in `src/` holds more than 3 code files of its own.
  Check: files 3 in `src/` debt `src/many/`.
EOF
cp "$tmp/rules" "$repo3/docs/ARCHITECTURE.md"
commit "$repo3" 'add the rules'
base=$(git -C "$repo3" rev-parse HEAD)
run "$repo3" --new-since "$first" "$base"
check 'no file at the base' "1 $(printf '%s\n' 'I-1 FAIL' '  new src/feature/a.ts:2:fetch(u);' \
  '  new debt src/legacy/report.ts:12:fetch(x);' \
  'I-2 PASS' '  new debt src/legacy/grow.ts 11' '  new debt src/legacy/report.ts 12' \
  'I-3 PASS' '  new debt src/many 4')" "$code $out"
check 'no file at the base, on stderr' "invariants.sh: at $first: no architecture file, so each hit is new" "$err"
mkdir -p "$repo3/src/cli"
git -C "$repo3" mv src/legacy/report.ts src/legacy/summary.ts
git -C "$repo3" mv tools/migrate.ts src/cli/migrate.ts
seq 14 >"$repo3/src/legacy/grow.ts"
echo 'fetch(u);' >>"$repo3/src/feature/a.ts"
echo 'fetch(v);' >"$repo3/src/feature/b.ts"
echo 1 >"$repo3/src/many/m5.ts"
sed 's/report\.ts/summary.ts/' "$tmp/rules" >"$repo3/docs/ARCHITECTURE.md"
commit "$repo3" 'add the branch'
want=$(printf '%s\n' 'I-1 FAIL' \
  '  src/feature/a.ts:2:fetch(u);' \
  '  new src/feature/a.ts:3:fetch(u);' \
  '  new src/feature/b.ts:1:fetch(v);' \
  '  debt src/legacy/summary.ts:12:fetch(x);' \
  'I-2 signal' '  new src/cli/migrate.ts 15' \
  '  new debt src/legacy/grow.ts 14' '  debt src/legacy/summary.ts 12' \
  'I-3 PASS' '  new debt src/many 5')
run "$repo3" --new-since "$base" HEAD
check 'new since the base' "1 $want" "$code $out"
# A run lists the code files of a commit once, whatever the count of checks:
# git grep -c runs once on the branch and once on the base.
GIT_TRACE=$tmp/trace run "$repo3" --new-since "$base" HEAD
check 'one listing of each commit' 2 "$(grep -c 'built-in: git grep .* -c -e' "$tmp/trace")"
run "$repo3" --new-since "$base"
check 'new since the base, working tree' "1 $want" "$code $out"
run "$repo3" --new-since "$first" "$first"
check 'no file at the ref' "0 No architecture file at $first." "$code $out"

# A branch that changes its rules: I-1 loses its except path, I-2 takes a
# folder as debt, and I-4 is new. A hit is new when the base does not have it
# with the same status: a file moved out from under a debt path is a hit
# outside the list now, and a file that failed is now debt.
mid=$(git -C "$repo3" rev-parse HEAD)
git -C "$repo3" mv src/cli/migrate.ts src/legacy/migrate.ts
git -C "$repo3" mv src/legacy/grow.ts src/feature/grow.ts
cat >"$repo3/docs/ARCHITECTURE.md" <<'EOF'
- **I-1.** Nothing calls `fetch`.
  Check: grep `fetch\(` in `src/` debt `src/legacy/summary.ts`.
- **I-2.** No code file in `src/` has more than 10 lines.
  Check: lines 10 in `src/` debt `src/legacy/`.
- **I-3.** No folder in `src/` holds more than 3 code files of its own.
  Check: files 3 in `src/` debt `src/many/`.
- **I-4.** No `const`.
  Check: grep `const` in `src/`.
EOF
commit "$repo3" 'change the rules'
run "$repo3" --new-since "$mid" HEAD
check 'changed rules' "1 $(printf '%s\n' 'I-1 FAIL' \
  '  new src/api/client.ts:1:export const get = (u) => fetch(u);' \
  '  src/feature/a.ts:2:fetch(u);' '  src/feature/a.ts:3:fetch(u);' '  src/feature/b.ts:1:fetch(v);' \
  '  debt src/legacy/summary.ts:12:fetch(x);' \
  'I-2 signal' '  new src/feature/grow.ts 14' '  new debt src/legacy/migrate.ts 15' \
  '  debt src/legacy/summary.ts 12' 'I-3 PASS' '  debt src/many 5' \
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

# In a files check, a debt folder is that folder only, at the base too: a
# subfolder of it past the limit is a hit at the base and stays old, and one
# that the branch adds is new.
repo4=$tmp/repo4
new_repo "$repo4"
mkdir -p "$repo4/src/a/old" "$repo4/src/a/new" "$repo4/docs"
for f in a1 a2 a3 a4 old/o1 old/o2 old/o3 old/o4; do echo 1 >"$repo4/src/a/$f.ts"; done
printf '%s\n' '- **I-1.** No folder holds more than 3 code files.' '  Check: files 3 in `src` debt `src/a`' >"$repo4/docs/ARCHITECTURE.md"
commit "$repo4" 'add the tree'
for f in n1 n2 n3 n4; do echo 1 >"$repo4/src/a/new/$f.ts"; done
run "$repo4" --new-since HEAD
check 'a subfolder of a debt folder' "0 $(printf '%s\n' 'I-1 signal' \
  '  new src/a/new 4' '  src/a/old 4' '  debt src/a 4')" "$code $out"

# A lines check whose path at the base is narrower: a hit outside the base's
# path is new.
repo5=$tmp/repo5
new_repo "$repo5"
mkdir -p "$repo5/src/a" "$repo5/src/b" "$repo5/docs"
seq 3 >"$repo5/src/a/x.ts"
seq 3 >"$repo5/src/b/y.ts"
printf '%s\n' '- **I-1.** a' '  Check: lines 2 in `src/a/`.' >"$repo5/docs/ARCHITECTURE.md"
commit "$repo5" 'check src/a'
printf '%s\n' '- **I-1.** a' '  Check: lines 2 in `src/`.' >"$repo5/docs/ARCHITECTURE.md"
run "$repo5" --new-since HEAD
check 'a path that the base does not check' "0 $(printf '%s\n' 'I-1 signal' '  src/a/x.ts 3' '  new src/b/y.ts 3')" "$code $out"

# A corrupt blob: git grep fails on that commit, so each of its invariants
# stops, and against it as the base each hit is new. A lost blob does not do
# this: git grep leaves it out and exits 0.
seq 4 >"$repo5/src/b/z.ts"
commit "$repo5" 'add z'
lost=$(git -C "$repo5" rev-parse HEAD)
blob=$(git -C "$repo5" rev-parse HEAD:src/b/z.ts)
git -C "$repo5" rm -q src/b/z.ts
commit "$repo5" 'remove z'
obj=$repo5/.git/objects/${blob:0:2}/${blob:2}
chmod u+w "$obj"
echo corrupt >"$obj"
run "$repo5" "$lost"
check 'a commit that git cannot list' "2 " "$code $out"
grep -qxF 'invariants.sh: git grep failed' <<<"$err" || fail 'no line on stderr for the listing' "$err"
run "$repo5" --new-since "$lost" HEAD
check 'a base that git cannot list' "0 $(printf '%s\n' 'I-1 signal' '  new src/a/x.ts 3' '  new src/b/y.ts 3')" "$code $out"
grep -qxF "invariants.sh: at $lost: each hit of I-1 is new" <<<"$err" || fail 'no line on stderr for the base' "$err"

echo 'architecture_since_test: ok'
