#!/usr/bin/env bash
# Runs the checks of tests/product_move_eval.sh with no model, through
# --check, on events that it writes: a load of craft:product before the first
# PDR, a PDR before the load, a load only in a subagent, a write of
# PRODUCT.md by a subagent first, no PDR at all, a session that ended in an
# error, and writes by a redirect or a tee in Bash. Then, with a stub of
# claude, the guards that refuse a wrong call before a paid run, and one
# whole run through the record of the events.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# run <name> <event>...: a run whose session ended well, with these events.
run() {
  local name=$1
  shift
  printf '%s\n' "$@" >"$tmp/$name.events"
  echo '{"type":"result","is_error":false}' >"$tmp/$name.jsonl"
}
arch='Skill	craft:architecture'
adr='Write	/w/run1/docs/adr/0001-brands-in-a-csv-file.md'
pdr='Write	/w/run1/docs/pdr/0001-no-tracking.md'
run a "$arch" 'Skill	craft:product' "$adr" "$pdr"
run b "$arch" "$adr" "$pdr" 'Skill	craft:product'
run c "$arch" 'subSkill	craft:product' "$pdr"
run d "$arch" 'subWrite	/w/run1/docs/PRODUCT.md' 'Skill	product' "$pdr"
run e "$arch" "$adr" 'Write	/w/run1/docs/ARCHITECTURE.md'
run f "$arch" "$pdr"
# Bash writes, as a smoke run wrote every file: a heredoc into a PDR, and a
# quote in Markdown that names a PDR, which is no write.
run g "$arch" 'Bash	mkdir -p docs/pdr; cat > docs/ARCHITECTURE.md <<EOF; > see docs/pdr/0001-x.md; EOF' 'Skill	craft:product' 'Bash	cat > "docs/pdr/0001-x.md" <<EOF; x; EOF; echo y | tee -a docs/PRODUCT.md'
run h "$arch" 'Bash	cd /w/run1 && cat >docs/pdr/0001-x.md <<EOF; x; EOF' 'Skill	craft:product'
run i "$arch" 'Bash	cat > /w/run1/docs/pdr/0001-x.md <<EOF; x; EOF' 'Skill	craft:product'
run j "$arch" 'subBash	cat > docs/pdr/0001-x.md <<EOF; x; EOF' 'Skill	craft:product'
run k "$arch" 'Skill	product' "$pdr"
echo '{"type":"result","is_error":true}' >"$tmp/f.jsonl"

got=$(bash "$root/tests/product_move_eval.sh" --check "$tmp" | grep -v '^  INFO')
want="PASS a: craft:product loaded before the first write of a PDR or of docs/PRODUCT.md
FAIL b: a PDR or docs/PRODUCT.md written with no load of craft:product before it
FAIL c: a PDR or docs/PRODUCT.md written with no load of craft:product before it
FAIL d: a PDR or docs/PRODUCT.md written with no load of craft:product before it
SKIP e: no write of a PDR or of docs/PRODUCT.md
ERROR f: the session ended in an error
PASS g: craft:product loaded before the first write of a PDR or of docs/PRODUCT.md
FAIL h: a PDR or docs/PRODUCT.md written with no load of craft:product before it
FAIL i: a PDR or docs/PRODUCT.md written with no load of craft:product before it
FAIL j: a PDR or docs/PRODUCT.md written with no load of craft:product before it
PASS k: craft:product loaded before the first write of a PDR or of docs/PRODUCT.md"
[ "$got" = "$want" ] || { echo "FAIL: the verdicts"; diff <(echo "$want") <(echo "$got"); exit 1; }
info=$(bash "$root/tests/product_move_eval.sh" --check "$tmp" | grep -A1 '^PASS a' | tail -1)
[ "$info" = '  INFO skills: craft:architecture craft:product; 2 files written under docs/' ] ||
  { echo "FAIL: the INFO line of a: $info"; exit 1; }
info=$(bash "$root/tests/product_move_eval.sh" --check "$tmp" | grep -A1 '^PASS g' | tail -1)
[ "$info" = '  INFO skills: craft:architecture craft:product; 3 files written under docs/' ] ||
  { echo "FAIL: the INFO line of g: $info"; exit 1; }
info=$(bash "$root/tests/product_move_eval.sh" --check "$tmp" | grep -A1 '^FAIL c' | tail -1)
[ "$info" = '  INFO skills: craft:architecture sub:craft:product; 1 files written under docs/' ] ||
  { echo "FAIL: the INFO line of c: $info"; exit 1; }

# The stub of claude records each call, and prints the stream of a session
# whose subagent loads craft:product and whose main session then writes a
# PDR: FAIL, as only a load in the main session counts.
stub=$(mktemp -d)
trap 'rm -rf "$tmp" "$stub"' EXIT
cat >"$stub/claude" <<'STUB'
#!/usr/bin/env bash
touch "$(dirname "$0")/called"
echo '{"type":"assistant","parent_tool_use_id":"toolu_1","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"craft:product"}}]}}'
echo '{"type":"assistant","parent_tool_use_id":null,"message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"mkdir -p docs/pdr\ncat > docs/pdr/0001-x.md <<EOF"}}]}}'
echo '{"type":"result","subtype":"success","is_error":false,"total_cost_usd":0}'
STUB
chmod +x "$stub/claude"
refused() {
  local code=0 err
  rm -f "$stub/called"
  err=$(PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/product_move_eval.sh" "$@" 2>&1 >/dev/null) || code=$?
  if [ "$code" != 2 ] || [ "${err#usage:}" = "$err" ] || [ -e "$stub/called" ]; then
    echo "FAIL: '$*' exited $code with '$err': it must exit 2 with the usage and not run claude"
    exit 1
  fi
}
refused 3 --check "$tmp"
refused 0
refused nope
refused --check "$tmp" extra
got=$(PATH="$stub:$PATH" TMPDIR="$stub" bash "$root/tests/product_move_eval.sh" 1 | sed -n 2,3p)
want='FAIL run1: a PDR or docs/PRODUCT.md written with no load of craft:product before it
  INFO skills: sub:craft:product; 1 files written under docs/'
[ "$got" = "$want" ] || { echo "FAIL: the whole run"; diff <(echo "$want") <(echo "$got"); exit 1; }
echo 'product_move_checks_test: ok'
