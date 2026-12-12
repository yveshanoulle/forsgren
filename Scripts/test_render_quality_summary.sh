#!/usr/bin/env bash
# Scripts/test_render_quality_summary.sh
#
# Self-test for Scripts/render_quality_summary.sh (forsgren#8), the block of
# key numbers at the top of every Quality run page. It renders from what the
# run already wrote (the rows file and details directory of
# Scripts/run_ci_phase.sh, the Go tests and Go coverage gate outputs in
# them, Scripts/build_site.sh's page-count sink, the version in
# cmd/forsgren/main.go) and from the job's status and step outcomes, which
# quality.yml passes through env. Each case is a fixture run under one temp
# root:
#   1. a green run          -> every number, and "Succeeded"; Total checks,
#                              under Go tests, counts every case line of
#                              every gate once, in every case-line format,
#                              each Go test once, and no verdict line
#   2. a red PRE with a secret-class finding
#                           -> "stopped in PRE"; POST, Go-less build numbers
#                              show — with the reason, never 0, and Total
#                              checks names the part it is missing
#   3. a cancelled run      -> "Cancelled", and where it stopped
#   4. no coverage output   -> coverage and floors show — with the reason;
#                              a gate with no case lines counts as one check
#   5. a pull-request trigger -> its number
#   6. a run that stopped in setup, with no rows file at all -> it still
#      renders, and exits 0
#   7. red gates            -> their failed cases count, verdicts do not, a
#                              red Go test counts once, and a red gate with
#                              no failed case line counts itself as failed
#   8. a gate whose case lines are in a format the grammar does not know,
#      and a gate that never reported -> both named in Total checks, never
#      counted silently
#   9. MUTATION PROOFS: this self-test, re-run against a renderer that
#      writes 0 for a missing input, that sums Total checks over the parts
#      it has, that counts verdict lines, that drops the unknown-format
#      guard, that does not name a red gate job, that names a cancelled job
#      as red, or that names the jobs in another order, is red, and says
#      why: each proof asserts its own case's FAIL line, and a mutant that
#      breaks another case does not meet the first four (forsgren#288).
#  10. red, cancelled and skipped gate jobs (forsgren#282) -> the status
#      names a red gate job (in Scripts/ci_job_groups.txt's order) in its
#      red list, with the red phase steps; a cancelled or skipped job is
#      named as such, never as red; a run where every job and phase is
#      green keeps its line
#  11. the Self-tests view and the checks count of the report dispatch:
#      --selftests renders the Total checks row of
#      self-test rows that are not split into PRE and POST, with the same
#      counter, naming a row that never reported; with no row reported it
#      shows — with why. Quality's view of the same rows keeps its guard (no
#      POST count: no total). --checks prints the number of the Total cell
#      (passed + failed) and exits 0; with no total it exits 1 with a named
#      ::error:: and prints no number, in either view. MUTATION PROOFS: a
#      renderer whose --checks ignores a missing part, or whose Self-tests
#      view drops its no-row guard, is red for its own case's reason.
#
# The renderer is presentation, so like Scripts/render_quality_report.sh it
# must exit 0 on whatever it is given: a summary step that fails turns a
# run's page red for a reason unrelated to what it reports.

set -euo pipefail

cd "$(dirname "$0")/.." || exit 1

# Overridable ONLY by the mutation proofs (case 9), which re-runs this
# self-test against a mutated copy of the renderer.
RENDER="${QS_SELFTEST_RENDER_OVERRIDE:-./Scripts/render_quality_summary.sh}"

# shellcheck source=Scripts/lib_selftest.sh
source Scripts/lib_selftest.sh
selftest_begin "quality-run summary self-test"

[[ -x "$RENDER" ]] || selftest_abort "${RENDER} is missing or not executable"

# --- fixtures ---------------------------------------------------------------

# The order file: three pre rows (two of them the Go rows the summary reads),
# two post rows and an n/a row, which counts in neither phase.
ORDER="${TMP}/order.txt"
{
  echo "# comment"
  echo "alpha|Scripts/alpha.sh|pre|"
  echo "Go tests|Scripts/go_tests.sh|pre|"
  echo "Go coverage|Scripts/go_coverage.sh|pre|"
  echo "omega|Scripts/omega.sh|post|"
  echo "psi|Scripts/psi.sh|post|"
  echo "privacy pages|n/a|nothing is collected here"
} > "$ORDER"

# The gate jobs outside the main job, as Scripts/ci_job_groups.txt lists
# them: a job once per row, in the order of its first row.
JOB_GROUPS="${TMP}/ci_job_groups.txt"
{
  echo "# comment"
  echo "isolation|alpha"
  echo "browser|omega"
  echo "browser|psi"
  echo "lint|Go coverage"
} > "$JOB_GROUPS"

MAIN_GO="${TMP}/main.go"
printf 'package main\n\n// version is the release.\nvar version = "9.8.7"\n' > "$MAIN_GO"

# details_file <dir> <slug> <gate output...>: a details file as
# run_ci_phase.sh writes it, the gate's output inside a fence.
details_file() {
  local dir="$1" slug="$2"
  shift 2
  mkdir -p "$dir"
  {
    echo ""
    echo "#### ✅ ${slug}"
    echo ""
    echo '```'
    printf '%s\n' "$@"
    echo '```'
  } > "${dir}/${slug}.md"
}

# green_run <dir>: the rows, details and page-count sink of a run where
# every gate passed and the build wrote 3 pages. The gates' outputs carry
# every case-line format of the real gates, and their closing verdicts:
#   alpha  lib_selftest's `  ok:` (with a `  ok:   ... and` follow-up), the
#          `OK:   ` of the ported shellcheck/yamllint fixtures, sfl pull's
#          `[1/2]` steps; its verdict `OK: …`        -> 5 checks
#   Go tests  12 `--- PASS:` lines; `PASS`, `ok`, the OK line -> 12
#   Go coverage  a floor and the total, `  ✅ `; FLOORWARN, OK  -> 2
#   omega  the ported fixtures' `  ✅ `; its verdict `✅ test_omega` -> 3
#   psi    the `OK   ` lines of required pages and lint coverage; verdicts
#          `OK: …` and `PASS`                                  -> 2
# 24 checks in all.
green_run() {
  local dir="$1"
  mkdir -p "$dir"
  printf 'alpha|✅\nGo tests|✅\nGo coverage|✅\nomega|✅\npsi|✅\n' > "${dir}/rows.md"
  details_file "${dir}/details" "alpha" \
    "  ok: a clean tree is green" "  ok:   ... and says so" \
    "OK:   a finding is red, named" "[1/2] clean fast-forward succeeds" \
    "[2/2] failed fast-forward returns 3" "" "OK: alpha holds"
  local go_lines=() i
  for ((i = 1; i <= 12; i++)); do
    go_lines+=("=== RUN   Test${i}" "--- PASS: Test${i} (0.00s)")
  done
  details_file "${dir}/details" "Go_tests" "${go_lines[@]}" \
    "PASS" "ok  	example.com/m	0.1s" "" "OK: go test ./... — 12 tests passed"
  details_file "${dir}/details" "Go_coverage" \
    "  ✅ example.com/m/a.go:One: 100.0% (floor 100.0%)" \
    "  ✅ total: 63.2% (floor 63.1%)" "" \
    "  ⬆️  example.com/m/a.go:Two: 80.0%, floor 0.0% — raise it to 79.9" \
    "FLOORWARN: 2 coverage floor(s) should be raised in the coverage floors file" "" \
    "OK: coverage — total 63.2%, 2 function(s) measured, 1 enforced at or above their floors"
  details_file "${dir}/details" "omega" "test_omega" \
    "  ✅ rejects a bad file" "  ✅ accepts a good one" "  ✅ exits 3 on nothing, never 0" "" \
    "✅ test_omega"
  details_file "${dir}/details" "psi" \
    "OK   /" "OK   html  1/1 scanned" "OK: psi covers the site" "PASS"
  echo 3 > "${dir}/pages.log"
}

# The env of one run. Each case sets what differs; reset_env restores a
# green push on main, started 252 seconds before "now".
reset_env() {
  JOB=success PRE=success BUILD=success POST=success SECRET=""
  LINT=success ISOLATION=success BROWSER=success
  EVENT=push SHA=0123456789abcdef0123456789abcdef01234567 REF=main PR=""
  STARTED=1000 NOW=1252
}

# render <dir>: runs the renderer on <dir>'s rows, details and sink, with
# every input passed explicitly, so a variable of the machine running this
# (GITHUB_SHA on CI, for one) never leaks into a case.
render() {
  local dir="$1"
  capture env \
    QS_JOB_STATUS="$JOB" QS_PRE_OUTCOME="$PRE" QS_BUILD_OUTCOME="$BUILD" \
    QS_POST_OUTCOME="$POST" QS_SECRET_BLOCK="$SECRET" QS_PR_NUMBER="$PR" \
    QS_LINT_RESULT="$LINT" QS_ISOLATION_RESULT="$ISOLATION" \
    QS_BROWSER_RESULT="$BROWSER" \
    QS_STARTED_AT="$STARTED" QS_NOW="$NOW" \
    GITHUB_EVENT_NAME="$EVENT" GITHUB_SHA="$SHA" GITHUB_REF_NAME="$REF" \
    QS_JOB_GROUPS="$JOB_GROUPS" QS_MAIN_GO="$MAIN_GO" SITE_PAGE_COUNT_FILE="${dir}/pages.log" \
    "$RENDER" "${dir}/rows.md" "${dir}/details" "$ORDER"
}

# want_row <case> <row>: the output has exactly this table row, whole line.
want_row() {
  if grep -qxF -- "$2" <<< "$OUT"; then
    echo "  ok: $1"
  else
    fail "$1: no row '$2'. Output: ${OUT}"
  fi
}

# want_ordered <case> <first> <second>: both are whole lines of the output,
# and <second> is the line directly after <first>.
want_ordered() {
  if grep -qxF -- "$3" <<< "$(grep -xF -A1 -- "$2" <<< "$OUT" | tail -1)"; then
    echo "  ok: $1"
  else
    fail "$1: '$3' is not the line directly after '$2'. Output: ${OUT}"
  fi
}

# want_absent <case> <text>: the output does not contain <text>.
want_absent() {
  if grep -qF -- "$2" <<< "$OUT"; then
    fail "$1: the output says '$2'. Output: ${OUT}"
  else
    echo "  ok: $1"
  fi
}

# want_own_case <case> <needle> <bare case> <rc> <output>: a mutation
# proof's <needle> is its own case's failure line (forsgren#288). The run of
# a mutant that breaks ANOTHER case (<rc>, <output>) is red and passes
# <bare case>, so an `ok:` line carries the bare name, and it never says
# <needle>: the proof is met only when its own case fails.
want_own_case() {
  if [[ "$4" -eq 0 ]]; then
    fail "$1: the other case's mutant run exited 0 (or never ran). Output: $5"
  elif ! grep -qxF -- "  ok: $3" <<< "$5"; then
    fail "$1: the other case's mutant run does not pass '$3'. Output: $5"
  elif grep -qF -- "$2" <<< "$5"; then
    fail "$1: a mutant that breaks another case says '$2'. Output: $5"
  else
    echo "  ok: $1"
  fi
}

# --- 1. a green run -----------------------------------------------------------
reset_env
green_run "${TMP}/green"
render "${TMP}/green"
want_rc  "a green run renders and exits 0" 0
want_said "the status says it succeeded" "**✅ Succeeded** — PRE, build and POST all ran."
want_row "the PRE gates are counted by phase"   "| PRE gates | 3 passed · 0 failed · 0 skipped |"
want_row "the POST gates are counted by phase"  "| POST gates | 2 passed · 0 failed · 0 skipped |"
want_row "the Go tests passed are counted"      "| Go tests | 12 passed |"
want_row "the Total checks count every case line once, and no verdict line" \
  "| Total checks | 24 passed · 0 failed |"
want_ordered "Total checks sits directly under Go tests" \
  "| Go tests | 12 passed |" "| Total checks | 24 passed · 0 failed |"
want_row "the coverage total and its floor"     "| Go coverage | 63.2% (floor 63.1%) |"
want_row "the FLOORWARN count"                  "| Floors to raise | 2 |"
want_row "the pages generated"                  "| Pages generated | 3 |"
want_row "the forsgren version"                 "| forsgren version | 9.8.7 |"
want_row "the short commit"                     "| Commit | \`0123456\` |"
want_row "a push names its branch"              "| Trigger | push to main |"
want_row "the duration"                         "| Duration | 4m 12s |"

# --- 2. a red PRE with a secret-class finding -------------------------------
# The build and POST are skipped, so their numbers do not exist: each shows —
# with why, never a 0 that reads as measured.
reset_env
JOB=failure PRE=failure BUILD=skipped POST=skipped SECRET=true
mkdir -p "${TMP}/red_pre"
printf 'alpha|❌\nGo tests|✅\n' > "${TMP}/red_pre/rows.md"
details_file "${TMP}/red_pre/details" "Go_tests" "OK: go test ./... — 12 tests passed"
render "${TMP}/red_pre"
want_rc  "a red run renders and exits 0" 0
want_said "the status says it failed, and stopped in PRE" "**❌ Failed** — stopped in PRE; red in: PRE."
want_row "a PRE gate that never reported is skipped, not passed" "| PRE gates | 1 passed · 1 failed · 1 skipped |"
want_row "POST shows — with the secret-class reason" \
  "| POST gates | — (not run: a secret-class finding in PRE skips the build and POST) |"
want_row "pages show — because the build did not run" "| Pages generated | — (the build did not run) |"
want_row "a coverage gate that never ran shows — with why" "| Go coverage | — (the Go coverage gate did not report) |"
want_absent "no phase of a stopped run reads as 0 passed" "| POST gates | 0 passed"
want_row "the Total names the part it is missing, never a partial sum" \
  "| Total checks | — (no total: the POST gates have no count) |"

# --- 3. a cancelled run -------------------------------------------------------
reset_env
JOB=cancelled PRE=cancelled BUILD="" POST=""
mkdir -p "${TMP}/cancelled"
printf 'alpha|✅\n' > "${TMP}/cancelled/rows.md"
render "${TMP}/cancelled"
want_rc  "a cancelled run renders and exits 0" 0
want_said "the status says cancelled, and in which phase" "**⏹️ Cancelled** — stopped in PRE."
want_row "the PRE gates it got through" "| PRE gates | 1 passed · 0 failed · 2 skipped |"
want_row "POST shows — because the run was cancelled" "| POST gates | — (not run: the run was cancelled) |"
want_row "pages show — because the build did not run" "| Pages generated | — (the build did not run) |"
want_row "a cancelled run's Total names the phase it never reached" \
  "| Total checks | — (no total: the POST gates have no count) |"

# --- 4. no coverage output --------------------------------------------------
# A green-looking run whose details hold no Go coverage file: the total and
# the floors to raise are unknown, so — with the reason, never 0.
reset_env
green_run "${TMP}/no_cov"
rm "${TMP}/no_cov/details/Go_coverage.md"
render "${TMP}/no_cov"
want_row "missing coverage output shows — with its reason, never a number" \
  "| Go coverage | — (the Go coverage gate did not report) |"
want_row "floors to raise show — with the same reason" \
  "| Floors to raise | — (the Go coverage gate did not report) |"
want_absent "floors to raise is not 0 when nothing measured them" "| Floors to raise | 0 |"
want_row "a gate with no case lines counts as one check" \
  "| Total checks | 23 passed · 0 failed |"

# --- 5. a pull-request trigger ----------------------------------------------
reset_env
EVENT=pull_request PR=42 REF="42/merge"
green_run "${TMP}/pr"
render "${TMP}/pr"
want_row "a pull request names its number" "| Trigger | pull request #42 |"
EVENT=workflow_dispatch PR=""
render "${TMP}/pr"
want_row "a manual run says so" "| Trigger | by hand |"

# --- 6. a run that stopped in setup -----------------------------------------
# quality.yml's Start report step never ran, so there is no rows file and no
# details directory: the run that most needs a summary.
reset_env
JOB=failure PRE="" BUILD="" POST="" SHA="" EVENT="" STARTED=""
mkdir -p "${TMP}/setup"
render "${TMP}/setup"
want_rc  "a run with no rows file renders and exits 0" 0
want_said "the status says it stopped in setup" "**❌ Failed** — stopped in setup, before the PRE gates."
want_row "PRE shows — with the reason" "| PRE gates | — (not run: the job stopped in setup, before the gates) |"
want_row "a missing commit says so" "| Commit | — (GITHUB_SHA not set) |"
want_row "a missing start time says so" "| Duration | — (the start time was not recorded) |"
want_row "a Total with no phase names both" \
  "| Total checks | — (no total: the PRE gates and the POST gates have no count) |"

# --- 7. red gates -------------------------------------------------------------
# alpha is a red self-test: its passed and failed case lines count, its
# verdicts (lib_selftest's closing FAIL, a contract FAIL, a ported fixture's
# failing count) do not. The Go tests gate is red with one failed test,
# counted once. psi is red with only passing case lines (a gate that turned
# red for another reason, a tree it changed, say): it counts itself as one
# failed check, so a red gate never adds no failure.
reset_env
JOB=failure PRE=failure POST=failure
green_run "${TMP}/red"
printf 'alpha|❌\nGo tests|❌\nGo coverage|✅\nomega|✅\npsi|❌\n' > "${TMP}/red/rows.md"
details_file "${TMP}/red/details" "alpha" \
  "  ok: a clean tree is green" \
  "❌ FAIL: a finding is red: the gate exited 0. Output: nothing" \
  "  ❌ rejects a bad file — expected exit 1, got 0" "" \
  "❌ FAIL: alpha self-test (see the FAIL lines above)" \
  "FAIL: alpha contract" "❌ test_alpha: 2 failing case(s)"
details_file "${TMP}/red/details" "Go_tests" \
  "--- PASS: TestOne (0.00s)" "--- PASS: TestTwo (0.00s)" "--- FAIL: TestThree (0.00s)" \
  "FAIL" "❌ FAIL: go test ./... exited 1"
render "${TMP}/red"
want_row "a red Go tests gate counts its tests" "| Go tests | ❌ 2 passed · 1 failed |"
want_row "failed cases count, verdicts do not, a red gate never adds no failure" \
  "| Total checks | 10 passed · 4 failed |"

# --- 8. case lines in an unknown format, and a gate that never reported ------
# omega's case lines are in a format the grammar does not know: it counts as
# one check, and Total checks names it. psi never reported: its checks are
# unknown, so Total checks says a gate was skipped rather than leave it out.
reset_env
green_run "${TMP}/unknown"
printf 'alpha|✅\nGo tests|✅\nGo coverage|✅\nomega|✅\n' > "${TMP}/unknown/rows.md"
details_file "${TMP}/unknown/details" "omega" "  ✓ rejects a bad file" "  ✓ accepts a good one"
render "${TMP}/unknown"
want_row "case lines in an unknown format are named, never silently counted as 1" \
  "| Total checks | 20 passed · 0 failed · 1 gate skipped, its checks not counted · ⚠️ case lines in an unknown format in 1 gate (omega), not counted |"

# --- 10. red, cancelled and skipped gate jobs (forsgren#282) -------------------
# The lint, isolation and browser jobs run gates outside the main job's
# phase steps: a red there leaves every phase step green, so the status
# names the job, in the order of Scripts/ci_job_groups.txt (the fixture's:
# isolation, browser, lint).
reset_env
green_run "${TMP}/jobs"
JOB=failure LINT=failure
render "${TMP}/jobs"
want_said "a lint-only red names the lint job" \
  "**❌ Failed** — every phase ran; red in: lint job."
want_absent "a lint-only red is never no phase step" "no phase step"
reset_env
JOB=failure BROWSER=failure ISOLATION=failure
render "${TMP}/jobs"
want_said "a browser and isolation red names both jobs, in a stable order" \
  "**❌ Failed** — every phase ran; red in: isolation job, browser job."
reset_env
JOB=failure PRE=failure LINT=failure
render "${TMP}/jobs"
want_said "a PRE red and a lint red name the phase step and the job" \
  "**❌ Failed** — every phase ran; red in: PRE, lint job."
reset_env
render "${TMP}/jobs"
want_said "every job and phase green keeps the line" \
  "**✅ Succeeded** — PRE, build and POST all ran."
want_absent "a green run names no job" " job"
reset_env
JOB=cancelled BROWSER=cancelled
render "${TMP}/jobs"
want_said "a cancelled job is named as cancelled" \
  "**⏹️ Cancelled** — stopped in POST; browser job cancelled."
want_absent "a cancelled job is never named as red" "red in: browser job"
reset_env
JOB=failure ISOLATION=skipped
render "${TMP}/jobs"
want_said "a skipped job is named as skipped, not as red" \
  "**❌ Failed** — every phase ran; isolation job skipped."
want_absent "a skipped job is never named as red" "red in: isolation job"

# --- 11. the Self-tests view and the checks count -----------------------------
# Three self-test rows, all pre, no post row: s_one green with three case
# lines, s_two red with one passed and one failed, s_three never reported.
ST_ORDER="${TMP}/st_order.txt"
printf '%s\n' "# comment" "s_one self-test|Scripts/s_one.sh|pre|" \
  "s_two self-test|Scripts/s_two.sh|pre|" "s_three self-test|Scripts/s_three.sh|pre|" > "$ST_ORDER"
mkdir -p "${TMP}/st"
printf 's_one self-test|✅\ns_two self-test|❌\n' > "${TMP}/st/rows.md"
details_file "${TMP}/st/details" "s_one_self_test" "  ok: one" "  ok: two" "  ok: three" "" "OK: s_one holds"
details_file "${TMP}/st/details" "s_two_self_test" "  ok: one" "❌ FAIL: two is red" "" \
  "❌ FAIL: s_two self-test (see the FAIL lines above)"
reset_env
capture "$RENDER" --selftests "${TMP}/st/rows.md" "${TMP}/st/details" "$ST_ORDER"
want_rc "the Self-tests view renders and exits 0" 0
want_row "the Self-tests view counts its rows with the same counter, naming a row that never reported" \
  "| Total checks | 4 passed · 1 failed · 1 gate skipped, its checks not counted |"
want_absent "the Self-tests view is the Total checks row alone" "| PRE gates |"
capture "$RENDER" "${TMP}/st/rows.md" "${TMP}/st/details" "$ST_ORDER"
want_row "Quality's view of the same rows keeps its guard" \
  "| Total checks | — (no total: the POST gates have no count) |"
capture "$RENDER" --selftests "${TMP}/st/none.md" "${TMP}/st/details" "$ST_ORDER"
want_rc "the Self-tests view with no row reported renders and exits 0" 0
want_row "the Self-tests view with no row reported shows — with why" \
  "| Total checks | — (no total: the self-test rows have no count) |"
capture "$RENDER" --selftests --checks "${TMP}/st/rows.md" "${TMP}/st/details" "$ST_ORDER"
if [[ "$RC" -eq 0 && "$OUT" == "5" ]]; then echo "  ok: --checks of the Self-tests view prints 5 (passed + failed)"; else fail "--checks of the Self-tests view: exit ${RC}, output '${OUT}'"; fi
capture "$RENDER" --checks "${TMP}/green/rows.md" "${TMP}/green/details" "$ORDER"
if [[ "$RC" -eq 0 && "$OUT" == "24" ]]; then echo "  ok: --checks of a green Quality run prints its Total checks, 24"; else fail "--checks of a green Quality run: exit ${RC}, output '${OUT}'"; fi
checks_case="--checks of a Quality run without a POST count fails, named, with no number"
capture "$RENDER" --checks "${TMP}/red_pre/rows.md" "${TMP}/red_pre/details" "$ORDER"
if [[ "$RC" -eq 1 ]] && grep -qxF "::error::render_quality_summary: no checks count: the POST gates have no count (the quality view); nothing to report, and never a 0" <<< "$OUT" \
  && ! grep -qE '^[0-9]+$' <<< "$OUT"; then
  echo "  ok: ${checks_case}"
else
  fail "${checks_case}: exit ${RC}, output '${OUT}'"
fi
# The split of the report dispatch: --tests the Go tests, --gate-checks the
# Total checks without them, and tests + gate checks IS the Total checks row.
capture "$RENDER" --tests "${TMP}/green/rows.md" "${TMP}/green/details" "$ORDER"
if [[ "$RC" -eq 0 && "$OUT" == "12" ]]; then echo "  ok: --tests of a green Quality run prints the 12 Go tests"; else fail "--tests of a green run: exit ${RC}, output '${OUT}'"; fi
capture "$RENDER" --gate-checks "${TMP}/green/rows.md" "${TMP}/green/details" "$ORDER"
if [[ "$RC" -eq 0 && "$OUT" == "12" ]]; then echo "  ok: --gate-checks of a green Quality run prints 12 (24 less 12 Go tests)"; else fail "--gate-checks of a green run: exit ${RC}, output '${OUT}'"; fi
split_identity() {
  local why="$1" dir="$2" t g c
  t="$("$RENDER" --tests "${dir}/rows.md" "${dir}/details" "$ORDER" 2>/dev/null)"
  g="$("$RENDER" --gate-checks "${dir}/rows.md" "${dir}/details" "$ORDER" 2>/dev/null)"
  c="$("$RENDER" --checks "${dir}/rows.md" "${dir}/details" "$ORDER" 2>/dev/null)"
  if [[ -n "$t" && -n "$g" && -n "$c" && "$((t + g))" -eq "$c" ]]; then
    echo "  ok: identity, ${why}: tests ${t} + gate checks ${g} = Total checks ${c}"
  else
    fail "identity, ${why}: tests '${t}' + gate checks '${g}' is not Total checks '${c}'"
  fi
}
split_identity "a green run" "${TMP}/green"
split_identity "a red run (a failed Go test counts as a test)" "${TMP}/red"
capture "$RENDER" --tests "${TMP}/red/rows.md" "${TMP}/red/details" "$ORDER"
if [[ "$RC" -eq 0 && "$OUT" == "3" ]]; then echo "  ok: --tests of a red run counts passed and failed tests, 3"; else fail "--tests of a red run: exit ${RC}, output '${OUT}'"; fi
capture "$RENDER" --gate-checks "${TMP}/red/rows.md" "${TMP}/red/details" "$ORDER"
if [[ "$RC" -eq 0 && "$OUT" == "11" ]]; then echo "  ok: --gate-checks of a red run prints 11 (14 less 3)"; else fail "--gate-checks of a red run: exit ${RC}, output '${OUT}'"; fi
mkdir -p "${TMP}/nogo"
cp "${TMP}/green/rows.md" "${TMP}/nogo/rows.md"
cp -R "${TMP}/green/details" "${TMP}/nogo/details"
rm -f "${TMP}/nogo/details/Go_tests.md"
capture "$RENDER" --tests "${TMP}/nogo/rows.md" "${TMP}/nogo/details" "$ORDER"
if [[ "$RC" -eq 1 ]] && grep -qxF "::error::render_quality_summary: no tests count: the Go tests gate reported no test (the quality view); nothing to report, and never a 0" <<< "$OUT" \
  && ! grep -qE '^[0-9]+$' <<< "$OUT"; then
  echo "  ok: --tests without a Go tests output fails, named, with no number"
else
  fail "--tests without a Go tests output: exit ${RC}, output '${OUT}'"
fi
capture "$RENDER" --gate-checks "${TMP}/nogo/rows.md" "${TMP}/nogo/details" "$ORDER"
nogo_total="$("$RENDER" --checks "${TMP}/nogo/rows.md" "${TMP}/nogo/details" "$ORDER" 2>/dev/null)"
if [[ "$RC" -eq 0 && "$OUT" == "$nogo_total" ]]; then echo "  ok: --gate-checks without a tests count is the Total checks (the gate counts as one check, itself)"; else fail "--gate-checks without Go tests: exit ${RC}, output '${OUT}', total '${nogo_total}'"; fi
capture "$RENDER" --gate-checks "${TMP}/red_pre/rows.md" "${TMP}/red_pre/details" "$ORDER"
if [[ "$RC" -eq 1 ]] && grep -qF "no checks count: the POST gates have no count" <<< "$OUT"; then echo "  ok: --gate-checks without a POST count fails, named"; else fail "--gate-checks without a POST count: exit ${RC}, output '${OUT}'"; fi
capture "$RENDER" --selftests --checks "${TMP}/st/none.md" "${TMP}/st/details" "$ST_ORDER"
if [[ "$RC" -eq 1 ]] && grep -qF "no checks count: the self-test rows have no count (the selftests view)" <<< "$OUT"; then
  echo "  ok: --checks of the Self-tests view with no row reported fails, named"
else
  fail "--checks of the Self-tests view with no row reported: exit ${RC}, output '${OUT}'"
fi

# --- 9. MUTATION PROOFS -------------------------------------------------------
# The renderer with every missing-input reason replaced by a 0: the shape
# this self-test exists to refuse. Re-run against it, this self-test must be
# red, and red for THAT reason (case 4's), not for an unrelated one. Then
# three mutants of Total checks and three of the gate jobs in the status,
# each red for its own case's reason.
# The four older proofs' cases, and the needle each proof asserts: the
# case's own failure line (want_row's `FAIL: <case>: no row`), never the
# bare name, which the `ok:` line of a run red for another reason carries
# too (forsgren#288).
zero_case="missing coverage output shows — with its reason, never a number"
partial_case="the Total names the part it is missing, never a partial sum"
verdicts_case="the Total checks count every case line once, and no verdict line"
unguarded_case="case lines in an unknown format are named, never silently counted as 1"
zero_needle="FAIL: ${zero_case}: no row"
partial_needle="FAIL: ${partial_case}: no row"
verdicts_needle="FAIL: ${verdicts_case}: no row"
unguarded_needle="FAIL: ${unguarded_case}: no row"
partial_rc=0 partial_out="" unguarded_rc=0 unguarded_out=""
if [[ -z "${QS_SELFTEST_RENDER_OVERRIDE:-}" ]]; then
  mutant="${TMP}/mutant/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$mutant" "s|printf '— (%s)' \"\$1\"|printf '0'|"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$mutant" "$0"
    want_red "a renderer that writes 0 for a missing input is caught" "$zero_needle"
  fi
  # Total checks with its missing-part refusal dropped: a partial sum, shown
  # as if complete. Red for case 2's reason.
  partial="${TMP}/partial/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$partial" "s|^\\(  *\\)\\[ -z \"\\\$absent\" \\] \\|\\| { missing .*|\\1:|"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$partial" "$0"
    want_red "a renderer whose Total sums the parts it has is caught" "$partial_needle"
    partial_rc="$RC" partial_out="$OUT"
  fi
  # Verdict lines counted as passed cases: the number inflates. Red for
  # case 1's reason.
  verdicts="${TMP}/verdicts/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$verdicts" "s|verdict(\\\$0) { next }|verdict(\\\$0) { p++; next }|"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$verdicts" "$0"
    want_red "a renderer that counts verdict lines is caught" "$verdicts_needle"
  fi
  # The unknown-format guard dropped: omega silently counts as 1. Red for
  # case 8's reason.
  unguarded="${TMP}/unguarded/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$unguarded" "/marker(\\\$0) { u++ }/d"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$unguarded" "$0"
    want_red "a renderer without the unknown-format guard is caught" "$unguarded_needle"
    unguarded_rc="$RC" unguarded_out="$OUT"
  fi
  # forsgren#282: a gate job's red not named, back to `no phase step`. Red
  # for case 10's lint-only reason.
  unnamed="${TMP}/unnamed/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$unnamed" "s|^\\(  *\\)\\*) red=.* job\" ;;\$|\\1*) ;;|"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$unnamed" "$0"
    want_red "a renderer that does not name a red gate job is caught" \
      "FAIL: a lint-only red names the lint job: the output does not say"
  fi
  # A cancelled or skipped job counted as red. Red for case 10's cancelled
  # reason.
  unjudged="${TMP}/unjudged/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$unjudged" '/^ *cancelled|skipped) unjudged=/d'; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$unjudged" "$0"
    want_red "a renderer that names a cancelled job as red is caught" \
      "FAIL: a cancelled job is never named as red: the output says 'red in: browser job'"
  fi
  # The jobs read in another order than Scripts/ci_job_groups.txt's: sorted
  # by name. Red for case 10's stable-order reason.
  reordered="${TMP}/reordered/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$reordered" "s|\\(print \\\$1 }' \"\\\$JOB_GROUPS\"\\)\$|\\1 \\| sort|"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$reordered" "$0"
    want_red "a renderer that names the jobs in another order is caught" \
      "FAIL: a browser and isolation red names both jobs, in a stable order: the output does not say"
  fi
  # --checks that ignores a missing part prints a partial
  # number. Red for case 11's Quality --checks reason.
  checksmut="${TMP}/checksmut/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$checksmut" "s|if \\[ -n \"\\\$checks_absent\" \\]; then|if false; then|"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$checksmut" "$0"
    want_red "a renderer whose --checks ignores a missing part is caught" "FAIL: ${checks_case}:"
  fi
  # The Self-tests view without its no-row guard: 0 passed · 0 failed, as if
  # measured. Red for case 11's no-row reason.
  stguard="${TMP}/stguard/render_quality_summary.sh"
  if selftest_mutant "$RENDER" "$stguard" "/\\[ -n \"\\\$all_counts\" \\] || absent=/d"; then
    capture env QS_SELFTEST_RENDER_OVERRIDE="$stguard" "$0"
    want_red "a Self-tests view without its no-row guard is caught" \
      "FAIL: the Self-tests view with no row reported shows — with why: no row"
  fi
  # forsgren#288: each older proof is met only by its own case's failure.
  # The unguarded mutant breaks case 8 alone, the partial mutant case 2's
  # Totals alone (the zero mutant breaks case 2 too, and the verdicts
  # mutant case 8 too, so neither is another case's mutant there).
  want_own_case "the 0-for-missing proof is not met by another case's mutant" \
    "$zero_needle" "$zero_case" "$unguarded_rc" "$unguarded_out"
  want_own_case "the partial-sum proof is not met by another case's mutant" \
    "$partial_needle" "$partial_case" "$unguarded_rc" "$unguarded_out"
  want_own_case "the verdict-count proof is not met by another case's mutant" \
    "$verdicts_needle" "$verdicts_case" "$unguarded_rc" "$unguarded_out"
  want_own_case "the unknown-format proof is not met by another case's mutant" \
    "$unguarded_needle" "$unguarded_case" "$partial_rc" "$partial_out"
fi

selftest_end "quality-run summary self-test" \
  "quality-run summary (green, red PRE, cancelled, setup-stopped, red-gate and pull-request runs; red, cancelled and skipped gate jobs named in the status; Total checks counts every case line once, never a verdict, and names an unknown case-line format and a part it is missing; a missing input shows — with its reason, never 0; the Self-tests view and the --checks count, which fails named rather than print 0)"
