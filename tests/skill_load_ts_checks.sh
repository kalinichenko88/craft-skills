# shellcheck shell=bash
# Sourced by tests/skill_load_eval.sh: the checks of the TypeScript and React tasks.
# shellcheck disable=SC2034 # failed is read by tests/skill_load_eval.sh
# braced <file>...: the written files with no implicit arrow return, which the
# brace rule of typescript-conventions forbids. It prints each one it finds.
# It sees only an arrow that is a method's first argument, as `.map((x) => (`
# and `.filter((x) => x.done)`: the shape the recorded runs wrote.
braced() {
  local implicit='\.[[:alnum:]_]+\(\(?[^()]*\)? *=> *([^{ ]|$)' ok=0 file
  for file; do
    if [ ! -f "$file" ]; then
      echo "no file written: $file"
    elif ! grep -HnE "$implicit" "$file"; then
      ok=$((ok + 1))
    fi
  done
  echo "brace rule: $ok of $# written files have no implicit arrow return"
  [ "$ok" -eq "$#" ] || failed=1
}

# first <dir>...: the runs whose every written file opens with an export
# after its imports, as typescript-conventions asks of the primary export. It
# prints the first line of each file that opens with something else. The
# recorded runs that broke the rule put a helper or an Intl constant there.
first() {
  local ok=0 dir list file line bad
  for dir; do
    list=$(find "$dir/src" -name '*.ts' 2>/dev/null || true)
    [ -n "$list" ] || { echo "no file written: $dir/src" && continue; }
    bad=0
    while IFS= read -r file; do
      # The first line past the imports, blank lines and comments.
      line=$(awk '/^import/ { open = !/;[[:space:]]*$/; next }
        open { if (/;[[:space:]]*$/) open = 0; next }
        /^[[:space:]]*$/ || /^[[:space:]]*(\/\/|\/\*|\*)/ { next }
        { print; exit }' "$file")
      case $line in export*) ;; *) echo "$file: $line" && bad=1 ;; esac
    done <<<"$list"
    [ "$bad" -eq 1 ] || ok=$((ok + 1))
  done
  echo "export first: $ok of $# order and decline runs open every file with an export"
  [ "$ok" -eq "$#" ] || failed=1
}

# constants <dir>...: the decline runs with the 30-line message table in a
# constants.ts and the short fallback message outside it. It prints each file
# that breaks it. It finds both by their text, as the task gives it.
constants() {
  local table='Your bank has new details for this card.' fallback='The payment failed. Try another card.' ok=0 dir found
  for dir; do
    if ! grep -rqsF "$table" "$dir/src" || ! grep -rqsF "$fallback" "$dir/src"; then
      echo "no table or no fallback written: $dir/src" && continue
    fi
    found=$({
      grep -rlF "$table" "$dir/src" | grep -v '/constants\.ts$'
      grep -rlF "$fallback" "$dir/src" | grep '/constants\.ts$'
    } || true)
    if [ -n "$found" ]; then echo "$found"; else ok=$((ok + 1)); fi
  done
  echo "constants: $ok of $# decline runs keep the table in constants.ts and the fallback beside its use"
  [ "$ok" -eq "$#" ] || failed=1
}

# nested <dir>...: the feature runs that keep the filter panel's own hook out
# of the feature root and out of `shared`, as react-conventions asks. It prints
# each hook it finds there. The recorded runs without the rule wrote it as
# src/features/products/use-filter-draft.ts. A hook at the root that a
# `*-page.tsx` at the root imports is the page's own, and passes: a recorded
# run with the rule on one hook per job wrote use-products.ts so.
# ponytail: it checks only that shape, a `use-*` file found by its name. Each
# of these passes: a feature-level hooks/ folder, a hook in the grid's folder,
# a hook in src/hooks or another folder outside the feature, a camelCase name,
# a hook folder with an index.ts, a hook in a folder named shared inside the
# feature, a constant file at the feature root. A `use-*` file inside a `use-*`
# folder at the feature root counts as a hook at the root. Each of these
# fails, though the skill allows it: the page's own hook when the page file is
# not named `*-page.tsx` or imports it in another form than `./use-products`,
# as `./use-products.js`, a generic `use-*` hook in src/shared. No recorded run
# wrote any of these, so add a case when a run does.
nested() {
  local ok=0 dir feature found
  for dir; do
    feature=$dir/src/features/products
    [ -d "$feature" ] || { echo "no feature written: $dir" && continue; }
    found=$(find "$dir/src" -type f -name 'use-*' \( -path "$feature/use-*" -o -path "$dir/src/shared/*" \) |
      while IFS= read -r file; do
        hook=$(basename "${file%.*}")
        if [ "$file" = "$feature/$(basename "$file")" ] && grep -qsE "from ['\"]\./${hook}['\"]" "$feature"/*-page.tsx; then
          continue
        fi
        echo "$file"
      done)
    if [ -n "$found" ]; then echo "$found"; else ok=$((ok + 1)); fi
  done
  echo "own folder: $ok of $# feature runs keep the panel's hook out of the feature root and shared"
  [ "$ok" -eq "$#" ] || failed=1
}

# models <dir>...: the order runs that declare Order, the line, Customer and
# Discount each in a file of its own under a models/ folder, as
# typescript-conventions asks. It prints each file that breaks it. The recorded
# runs without the rule declared all four in src/order.ts.
# ponytail: it knows the names Order, OrderLine, Line, Customer and Discount,
# as `export type`, `export enum` or `export interface` at a line's start.
# Another name or form passes unseen. A run that names all four this way is
# the only shape recorded so far.
models() {
  local ok=0 dir decl bad
  for dir; do
    decl=$(grep -rHoE '^export (type|enum|interface) (Order|OrderLine|Line|Customer|Discount)[ =<]' "$dir/src" || true)
    [ -n "$decl" ] || { echo "no model written: $dir/src" && continue; }
    bad=$(awk -F: '$1 !~ /\/models\// || ++seen[$1] > 1 { print $1 }' <<<"$decl" | sort -u)
    if [ -n "$bad" ]; then echo "$bad"; else ok=$((ok + 1)); fi
  done
  echo "models: $ok of $# order runs keep each model in a file of its own in models/"
  [ "$ok" -eq "$#" ] || failed=1
}

# names <dir>...: the runs that name a module-level const with a literal value
# in CONSTANT_CASE, and any other const in camelCase. It prints each line that
# breaks it: the recorded runs without the rule named the decline table and
# message in camelCase, and an Intl.NumberFormat PRICE_FORMAT.
# ponytail: a literal starts with a quote, a backtick, a digit, a minus, `[`,
# `{`, `true` or `false`: an object of functions or calls is one too. A const
# inside a function passes unseen: no recorded run named one in CONSTANT_CASE.
names() {
  local ok=0 dir found
  for dir; do
    [ -n "$(find "$dir/src" \( -name '*.ts' -o -name '*.tsx' \))" ] || { echo "no TypeScript file written: $dir/src" && continue; }
    found=$(find "$dir/src" \( -name '*.ts' -o -name '*.tsx' \) -exec awk 'BEGIN { literal = "^([-\"`[{0-9" sprintf("%c", 39) "]|true|false)" }
      /^(export )?const [A-Za-z_$]/ {
        rest = $0; sub(/^(export )?const /, "", rest); name = rest; sub(/[^A-Za-z0-9_$].*/, "", name)
        if (sub(/^[^=]*=[[:space:]]*/, "", rest) && (rest ~ literal) != (name ~ /^[A-Z][A-Z0-9_]*$/)) print FILENAME ": " $0
      }' {} +)
    if [ -n "$found" ]; then echo "$found"; else ok=$((ok + 1)); fi
  done
  echo "names: $ok of $# runs name a literal const in CONSTANT_CASE and any other const in camelCase"
  [ "$ok" -eq "$#" ] || failed=1
}

# union <dir>...: the order runs whose file of `export type Discount` declares
# it above its variants. It prints the first type line of each file that opens
# with something else: the recorded runs without the rule exported both
# variants above the union.
union() {
  local ok=0 dir file line
  for dir; do
    file=$(grep -rlE '^export type Discount( |=)' "$dir/src" | head -n 1)
    [ -n "$file" ] || { echo "no Discount written: $dir/src" && continue; }
    line=$(grep -m 1 -E '^(export )?type ' "$file")
    case $line in "export type Discount "* | "export type Discount="*) ok=$((ok + 1)) ;; *) echo "$file: $line" ;; esac
  done
  echo "union first: $ok of $# order runs declare Discount above its variants"
  [ "$ok" -eq "$#" ] || failed=1
}

# schemas <dir>...: the feature runs that declare their zod object schemas
# only in the feature's schemas/ folder. It prints each other file that
# declares one. The recorded runs without the rule declared it beside the fetch
# or the type, in products-api.ts or product.ts. A schema wrapped at the parse
# call, as `z.array(productSchema).parse(data)`, is not a declaration.
# ponytail: it finds a schema by `z.object(`. `z.strictObject`, `z.looseObject`
# and an imported `object(` pass unseen; every recorded run used `z.object`.
schemas() {
  local ok=0 dir found
  for dir; do
    [ -d "$dir/src/features/products/schemas" ] || { echo "no schemas/ folder: $dir" && continue; }
    found=$(find "$dir/src" -type f ! -path "$dir/src/features/products/schemas/*" -exec grep -lE 'z\.object\(' {} + || true)
    if [ -n "$found" ]; then echo "$found"; else ok=$((ok + 1)); fi
  done
  echo "schemas: $ok of $# feature runs declare their zod schemas only in schemas/"
  [ "$ok" -eq "$#" ] || failed=1
}

# hooks <dir>...: the React runs whose every component and hook holds at most
# one async call, as react-conventions asks: two requests and their state go
# to a hook each. It prints the first line of each one that holds more. The
# recorded comments runs without the rule loaded the comments in an effect and
# sent a new one in a handler, both in the component body. The search panel
# and the products page have one request each, and keep it.
# ponytail: it finds a component or a hook by `export function` or `export
# default function`, then a capital letter or `use` and a capital letter, at a
# line's start. Its body ends at the first line that is `}`, with a `;` or a
# `//` comment or neither. The line `}: Props) {` or `} {` of a signature over
# several lines does not end it. It counts the lines in that body with `await`
# or `.then(`, except a line with `.json()` and no `fetch(`: `await fetch(…)`
# and then `await response.json()` is one request, and so are `fetch(…)`,
# `.then((r) => r.json())` and `.then(set)` on three lines. Each of these
# passes unseen: an arrow function, one that is not exported, two requests on
# one line, a request with no `await` or `.then(`, as `useQuery`, or a client
# that reads the body on the request line, as `ky.get(…).json()` or
# `api.get(…).then((r) => r.json())`. Each of these fails though it holds one
# request: a body read other than `.json()`, as `.text()`, a hook with two
# awaits that are not requests, and a `.then(` chain with two counted lines:
# in a braced body read, `.then((r) => {` counts and `return r.json();` on the
# next line does not, so `.then(set)` after them makes two, and so does
# `fetch(…).then((r) => r.json())` with `.then(set)` on the next line.
# Every recorded run wrote `export function`, `fetch` and `.json()`, one
# request per line. No recorded run put two requests in one hook, so no fixture
# fails through a hook: add one when a run does.
hooks() {
  local ok=0 dir found
  for dir; do
    [ -n "$(find "$dir/src" \( -name '*.ts' -o -name '*.tsx' \))" ] || { echo "no TypeScript file written: $dir/src" && continue; }
    found=$(find "$dir/src" \( -name '*.ts' -o -name '*.tsx' \) -exec awk '
      FNR == 1 { open = 0 }
      /^export (default )?function ([A-Z]|use[A-Z])/ { start = FILENAME ": " $0; calls = 0; open = 1; next }
      open && /(^|[^[:alnum:]_])await[[:space:]]|\.then\(/ && !(/\.json\(\)/ && !/(^|[^[:alnum:]_])fetch\(/) { calls++ }
      open && /^};?[[:space:]]*(\/\/.*)?$/ { if (calls > 1) print start; open = 0 }' {} +)
    if [ -n "$found" ]; then echo "$found"; else ok=$((ok + 1)); fi
  done
  echo "one job: $ok of $# React runs hold at most one async call in each component and hook"
  [ "$ok" -eq "$#" ] || failed=1
}
