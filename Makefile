TESTS = $(patsubst tests/%_test.sh,%,$(wildcard tests/*_test.sh))

.PHONY: check lint scenarios versions invariants test
.NOTPARALLEL:
check: lint invariants test

invariants:
	bash skills/architecture/scripts/invariants.sh

# The shape of a scenario file that scenarios/README.md gives (ADR 0008): no
# host word, a name unique in scenarios/, a When of the person or of the run,
# the labels Given, When, Then and Never, once each, in this order, and an item
# that builds on another scenario, as "as in <name>" at its end or "the
# outcomes of <name> hold", names a heading. An item continues on the lines
# that start with two spaces.
scenarios:
	! grep -HniE 'subagent|(^|[^[:alnum:]])gh([^[:alnum:]]|$$)|/code-review|claude code|codex' scenarios/*/*.md
	! grep -h '^## ' scenarios/*/*.md | sort | uniq -d | grep .
	! grep -Hn '^When:' scenarios/*/*.md | grep -vE ':When: the (person|run) '
	awk 'function last() { if (at != "" && labels != "GWTN") { print at ": the labels are not Given, When, Then and Never, once each, in this order"; bad = 1 } } \
	  /^## / { last(); at = FILENAME ":" FNR; labels = "" } \
	  /^(Given|When|Then|Never):/ { labels = labels substr($$0, 1, 1) } END { last(); exit bad }' scenarios/*/*.md
	grep -h '^## ' scenarios/*/*.md | awk 'FILENAME == "-" { name[substr($$0, 4)] = 1; next } \
	  function ref(n) { if (!(n in name)) { print at ": no scenario has the name " n; bad = 1 } } \
	  function item() { if (match(text, /the outcomes of .* hold/)) ref(substr(text, RSTART + 16, RLENGTH - 21)); \
	    if (match(text, / as in .*$$/)) ref(substr(text, RSTART + 7)); text = "" } \
	  /^- / { item(); at = FILENAME ":" FNR; text = substr($$0, 3); next } \
	  /^  / && text != "" { sub(/^ +/, " "); text = text $$0; next } \
	  { item() } END { item(); exit bad }' - scenarios/*/*.md

# ZCode offers an update only when the version of the marketplace entry grows
# past the version of the installed manifest (#464): the Claude manifest, its
# marketplace entry and the Codex manifest carry one version.
versions:
	v=$$(jq -r .version .codex-plugin/plugin.json); [ "$$v" != null ] && \
	  [ "$$(jq -r '.plugins[0].version // .version' .codex-plugin/plugin.json .claude-plugin/plugin.json .claude-plugin/marketplace.json | sort -u)" = "$$v" ] || \
	  { echo "FAIL: .claude-plugin/plugin.json, its marketplace entry and .codex-plugin/plugin.json give no one version"; exit 1; }

# The greps of lint fail on, in their order:
# - a `- ` line of CHANGELOG.md that does not start with its scope in
#   parentheses;
# - a skill name with the plugin's old prefix, outside the history, the
#   migration guide and the transcripts of tests/fixtures/sessions/;
# - a heredoc in the text of a skill or of rules.md: a prompt to Codex goes
#   through a file;
# - a `File:` or `Tree:` line of a skill that is a placeholder in angle
#   brackets with a period at its end;
# - a line of a skill that starts with `codex exec`: codex-review.sh runs it
#   under time-limit.sh (#454);
# - outside the history and the Makefile, a line that holds `gh auth refresh`
#   and no `-h github.com` or `--hostname github.com`: with no terminal, as
#   under `!` in Claude Code, gh needs the host.
lint: scenarios versions
	claude plugin validate .
	jq empty .codex-plugin/plugin.json hooks/hooks.json
	! grep -n '^- ' CHANGELOG.md | grep -v '^[0-9]*:- ([a-z][a-z, -]*) '
	! git grep -n 'kalinichenko[:]' -- . ':!docs/superpowers' ':!CHANGELOG.md' ':!docs/migrating-from-kalinichenko.md' ':!tests/fixtures/sessions'
	! git grep -nE "(^|[^<])<<-?[[:space:]]*[^[:space:]<0-9]" -- 'skills/*.md' rules.md
	! git grep -nE '^(File|Tree): <[^>]*>\.$$' -- 'skills/*.md'
	! git grep -nE '^[[:space:]]*codex( [^ ]+)* exec' -- 'skills/*.md' '.claude/skills/*.md'
	! git grep -n 'gh auth refresh' -- . ':!docs/superpowers' ':!CHANGELOG.md' ':!Makefile' | grep -vE -- '(-h|--hostname)[ =]github\.com'
	shellcheck hooks/*.sh tests/*.sh tests/scenarios_take_in/*.sh skills/github/scripts/*.sh skills/roadmap/scripts/*.sh skills/debt/scripts/*.sh skills/review-loop/scripts/*.sh skills/architecture/scripts/*.sh skills/go-conventions/scripts/*.sh .claude/skills/sessions/scripts/*.sh .claude/skills/release/scripts/*.sh tests/fixtures/debt/*.sh

# A test passes only when it exits 0 and its last non-empty line on stdout is
# its ok line: under bash 3.2 a script that set -u stops exits 0 when it has an
# EXIT trap.
test:
	@for t in $(TESTS); do \
	  echo "./tests/$${t}_test.sh"; \
	  out=$$(./tests/$${t}_test.sh); code=$$?; printf '%s\n' "$$out"; \
	  last=$$(printf '%s\n' "$$out" | tail -n 1); \
	  [ $$code = 0 ] && [ "$$last" = "$${t}_test: ok" ] || \
	    { echo "FAIL: ./tests/$${t}_test.sh exited $$code with the last line '$$last', not 0 with '$${t}_test: ok'"; exit 1; }; \
	done
