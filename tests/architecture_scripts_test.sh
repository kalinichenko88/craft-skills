#!/usr/bin/env bash
# Runs the architecture skill's invariants.sh on repositories it builds: a grep
# check that finds a fetch outside the API client, in a file with a non-ASCII
# name, past a document that holds the same text; a pattern that starts with a
# dash; a pattern that looks like a shell command; an invariant with no Check:
# line, and one in a fenced example. Then the same file with CRLF line ends, at
# the root, from a subdirectory, with an untracked file and at a ref, and the
# calls that must exit 2. A second repository holds the debt lists, the data
# files, and the lines and files checks of an earlier version, which do not run.

# shellcheck disable=SC2016 # the backticks are Markdown's
set -eu

# shellcheck source=tests/architecture_harness.sh
. "$(dirname "$0")/architecture_harness.sh"

repo=$tmp/repo
new_repo "$repo"
mkdir -p "$repo/src/api" "$repo/src/feature" "$repo/src/styles" "$repo/docs"
echo 'export const get = (u) => fetch(u);' >"$repo/src/api/client.ts"
printf '%s\n' "import { get } from '../api/client';" "const r = fetch('/list');" >"$repo/src/feature/list.ts"
echo "fetch('/order');" >"$repo/src/feature/заказ.ts"
echo 'fetch( in a document' >"$repo/src/notes.md"
echo '.x { -webkit-box: 1; }' >"$repo/src/styles/a.css"
cat >"$repo/docs/ARCHITECTURE.md" <<'EOF'
# Architecture

```markdown
- **I-9.** An example in a fence.
  Check: grep `nothing` in `src/`.
```

## Invariants

- **I-1.** Only `src/api/client.ts` calls `fetch`.
  Check: grep `fetch\(` in `src/` except `src/api/client.ts`.
  ADR: 0001.
- **I-2.** No vendor prefix in styles.
  Check: grep `-webkit-` in `src/styles/`.
- **I-3.** A pattern is never a command.
  Check: grep `$(touch pwned)` in `src/`.
- **I-4.** Modules talk through their index files.
EOF
commit "$repo" 'add the tree'

want=$(printf '%s\n' 'I-1 FAIL' \
  "  src/feature/list.ts:2:const r = fetch('/list');" \
  "  src/feature/заказ.ts:1:fetch('/order');" \
  'I-2 FAIL' '  src/styles/a.css:1:.x { -webkit-box: 1; }' \
  'I-3 PASS' 'I-4 review only')
run "$repo"
check 'the working tree' "1 $want" "$code $out"
[ ! -e "$repo/pwned" ] && [ ! -e "$repo/src/pwned" ] || fail 'a pattern ran as a command'

run "$repo/src"
check 'a subdirectory' "1 $want" "$code $out"

awk '{ printf "%s\r\n", $0 }' "$repo/docs/ARCHITECTURE.md" >"$tmp/crlf"
cp "$tmp/crlf" "$repo/docs/ARCHITECTURE.md"
run "$repo"
check 'CRLF' "1 $want" "$code $out"
git -C "$repo" checkout -q -- .

mv "$repo/docs/ARCHITECTURE.md" "$repo/ARCHITECTURE.md"
run "$repo"
check 'the root file' "1 $want" "$code $out"
mv "$repo/ARCHITECTURE.md" "$repo/docs/ARCHITECTURE.md"

echo 'fetch(n);' >"$repo/src/feature/new.ts"
run "$repo"
check 'an untracked file' "1 $(printf '%s\n' 'I-1 FAIL' \
  "  src/feature/list.ts:2:const r = fetch('/list');" \
  '  src/feature/new.ts:1:fetch(n);' \
  "  src/feature/заказ.ts:1:fetch('/order');" \
  'I-2 FAIL' '  src/styles/a.css:1:.x { -webkit-box: 1; }' \
  'I-3 PASS' 'I-4 review only')" "$code $out"
run "$repo" HEAD
check 'a ref' "1 $want" "$code $out"
rm "$repo/src/feature/new.ts"

empty=$tmp/empty
new_repo "$empty"
mkdir "$empty/src"
echo 'fetch(u);' >"$empty/src/a.ts"
commit "$empty" 'add a'
run "$empty"
check 'no file' '0 No architecture file in the working tree.' "$code $out"
run "$empty" HEAD
check 'no file at a ref' '0 No architecture file at HEAD.' "$code $out"

mkdir "$empty/docs"
# A line that the script cannot read leaves out only its own invariant: the
# run says why once for each such line, checks the invariants above and below
# it, and exits 2.
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`.' '- **I-2.** No fetch.' '  Check: grep fetch in src/' \
  '  debt `src/a.ts` until the split.' '- **I-3.** No fetch.' '  Check: grep `fetch\(` in `src/`.' >"$empty/docs/ARCHITECTURE.md"
# An AT of the person's environment does not reach the message.
AT='leak: ' run "$empty"
check 'a line it cannot read' "2 $(printf '%s\n' 'invariants.sh: I-2: cannot read: Check: grep fetch in src/' \
  'invariants.sh: I-2: cannot read: debt `src/a.ts` until the split.' 'I-1 FAIL' '  src/a.ts:1:fetch(u);' 'I-3 FAIL' \
  '  src/a.ts:1:fetch(u);')" "$code $err
$out"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `srcx/`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a typo in a path' '2 invariants.sh: I-1: no code file under srcx/' "$code $err"
# A check that cannot run stops only its own invariant: the run names the
# causes that it finds, runs the other checks, and exits 2. Git rejects a path
# in the listing and a pattern in the grep.
for c in 'grep `fetch\(` in `../x/`' 'grep `fetch(` in `src/`'; do
  printf '%s\n' '- **I-1.** No fetch.' "  Check: $c." '- **I-2.** No fetch.' '  Check: grep `fetch\(` in `src/`.' >"$empty/docs/ARCHITECTURE.md"
  run "$empty"
  check "git rejects: $c" "2 $(printf '%s\n' 'invariants.sh: I-1: git grep failed' 'I-2 FAIL' '  src/a.ts:1:fetch(u);')" \
    "$code $(grep '^invariants' <<<"$err")
$out"
done
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `lib/` `srcx/`.' '- **I-2.** No fetch.' '  Check: grep `fetch(` in `lib/`.' \
  '- **I-3.** No fetch.' '  Check: grep `fetch\(` in `src/`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'each cause, past the first' "2 $(printf '%s\n' 'invariants.sh: I-1: no code file under lib/' 'invariants.sh: I-1: no code file under srcx/' \
  'invariants.sh: I-2: no code file under lib/' 'invariants.sh: I-2: git grep failed' 'I-3 FAIL' '  src/a.ts:1:fetch(u);')" \
  "$code $(grep '^invariants' <<<"$err")
$out"

# A repository with no code file at all, as one that holds only Markdown
# before its first code (#265): a check of a path with no code file says "no
# code yet", and the run exits 0. Git still rejects a path or a pattern. From
# the first code file on, the path with no code file is an error again.
md=$tmp/md
new_repo "$md"
mkdir "$md/docs"
printf '%s\n' '- **I-1.** Nothing in apps/ calls eval.' '  Check: grep `eval\(` in `apps/`.' \
  '- **I-2.** Only apps/api calls fetch.' '  Check: grep `fetch\(` in `apps/` except `apps/api/`.' \
  '- **I-3.** A folder of apps/ holds at most 10 code files.' '  Check: files 10 in `apps/`.' \
  '- **I-4.** Modules talk through their index files.' >"$md/docs/ARCHITECTURE.md"
echo '# A plan' >"$md/README.md"
commit "$md" 'add the docs'
want=$(printf '%s\n' 'I-1 no code yet' 'I-2 no code yet' 'I-3 size check, not run' 'I-4 review only')
run "$md"
check 'no code yet' "0 $want" "$code $err$out"
run "$md" HEAD
check 'no code yet at a ref' "0 $want" "$code $err$out"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch(` in `apps/`.' '- **I-2.** No fetch.' '  Check: grep `fetch\(` in `../x/`.' \
  '- **I-3.** No fetch.' '  Check: grep `fetch\(` in `apps/`.' >"$md/docs/ARCHITECTURE.md"
run "$md"
check 'no code yet, and git rejects' "2 $(printf '%s\n' 'invariants.sh: I-1: git grep failed' 'invariants.sh: I-2: git grep failed' 'I-3 no code yet')" \
  "$code $(grep '^invariants' <<<"$err")
$out"
mkdir "$md/scripts"
echo 'echo hi' >"$md/scripts/a.sh"
git -C "$md" checkout -q -- docs
run "$md"
check 'the first code file' "2 $(printf '%s\n' 'invariants.sh: I-1: no code file under apps/' 'invariants.sh: I-2: no code file under apps/' \
  'I-3 size check, not run' 'I-4 review only')" "$code $err
$out"

# A debt line belongs to the Check: line of its invariant wherever it stands
# in the block after it. A line that the script would drop changes what a
# check means, so the run leaves its invariant out: a debt line with no
# Check: line, and a Check: line that a person or a formatter wrapped.
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`.' \
  '  ADR: 0001.' '' '  debt `src/a.ts`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a debt line after the ADR line' "0 $(printf '%s\n' 'I-1 PASS' '  debt src/a.ts:1:fetch(u);')" "$code $out"
printf '%s\n' '- **I-1.** No fetch.' '  debt `src/a.ts`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a debt line with no Check: line' '2 invariants.sh: I-1: cannot read: debt `src/a.ts`.' "$code $err"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`' '  `lib/` except `src/a.ts`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a Check: line that wraps at a path' '2 invariants.sh: I-1: cannot read: `lib/` except `src/a.ts`.' "$code $err"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`' '  except `src/a.ts`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a Check: line that wraps at except' '2 invariants.sh: I-1: cannot read: except `src/a.ts`.' "$code $err"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`,' '  `lib/` (the legacy part).' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a Check: line that wraps before words' '2 invariants.sh: I-1: cannot read: `lib/` (the legacy part).' "$code $err"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`.' '  debt `src/a.ts` until the split.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a debt line with words after its path' '2 invariants.sh: I-1: cannot read: debt `src/a.ts` until the split.' "$code $err"

# Prose is not a check: a wrapped sentence that starts with "debt", and one
# right after a Check: line that starts with "in".
printf '%s\n' '- **I-1.** No fetch, and the' '  debt is described in prose.' \
  '  Check: grep `fetch\(` in `src/` debt `src/a.ts`.' '  in the meantime the client wraps it.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'prose that starts with debt or in' "0 $(printf '%s\n' 'I-1 PASS' '  debt src/a.ts:1:fetch(u);')" "$code $out"

# A line with no indent ends the invariant. A Check: or debt line there, or
# a list line right after a Check: line, which Markdown reads as its wrap,
# cuts that invariant short: the run leaves it out, and checks the next one.
# After a blank line or another line, a list line is prose.
for c in 'Check: grep `fetch\(` in `src/`.|a Check: line outside an invariant, after I-1: Check: grep `fetch\(` in `src/`.' \
  'Check: lines 1 in `src/`.|a Check: line outside an invariant, after I-1: Check: lines 1 in `src/`.' \
  '  Check: grep `fetch\(` in `src/`.;debt `src/a.ts`.|a debt line outside an invariant, after I-1: debt `src/a.ts`.' \
  '  Check: grep `fetch\(` in `src/`;`lib/`.|I-1: cannot read: `lib/`.' \
  '  Check: grep `fetch\(` in `src/`;except `src/a.ts`.|I-1: cannot read: except `src/a.ts`.'; do
  IFS=';' read -r -a lines <<<"${c%%|*}"
  printf '%s\n' '- **I-1.** No fetch.' "${lines[@]}" '- **I-2.** No fetch.' '  Check: grep `fetch\(` in `src/`.' >"$empty/docs/ARCHITECTURE.md"
  run "$empty"
  check "a line with no indent: ${c%%|*}" "2 invariants.sh: ${c#*|}
$(printf '%s\n' 'I-2 FAIL' '  src/a.ts:1:fetch(u);')" "$code $err
$out"
done
for gap in '' 'See the ADR.'; do
  printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`.' "$gap" '`src/a.ts` is the old client.' \
    >"$empty/docs/ARCHITECTURE.md"
  run "$empty"
  check "prose with no indent after '$gap'" "1 $(printf '%s\n' 'I-1 FAIL' '  src/a.ts:1:fetch(u);')" "$code $out"
done

# A Check: line with no invariant above it would never run: a * bullet, or the
# period outside the bold.
printf '%s\n' '* **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'a Check: line outside an invariant' \
  '2 invariants.sh: a Check: line outside an invariant: Check: grep `fetch\(` in `src/`.' "$code $err"

# An except path that covers each code file of the check leaves it nothing to
# read, as a typo does.
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/` except `src/`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'an except path over the whole check' '2 invariants.sh: I-1: no code file under src/' "$code $err"
# A finding cites an invariant by its number, so the run leaves out both
# invariants with one number.
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/`.' '- **I-1.** No fetch again.' \
  '  Check: grep `fetch\(` in `src/`.' '- **I-2.** No fetch.' '  Check: grep `fetch\(` in `src/`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'two invariants with one number' "2 invariants.sh: I-1: a second invariant with this number, at line 3
$(printf '%s\n' 'I-2 FAIL' '  src/a.ts:1:fetch(u);')" "$code $err
$out"

# An empty code file is a code file: a path that holds only one is no typo.
mkdir "$empty/src/new"
: >"$empty/src/new/b.ts"
printf '%s\n' '- **I-1.** No fetch.' '  Check: grep `fetch\(` in `src/new/`.' >"$empty/docs/ARCHITECTURE.md"
run "$empty"
check 'an empty code file' '0 I-1 PASS' "$code $err$out"
rm -r "$empty/src/new"

# Without the debt skill beside it, the script cannot tell code from data.
mkdir -p "$tmp/alone/scripts"
cp "$inv" "$tmp/alone/scripts/"
code=0
out=$(cd "$empty" && bash "$tmp/alone/scripts/invariants.sh" 2>"$tmp/err") || code=$?
check 'no debt skill beside it' "2 invariants.sh: the debt skill's data.ere is not beside this skill" "$code $(cat "$tmp/err")"
# Without checks.awk beside it, the script cannot read the architecture file:
# a check that did not run, not a failed invariant.
mkdir -p "$tmp/half/architecture/scripts" "$tmp/half/debt/scripts"
cp "$inv" "$tmp/half/architecture/scripts/"
cp "$root/skills/debt/scripts/data.ere" "$tmp/half/debt/scripts/"
code=0
out=$(cd "$empty" && bash "$tmp/half/architecture/scripts/invariants.sh" 2>"$tmp/err") || code=$?
check 'no checks.awk beside it' '2 invariants.sh: checks.awk is not beside this script' "$code $(cat "$tmp/err")"

# Debt lists: a file and a folder that are known debt, a debt path that no
# longer breaks its check, and a document, recorded data, a log, a JSONC config
# and license files, which are not code. A lines or a files check of an earlier
# version does not run and fails nothing (#643): with its debt list, on lines of
# its own too, and with a line that no version could read.
repo2=$tmp/repo2
new_repo "$repo2"
mkdir -p "$repo2/src/legacy" "$repo2/src/recordings" "$repo2/docs"
for f in recordings/session.jsonl server.log wrangler.jsonc LICENSE NOTICE COPYING notes.md; do echo 'fetch(x);' >"$repo2/src/$f"; done
printf '%s\n' 'const x = 1;' 'fetch(x);' >"$repo2/src/legacy/report.ts"
cat >"$repo2/docs/ARCHITECTURE.md" <<'EOF'
- **I-1.** No `fetch` outside the API client.
  Check: grep `fetch\(` in `src/` debt `src/legacy/report.ts`
  debt `src/legacy/old.ts`.
- **I-2.** The same, with the folder as debt.
  Check: grep `fetch\(` in `src/` debt `src/legacy/`.
- **I-3.** No code file in `src/` has more than 1 line.
  Check: lines 1 in `src/` debt `src/legacy/old.ts`
  debt `src/legacy/gone.ts` until the split.
- **I-4.** No folder in `gone/` holds more than 0 code files of its own.
  Check: files none in gone
- **I-5.** No `const`.
  Check: grep `const` in `src/`.
EOF
commit "$repo2" 'add the tree'
run "$repo2"
check 'debt, data and size checks' "1 $(printf '%s\n' 'I-1 PASS' '  debt src/legacy/report.ts:2:fetch(x);' \
  '  no longer debt src/legacy/old.ts' 'I-2 PASS' '  debt src/legacy/report.ts:2:fetch(x);' \
  'I-3 size check, not run' 'I-4 size check, not run' \
  'I-5 FAIL' '  src/legacy/report.ts:1:const x = 1;')" "$code $err$out"
# A kind that no version knows is a typo, not a size check.
printf '%s\n' '- **I-1.** a' '  Check: grpe `fetch\(` in `src/`.' >"$repo2/docs/ARCHITECTURE.md"
run "$repo2"
check 'an unknown kind of check' '2 invariants.sh: I-1: cannot read: Check: grpe `fetch\(` in `src/`.' "$code $err$out"

# A second Check: line in the invariant of a size check would never run.
printf '%s\n' '- **I-1.** a' '  Check: lines 1 in `src/`.' '  Check: grep `fetch\(` in `src/`.' >"$repo2/docs/ARCHITECTURE.md"
run "$repo2"
check 'a grep check after a size check' '2 invariants.sh: I-1: cannot read: Check: grep `fetch\(` in `src/`.' "$code $err$out"

run "$repo" nosuchref
check 'not a commit' '2 invariants.sh: not a commit: nosuchref' "$code $err"
run "$repo" a b
check 'usage' '2 usage: invariants.sh [--new-since <base>] [ref]' "$code $err"

echo 'architecture_scripts_test: ok'
