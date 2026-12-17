#!/usr/bin/env bash
# Scripts/test_selftests_superseded.sh (forsgren#744)
#
# Self-test of Scripts/selftests_superseded.sh, the question the report and the
# failure_issue job of selftests.yml ask before they push the outcome or open an
# issue: is a newer Self-tests run on main? Against a stub gh on PATH that
# answers the run list from a JSON file and records its arguments (no network,
# no token). Cases:
#   1. the run is the newest: prints `newest`, exit 0
#   2. one newer run exists: prints `superseded <id> <sha>` of it, exit 0
#   3. two newer runs: the newest of them (highest id, whatever the order in
#      the answer) is named
#   4. only older runs and the run itself: `newest`
#   5. the list is empty: `newest`
#   6. a newer run of any status (cancelled, in_progress, queued, failure)
#      supersedes
#   7. the API call names the workflow selftests.yml, the repository and the
#      branch
#   8. gh fails: exit 1, named, nothing on stdout (no `newest`)
#   9. the answer is no run list (an error object, not JSON, empty): exit 1,
#      named, nothing on stdout
#   10. each argument missing or malformed: exit 64, named, gh never called
# Mutation proofs:
#   A. a script that always says newest: case 2 catches it
#   B. the comparison turned round (older runs supersede): case 1 catches it
#   C. the gh failure turned into `newest`: case 8 catches it

set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
REPO="$(pwd)"

# shellcheck source=Scripts/lib_selftest.sh
source Scripts/lib_selftest.sh
selftest_begin "self-tests superseded self-test"

TARGET="${REPO}/Scripts/selftests_superseded.sh"
[[ -x "$TARGET" ]] || selftest_abort "${TARGET} is missing or not executable"

SHA_NEW="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
SHA_NEWER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
SHA_OLD="cccccccccccccccccccccccccccccccccccccccc"
mkdir -p "${TMP}/bin"
cat > "${TMP}/bin/gh" << 'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${STUB_LOG}"
[[ "${STUB_GH_RC:-0}" == 0 ]] || exit "${STUB_GH_RC}"
cat "${STUB_ANSWER}"
STUB
chmod +x "${TMP}/bin/gh"

# runs <id:sha:status>...: the stub's answer, a run list in the API's shape.
runs() {
  local out='{"total_count":0,"workflow_runs":[' sep="" r id sha status
  for r in "$@"; do
    IFS=: read -r id sha status <<< "$r"
    out+="${sep}{\"id\":${id},\"head_sha\":\"${sha}\",\"status\":\"${status}\",\"conclusion\":null,\"head_branch\":\"main\"}"
    sep=","
  done
  printf '%s]}' "$out" > "${TMP}/answer"
}

# run_it <script> [VAR=value...]: the script for run 100 of acme/widget on
# main, with the stub gh; OUT (stdout and stderr), RC, the stub's log.
run_it() {
  local script="$1"
  shift
  : > "${TMP}/log"
  capture env PATH="${TMP}/bin:${PATH}" STUB_LOG="${TMP}/log" STUB_ANSWER="${TMP}/answer" "$@" \
    "$script" acme/widget 100 main
}
# stdout_of <script> [VAR=value...]: only the stdout of the same run, in STDOUT.
stdout_of() {
  local script="$1"
  shift
  STDOUT="$(env PATH="${TMP}/bin:${PATH}" STUB_LOG="${TMP}/log" STUB_ANSWER="${TMP}/answer" "$@" "$script" acme/widget 100 main 2> /dev/null)"
}
gh_calls() { wc -l < "${TMP}/log" | tr -d ' '; }

# Case 1
runs "100:${SHA_OLD}:in_progress" "99:${SHA_OLD}:completed"
run_it "$TARGET"
want_exit "1. the newest run says newest" 0 "newest"
stdout_of "$TARGET"
if [[ "$STDOUT" == "newest" ]]; then echo "  ok: 1. exactly that line"; else fail "1. the output is not the single line newest: ${STDOUT}"; fi

# Case 2
runs "200:${SHA_NEW}:completed" "100:${SHA_OLD}:in_progress"
run_it "$TARGET"
want_exit "2. a newer run supersedes" 0 "superseded 200 ${SHA_NEW}"
stdout_of "$TARGET"
if [[ "$STDOUT" == "superseded 200 ${SHA_NEW}" ]]; then echo "  ok: 2. exactly that line"; else fail "2. the output is not the single superseded line: ${STDOUT}"; fi

# Case 3
runs "200:${SHA_NEW}:completed" "300:${SHA_NEWER}:queued" "100:${SHA_OLD}:in_progress"
run_it "$TARGET"
want_exit "3. two newer runs: the newest decides" 0 "superseded 300 ${SHA_NEWER}"

# Case 4
runs "99:${SHA_OLD}:completed" "98:${SHA_OLD}:completed" "100:${SHA_OLD}:in_progress"
run_it "$TARGET"
want_exit "4. only older runs and the run itself" 0 "newest"

# Case 5
runs
run_it "$TARGET"
want_exit "5. an empty list" 0 "newest"

# Case 6
for st in cancelled in_progress queued failure; do
  runs "200:${SHA_NEW}:${st}" "100:${SHA_OLD}:in_progress"
  run_it "$TARGET"
  want_exit "6. a newer run of status ${st} supersedes" 0 "superseded 200 ${SHA_NEW}"
done

# Case 7
runs "100:${SHA_OLD}:in_progress"
run_it "$TARGET"
if grep -qF -- "repos/acme/widget/actions/workflows/selftests.yml/runs?branch=main" "${TMP}/log" && [[ "$(gh_calls)" == 1 ]]; then echo "  ok: 7. one API call, as asked"; else fail "7. the stub saw: $(cat "${TMP}/log")"; fi

# Case 8
runs "200:${SHA_NEW}:completed"
run_it "$TARGET" STUB_GH_RC=1
want_exit "8. a failing gh is red, named" 1 "gh could not list the Self-tests runs of acme/widget on main"
stdout_of "$TARGET" STUB_GH_RC=1
if [[ -z "$STDOUT" ]]; then echo "  ok: 8. nothing on stdout"; else fail "8. stdout holds '${STDOUT}' although gh failed"; fi

# Case 9
for answer in '{"message":"Resource not accessible by integration"}' 'not json at all' ''; do
  printf '%s' "$answer" > "${TMP}/answer"
  run_it "$TARGET"
  want_exit "9. an answer that is no run list ('${answer:0:20}') is red" 1 "is no run list"
  stdout_of "$TARGET"
  if [[ -z "$STDOUT" ]]; then echo "  ok: 9. nothing on stdout"; else fail "9. stdout holds '${STDOUT}' for an answer that is no run list"; fi
done

# Case 10
runs "100:${SHA_OLD}:in_progress"
for args in "acme 100 main" "acme/widget 10a main" "acme/widget 100 ma?in" "acme/widget 100" ""; do
  : > "${TMP}/log"
  # The arguments are split on purpose: one word each.
  # shellcheck disable=SC2086
  capture env PATH="${TMP}/bin:${PATH}" STUB_LOG="${TMP}/log" STUB_ANSWER="${TMP}/answer" "$TARGET" $args
  want_exit "10. '${args}' is refused" 64 "selftests_superseded"
  if [[ -s "${TMP}/log" ]]; then fail "10. gh was called with '${args}'"; fi
done

# Mutation proofs.
M="${TMP}/mut"
if selftest_mutant "$TARGET" "${M}/A/selftests_superseded.sh" 's/^echo "[$]verdict"$/echo newest/'; then
  runs "200:${SHA_NEW}:completed" "100:${SHA_OLD}:in_progress"
  stdout_of "${M}/A/selftests_superseded.sh"
  if [[ "$STDOUT" == "newest" ]]; then echo "  ok: mutation proof A: a script that always says newest is seen, which case 2 catches (an old run would push over the newer one)"; else fail "mutation proof A: the mutant did not say newest: ${STDOUT}"; fi
fi
if selftest_mutant "$TARGET" "${M}/B/selftests_superseded.sh" "s/select(.id > [\$]run)/select(.id < \$run)/"; then
  runs "100:${SHA_OLD}:in_progress" "99:${SHA_OLD}:completed"
  stdout_of "${M}/B/selftests_superseded.sh"
  if [[ "$STDOUT" == "superseded 99 ${SHA_OLD}" ]]; then echo "  ok: mutation proof B: the comparison turned round makes an older run supersede, which case 1 catches"; else fail "mutation proof B: ${STDOUT}"; fi
fi
if selftest_mutant "$TARGET" "${M}/C/selftests_superseded.sh" 's/^  echo "❌ selftests_superseded: gh could not.*$/  echo newest; exit 0/'; then
  runs "200:${SHA_NEW}:completed"
  run_it "${M}/C/selftests_superseded.sh" STUB_GH_RC=1
  if [[ "$RC" == 0 && "$OUT" == *newest* ]]; then echo "  ok: mutation proof C: a failed API call turned into newest is seen, which case 8 catches (it would push over a newer run)"; else fail "mutation proof C: rc ${RC}, ${OUT}"; fi
fi

selftest_end "the superseded check of a Self-tests run is wrong or hides a failing API" "self-tests superseded: a newer run on main (any status, the newest named) makes a run superseded, the newest run says newest, a failing or unreadable API call is red with nothing on stdout, and a malformed argument is refused"
