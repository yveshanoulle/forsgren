#!/usr/bin/env bash
# Scripts/test_dependabot_merge_policy.sh
#
# Self-test for Scripts/dependabot_merge_policy.sh (forsgren#664) and
# for the pin of .github/workflows/dependabot_merge.yml (the caller) and
# .github/dependabot-merge.conf. No network: a fake gh on PATH answers each
# API read from a fixture, and every case must give its exit code and name
# its reason.
#   1. eligible: an Actions patch or minor pin, an npm development patch or
#      minor (forsgren#677), a group whose members are all allowed; with a
#      fixture config whose npm development minor rule names puppeteer-core
#      (the named form, forsgren#674), a puppeteer-core development minor,
#      alone and grouped with a patch; the record names the repository, each
#      dependency old -> new, the head commit and each check, and goes to
#      the step summary too
#   2. not an allowed update: a group with one runtime member, an npm
#      development major, an npm runtime patch, a major, Docker, a Go module,
#      an indirect npm update, a branch outside dependabot/<ecosystem>/; with
#      the named-rule fixture config: a development minor of another package
#      (also one named like puppeteer-core, and grouped with a
#      puppeteer-core minor), a puppeteer-core major, puppeteer-core as a
#      production dependency
#      forsgren#738: github.com/golangci/golangci-lint/v2 patch and minor
#      are the one Go module allowed: eligible alone, not with a failing
#      workflow, not as a major or an indirect dependency, not a group
#      another module named like it
#      forsgren#741: golang.org/x/tools and golang.org/x/vuln patch and
#      minor too: eligible alone, together (PR 739's group) and with
#      golangci-lint/v2 (forsgren#737's group); not with go.yaml.in/yaml/v3
#      or an indirect module, not as a major, not golang.org/x/net, not
#      golang.org/x/tools/gopls
#   3. an author other than dependabot[bot]; 3b. a head repository that is
#      another one or deleted (null), an ecosystem-shaped branch outside
#      dependabot/, a head that moved since the run (and one that did not)
#   4. expected checks: failed, cancelled, skipped, timed out, action
#      required, queued, in progress, pending, a success on a run not
#      completed, missing, stale (an old head commit only), a run of the same
#      name from another file, an older green run under a newer red one
#   5. mergeability and freshness: behind main, not mergeable, not clean, not
#      computed after the retries (read 3 times), computed on the second read,
#      closed
#   6. API errors and unreadable answers: a failed read of each kind, an
#      answer that is not JSON, a runs answer without its list, a compare
#      answer without behind_by, commit metadata missing, unclosed, with a line
#      it does not understand (also in a group's last member), two blocks, a
#      member without update-type, a head that is not a commit id
#   7. the config missing, without a workflow, with a line not understood,
#      an allow line with two fields or two dependency names
#   8. usage: no number, a number that is not one, no GITHUB_REPOSITORY
#   9. read only: every gh call of every case is a plain GET
#  10. this repository's config and its merge workflow, a caller of the
#      reusable .github/workflows/dependabot_merge_policy.yml (forsgren#666,
#      whose own pin is Scripts/test_dependabot_merge_policy_workflow.sh):
#      every expected workflow file exists under its name and runs on
#      pull_request; every workflow that runs on pull_request is expected;
#      Go modules, Docker and majors are not allowed; the allow lines are
#      exactly the pinned four; the caller starts on
#      exactly the expected workflows, completed, has no other trigger
#      (never workflow_call, so it cannot be taken for auto_update.yml), the
#      minimal three permissions, exactly one zizmor ignore,
#      dangerous-triggers on the workflow_run: line, one job that calls the
#      local reusable file and has no steps of its own, this repository's
#      config as settings-file, DEPENDABOT_AUTOMERGE as the mode, and
#      DEPENDABOT_MERGE_TOKEN passed by name as its only secret (never
#      secrets: inherit)
#  11. the merge token check (.github/workflows/dependabot_merge_token_check.yml):
#      workflow_dispatch only, contents: read alone, DEPENDABOT_MERGE_TOKEN
#      through env: and no other secret, never printed or traced, its length,
#      prefix and push permission reported, no REST write, GraphQL only as a
#      query (no -X, --method or --input, no mutation), ubuntu-latest;
#      forsgren#670: its run: block runs with a fake gh, and the GraphQL read
#      gh pr merge does (a pull request's commits) allowed is green with its
#      ✅ line, refused or with no pull request to read red with its ❌ line,
#      the permissions.push line naming the owner's role and never calling
#      the token usable
#  12. deny rules (forsgren#668), on a fixture config that allows Actions
#      patch and minor: a forsgren bump is not eligible and listed DENIED;
#      another Actions minor still is; a group's second member denied; a
#      name in another case; a prefix pattern (and a name that only starts
#      like it); a deny rule of another ecosystem; deny lines with one field,
#      two names or * inside; with a github_actions deny rule the changed
#      workflow files are read (once, 100 to a page; never without one): a
#      denied reference the metadata does not name, a composite action's
#      action.yaml, a uses: line it cannot read, a workflow file without a
#      patch, a files list not read whole or without changed_files, a file
#      without a filename, an answer that is no list, a failed read and
#      unreadable metadata are not eligible; local, docker and comment lines
#      and files that are no workflow are read as not denied
# Mutation proofs: copies of the policy with one condition weakened (a check
# not completed with success taken as green, every update allowed, a head
# behind main taken as fresh, a rule that names a dependency allowing every
# dependency, any update type, any dependency type (these three on the
# named-rule fixture config), any author, any head repository, any branch
# prefix, a head that moved, a state other than clean, a failed read that
# does not block, the oldest run deciding; forsgren#668: the deny rule
# ignored, checked on the first member only, compared case-sensitively, a
# uses: line it cannot read taken as allowed, the changed workflow files not
# read) must each turn a red case green; copies of the caller (among them: a write permission, another
# trigger, the zizmor ignore moved or doubled, steps of its own, a call of a
# branch, the switch forced on, secrets: inherit) and of the token check
# with one rule broken must each be judged red; copies of the token check's
# step that go on after a refused GraphQL read or take no pull request as
# proof must each be judged wrong when run.

set -euo pipefail

cd "$(dirname "$0")/.." || exit 1

# shellcheck source=Scripts/lib_selftest.sh
source Scripts/lib_selftest.sh
# shellcheck source=Scripts/lib_has.sh
source Scripts/lib_has.sh
selftest_begin "dependabot merge policy self-test"

POLICY="Scripts/dependabot_merge_policy.sh"
CONF=".github/dependabot-merge.conf"
MERGE_WF=".github/workflows/dependabot_merge.yml"
CALLED_WF=".github/workflows/dependabot_merge_policy.yml"
[[ -x "$POLICY" ]] || selftest_abort "${POLICY} does not exist or is not executable — no Dependabot pull request would ever be judged"
REPO_ROOT="$(pwd)"
# D and B stand for a dollar sign and a backtick inside double quotes, so the
# expected texts read as written without a shellcheck suppression.
D='$'
B='`'

SHA=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
OLD=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb

# The fake gh: logs its arguments, fails a read when fail.<kind> exists, and
# answers the n-th read of a kind with <kind>.<n>.json when that exists, else
# <kind>.json.
mkdir -p "${TMP}/bin"
cat > "${TMP}/bin/gh" << 'FAKE'
#!/usr/bin/env bash
D="$FAKE_GH_DIR"
echo "$*" >> "$D/calls.log"
[ "$1" = api ] && [ "$#" -eq 2 ] || { echo "fake gh: unexpected call: $*" >&2; exit 64; }
case "$2" in
  */pulls/*/files*) kind=files ;;
  */pulls/*/commits\?*) kind=commit ;;
  */pulls/*) kind=pr ;;
  */actions/runs*) kind=runs ;;
  */compare/main...*) kind=compare ;;
  */compare/*) kind=contained ;;
  *) echo "fake gh: unexpected path $2" >&2; exit 64 ;;
esac
n=$(($(cat "$D/count.$kind" 2> /dev/null || echo 0) + 1))
echo "$n" > "$D/count.$kind"
[ ! -e "$D/fail.$kind" ] || { echo "HTTP 502: Bad Gateway (fake)" >&2; exit 1; }
if [ -e "$D/$kind.$n.json" ]; then cat "$D/$kind.$n.json"; else cat "$D/$kind.json"; fi
FAKE
chmod +x "${TMP}/bin/gh"

# message <member...>: a Dependabot commit message whose updated-dependencies
# block lists one member per argument "name|type|update|from|to".
message() {
  local m name type upd from to
  echo "bump dependencies"
  echo
  for m in "$@"; do
    IFS='|' read -r name type upd from to <<< "$m"
    echo "Updates \`$name\` from $from to $to"
  done
  echo "---"
  echo "updated-dependencies:"
  for m in "$@"; do
    IFS='|' read -r name type upd from to <<< "$m"
    printf -- '- dependency-name: "%s"\n  dependency-version: %s\n  dependency-type: %s\n  update-type: version-update:%s\n' \
      "$name" "$to" "$type" "$upd"
  done
  echo "..."
  echo
  echo "Signed-off-by: dependabot[bot] <support@github.com>"
}

# fixture <case dir> <branch> <member...>: an eligible pull request on that
# branch with those members, both expected workflows green for the head
# commit, mergeable, clean and not behind main.
fixture() {
  local d="$1" branch="$2"
  shift 2
  mkdir -p "$d"
  jq -n --arg sha "$SHA" --arg ref "$branch" '{number: 7, title: "bump dependencies", state: "open",
    user: {login: "dependabot[bot]"}, head: {sha: $sha, ref: $ref, repo: {full_name: "owner/repo"}}, base: {ref: "main", repo: {default_branch: "main"}},
    mergeable: true, mergeable_state: "clean", body: "Dependabot pull request"}' > "$d/pr.json"
  # The pull request's commits (pulls/<n>/commits): one, Dependabot's, the head.
  jq -n --arg msg "$(message "$@")" --arg sha "$SHA" --arg old "$OLD" '[{sha: $sha, author: {login: "dependabot[bot]"},
    committer: {login: "web-flow"}, parents: [{sha: $old}], commit: {message: $msg, verification: {verified: true}}}]' > "$d/commit.json"
  jq -n --arg sha "$SHA" '{workflow_runs: [
    {id: 11, name: "Quality", path: ".github/workflows/quality.yml", head_sha: $sha, status: "completed", conclusion: "success"},
    {id: 12, name: "DCO", path: ".github/workflows/dco.yml", head_sha: $sha, status: "completed", conclusion: "success"}]}' > "$d/runs.json"
  echo '{"behind_by": 0, "ahead_by": 1}' > "$d/compare.json"
  echo '{"behind_by": 0, "ahead_by": 3}' > "$d/contained.json"
}
ACTIONS_BRANCH=dependabot/github_actions/actions/checkout-7.0.2
NPM_BRANCH=dependabot/npm_and_yarn/npm-tooling-0123456789
ACTIONS_PATCH="actions/checkout|direct:production|semver-patch|7.0.1|7.0.2"
NPM_DEV_PATCH="htmlhint|direct:development|semver-patch|1.9.2|1.9.3"
PUPPETEER_MINOR="puppeteer-core|direct:development|semver-minor|25.16.0|25.17.0"

# edit <file> <jq filter>: changes a fixture in place.
edit() { jq "$2" "$1" > "$1.new" && mv "$1.new" "$1"; }

N=0
# new_case <branch> <member...>: a fresh eligible fixture in a new directory,
# which it leaves in d.
new_case() {
  N=$((N + 1))
  d="${TMP}/case${N}"
  fixture "$d" "$@"
}

# The named-rule fixture config (forsgren#674's form): this repository's
# allow lines before forsgren#677, whose npm development minor rule names
# puppeteer-core alone, and the same two workflows. The cases that prove the
# name filter run against it, so they keep proving it whatever the real
# config allows.
NAMED_CONF="${TMP}/named.conf"
printf '%s\n' "allow github_actions * semver-patch" "allow github_actions * semver-minor" \
  "allow npm_and_yarn direct:development semver-patch" \
  "allow npm_and_yarn direct:development semver-minor puppeteer-core" \
  "workflow .github/workflows/quality.yml Quality" "workflow .github/workflows/dco.yml DCO" > "$NAMED_CONF"

# named_case <branch> <member...>: new_case, judged with the named-rule
# fixture config (its merge.conf), mutation proofs included.
named_case() {
  new_case "$@"
  cp "$NAMED_CONF" "$d/merge.conf"
}

# run_policy <case dir> [conf]: runs ${SCRIPT:-$POLICY} on pull request 7 with
# the fake gh, with the conf given, else the case's own merge.conf, else this
# repository's; OUT and RC as capture leaves them, the output also in out.txt.
run_policy() {
  local conf="${2:-$REPO_ROOT/$CONF}"
  [[ -n "${2:-}" || ! -f "$1/merge.conf" ]] || conf="$1/merge.conf"
  capture env FAKE_GH_DIR="$1" PATH="${TMP}/bin:${PATH}" GITHUB_REPOSITORY=owner/repo \
    DEPENDABOT_MERGE_RETRY_SECONDS=0 DEPENDABOT_MERGE_CONF="$conf" \
    DEPENDABOT_MERGE_EXPECTED_HEAD="${EXPECT_HEAD:-}" GITHUB_STEP_SUMMARY="$1/summary.md" "${SCRIPT:-$POLICY}" 7
  printf '%s\n' "$OUT" > "$1/out.txt"
}

# expect <case dir> <exit code> <text the record must hold> <label>
expect() {
  run_policy "$1"
  want_exit "$4" "$2" "$3"
}

# 1 eligible
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
expect "$d" 0 "Decision: ELIGIBLE" "1. an Actions patch pin with everything green is eligible"
if grep -qF "${B}actions/checkout${B} (github_actions, direct:production, version-update:semver-patch): 7.0.1 → 7.0.2, allowed" "$d/out.txt" &&
  grep -qF "Head commit: $SHA" "$d/out.txt" && grep -qF "Quality: completed, success (run 11)" "$d/out.txt" &&
  grep -qF "DCO: completed, success (run 12)" "$d/out.txt" && grep -qF "Repository: owner/repo" "$d/out.txt"; then
  echo "  ok: 1. the record names the repository, the dependency old → new, the head commit and each check"
else
  fail "1. the record lacks a field: $(cat "$d/out.txt")"
fi
if cmp -s "$d/out.txt" "$d/summary.md"; then echo "  ok: 1. the record goes to the step summary too"; else fail "1. the step summary differs from the record"; fi
new_case "$ACTIONS_BRANCH" "actions/setup-node|direct:production|semver-minor|6.0.0|6.1.0"
expect "$d" 0 "Decision: ELIGIBLE" "1. an Actions minor pin is eligible"
new_case "$NPM_BRANCH" "$NPM_DEV_PATCH"
expect "$d" 0 "Decision: ELIGIBLE" "1. an npm development patch is eligible"
new_case "$NPM_BRANCH" "$NPM_DEV_PATCH" "jscpd|direct:development|semver-patch|5.4.2|5.4.3"
expect "$d" 0 "Decision: ELIGIBLE" "1. a grouped pull request whose members are all allowed is eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH" "actions/setup-go|direct:production|semver-minor|6.0.0|6.1.0"
expect "$d" 0 "Decision: ELIGIBLE" "1. a grouped Actions pull request of a patch and a minor is eligible"
new_case "$NPM_BRANCH" "htmlhint|direct:development|semver-minor|1.9.2|1.10.0"
expect "$d" 0 "${B}htmlhint${B} (npm_and_yarn, direct:development, version-update:semver-minor): 1.9.2 → 1.10.0, allowed" "1. an npm development minor is eligible (forsgren#677)"
named_case "$NPM_BRANCH" "$PUPPETEER_MINOR"
expect "$d" 0 "${B}puppeteer-core${B} (npm_and_yarn, direct:development, version-update:semver-minor): 25.16.0 → 25.17.0, allowed" "1. named-rule config: a puppeteer-core development minor is eligible (forsgren#674)"
named_case "$NPM_BRANCH" "$PUPPETEER_MINOR" "$NPM_DEV_PATCH"
expect "$d" 0 "Decision: ELIGIBLE" "1. named-rule config: a group of a puppeteer-core minor and a development patch is eligible"

# 2 not an allowed update
new_case "$NPM_BRANCH" "$NPM_DEV_PATCH" "left-pad|direct:production|semver-patch|1.3.0|1.3.1"
expect "$d" 1 "${B}left-pad${B} is not an allowed update (npm_and_yarn, direct:production" "2. a group with one runtime member is not eligible"
new_case "$NPM_BRANCH" "htmlhint|direct:development|semver-major|1.10.0|2.0.0"
expect "$d" 1 "${B}htmlhint${B} is not an allowed update (npm_and_yarn, direct:development, version-update:semver-major)" "2. an npm development major is not eligible"
named_case "$NPM_BRANCH" "htmlhint|direct:development|semver-minor|1.9.2|1.10.0"
expect "$d" 1 "${B}htmlhint${B} is not an allowed update (npm_and_yarn, direct:development, version-update:semver-minor)" "2. named-rule config: a development minor of another package is not eligible"
DEV_MINOR_CASE="$d"
named_case "$NPM_BRANCH" "puppeteer|direct:development|semver-minor|25.16.0|25.17.0"
expect "$d" 1 "${B}puppeteer${B} is not an allowed update (npm_and_yarn, direct:development, version-update:semver-minor)" "2. named-rule config: a development minor of another package named like puppeteer-core is not eligible"
named_case "$NPM_BRANCH" "$PUPPETEER_MINOR" "htmlhint|direct:development|semver-minor|1.9.2|1.10.0"
expect "$d" 1 "${B}htmlhint${B} is not an allowed update (npm_and_yarn, direct:development, version-update:semver-minor)" "2. named-rule config: a group of a puppeteer-core minor and another development minor is not eligible"
named_case "$NPM_BRANCH" "puppeteer-core|direct:development|semver-major|25.17.0|26.0.0"
expect "$d" 1 "${B}puppeteer-core${B} is not an allowed update (npm_and_yarn, direct:development, version-update:semver-major)" "2. named-rule config: a puppeteer-core major is not eligible"
PUPPETEER_MAJOR_CASE="$d"
named_case "$NPM_BRANCH" "puppeteer-core|direct:production|semver-minor|25.16.0|25.17.0"
expect "$d" 1 "${B}puppeteer-core${B} is not an allowed update (npm_and_yarn, direct:production, version-update:semver-minor)" "2. named-rule config: puppeteer-core as a production dependency, minor, is not eligible"
PUPPETEER_PRODUCTION_CASE="$d"
new_case "$NPM_BRANCH" "left-pad|direct:production|semver-patch|1.3.0|1.3.1"
expect "$d" 1 "${B}left-pad${B} is not an allowed update" "2. an npm runtime patch is not eligible"
new_case "$ACTIONS_BRANCH" "actions/checkout|direct:production|semver-major|5.1.0|7.0.1"
expect "$d" 1 "version-update:semver-major" "2. a major update is not eligible"
new_case "dependabot/docker/node-26.1" "node|direct:production|semver-patch|26.0|26.1"
expect "$d" 1 "${B}node${B} is not an allowed update (docker" "2. a Docker update is not eligible"
new_case "dependabot/go_modules/go-modules-0123456789" "golang.org/x/net|direct:production|semver-patch|0.40.0|0.40.1"
expect "$d" 1 "${B}golang.org/x/net${B} is not an allowed update (go_modules" "2. a Go module update is not eligible"
new_case "dependabot/go_modules/go-1.27.5" "go|direct:production|semver-patch|1.27.4|1.27.5"
expect "$d" 1 "${B}go${B} is not an allowed update (go_modules" "2. a Go toolchain update is not eligible"
# forsgren#738: golangci-lint/v2 patch and minor are the one Go module that
# merges on its own; every other Go module, major updates and a group with
# any other member stay manual.
GOLANGCI="github.com/golangci/golangci-lint/v2"
GO_BRANCH="dependabot/go_modules/go-modules-0123456789"
new_case "$GO_BRANCH" "$GOLANGCI|direct:production|semver-minor|2.14.0|2.15.0"
expect "$d" 0 "Decision: ELIGIBLE" "1. forsgren#738: a golangci-lint/v2 minor alone with everything green is eligible"
new_case "$GO_BRANCH" "$GOLANGCI|direct:production|semver-patch|2.14.0|2.14.1"
expect "$d" 0 "Decision: ELIGIBLE" "1. forsgren#738: a golangci-lint/v2 patch alone with everything green is eligible"
new_case "$GO_BRANCH" "$GOLANGCI|direct:production|semver-minor|2.14.0|2.15.0"
edit "$d/runs.json" '(.workflow_runs[] | select(.name == "Quality") | .conclusion) = "failure"'
expect "$d" 1 "Quality is completed, failure, not completed with success (run 11)" "4. forsgren#738: a golangci-lint/v2 minor with a failing workflow is not eligible"
new_case "$GO_BRANCH" "$GOLANGCI|direct:production|semver-major|2.15.0|3.0.0"
expect "$d" 1 "${B}${GOLANGCI}${B} is not an allowed update (go_modules, direct:production, version-update:semver-major)" "2. forsgren#738: a golangci-lint/v2 major is not eligible"
XT="golang.org/x/tools|direct:production|semver-minor|0.50.0|0.52.0"
XV="golang.org/x/vuln|direct:production|semver-minor|1.8.0|1.10.0"
GL="$GOLANGCI|direct:production|semver-minor|2.14.0|2.15.0"
new_case "$GO_BRANCH" "$XT"
expect "$d" 0 "Decision: ELIGIBLE" "1. forsgren#741: a golang.org/x/tools minor alone with everything green is eligible"
new_case "$GO_BRANCH" "$XV"
expect "$d" 0 "Decision: ELIGIBLE" "1. forsgren#741: a golang.org/x/vuln minor alone with everything green is eligible"
new_case "$GO_BRANCH" "$XT" "$XV"
expect "$d" 0 "Decision: ELIGIBLE" "1. forsgren#741: the group of PR 739 (x/tools 0.50 to 0.52, x/vuln 1.8 to 1.10) with all workflows green is eligible"
new_case "$GO_BRANCH" "$GL" "$XT" "$XV"
expect "$d" 0 "Decision: ELIGIBLE" "1. forsgren#741: forsgren#737's group (golangci-lint/v2, x/tools and x/vuln minors) is eligible"
new_case "$GO_BRANCH" "$XT" "$XV"
edit "$d/runs.json" '(.workflow_runs[] | select(.name == "DCO") | .conclusion) = "failure"'
expect "$d" 1 "DCO is completed, failure, not completed with success" "4. forsgren#741: the x/tools and x/vuln group with a failing workflow is not eligible"
new_case "$GO_BRANCH" "$XT" "go.yaml.in/yaml/v3|direct:production|semver-minor|3.0.3|3.1.0"
expect "$d" 1 "${B}go.yaml.in/yaml/v3${B} is not an allowed update (go_modules, direct:production, version-update:semver-minor)" "2. forsgren#741: a group of an x/tools minor and a go.yaml.in/yaml/v3 minor is not eligible"
new_case "$GO_BRANCH" "$XT" "golang.org/x/sys|indirect|semver-minor|0.40.0|0.41.0"
expect "$d" 1 "${B}golang.org/x/sys${B} is not an allowed update (go_modules, indirect" "2. forsgren#741: a group of an x/tools minor and an indirect module is not eligible"
new_case "$GO_BRANCH" "golang.org/x/tools|direct:production|semver-major|0.50.0|1.0.0"
expect "$d" 1 "${B}golang.org/x/tools${B} is not an allowed update (go_modules, direct:production, version-update:semver-major)" "2. forsgren#741: a golang.org/x/tools major is not eligible"
new_case "$GO_BRANCH" "golang.org/x/net|direct:production|semver-minor|0.40.0|0.41.0"
expect "$d" 1 "${B}golang.org/x/net${B} is not an allowed update (go_modules, direct:production, version-update:semver-minor)" "2. forsgren#741: another golang.org/x module (x/net) minor is not eligible"
XNET_MINOR_CASE="$d"
new_case "$GO_BRANCH" "golang.org/x/tools/gopls|direct:production|semver-minor|0.20.0|0.21.0"
expect "$d" 1 "${B}golang.org/x/tools/gopls${B} is not an allowed update (go_modules" "2. forsgren#741: a module named like golang.org/x/tools (x/tools/gopls) is not eligible"
new_case "$GO_BRANCH" "$GL" "golang.org/x/tools|direct:production|semver-major|0.50.0|1.0.0"
expect "$d" 1 "${B}golang.org/x/tools${B} is not an allowed update (go_modules, direct:production, version-update:semver-major)" "2. forsgren#741: a group of a golangci-lint/v2 minor and an x/tools major is not eligible"
new_case "$GO_BRANCH" "github.com/golangci/golangci-lint|direct:production|semver-minor|1.0.0|1.1.0"
expect "$d" 1 "${B}github.com/golangci/golangci-lint${B} is not an allowed update (go_modules" "2. forsgren#738: a module named like golangci-lint/v2 (without /v2) is not eligible"
new_case "$GO_BRANCH" "$GOLANGCI|indirect|semver-minor|2.14.0|2.15.0"
expect "$d" 1 "${B}${GOLANGCI}${B} is not an allowed update (go_modules, indirect" "2. forsgren#738: golangci-lint/v2 as an indirect dependency is not eligible"
new_case "$NPM_BRANCH" "glob|indirect|semver-patch|14.0.3|14.0.4"
expect "$d" 1 "${B}glob${B} is not an allowed update (npm_and_yarn, indirect" "2. an indirect npm update is not eligible"
new_case "dependabot/npm_and_yarn/x" "$NPM_DEV_PATCH"
edit "$d/pr.json" '.head.ref = "renovate/htmlhint"'
expect "$d" 1 "does not name a Dependabot ecosystem" "2. a branch outside dependabot/<ecosystem>/ is not eligible"

# 3 author
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.user.login = "someone"'
expect "$d" 1 "author is 'someone', not dependabot[bot]" "3. an author other than dependabot[bot] is not eligible"
AUTHOR_CASE="$d"

# 3b head repository, branch and head commit
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.head.repo.full_name = "someone/repo"'
expect "$d" 1 "head repository is 'someone/repo', not owner/repo" "3b. a head repository that is another one is not eligible"
REPO_CASE="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.head.repo = null'
expect "$d" 1 "head repository unknown (deleted or not readable), not owner/repo" "3b. a deleted head repository (null) is not eligible"
new_case "renovate/github_actions/actions/checkout-7.0.2" "$ACTIONS_PATCH"
expect "$d" 1 "branch 'renovate/github_actions/actions/checkout-7.0.2' does not name a Dependabot ecosystem" "3b. an ecosystem-shaped branch outside dependabot/ is not eligible"
BRANCH_CASE="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
EXPECT_HEAD="$SHA" expect "$d" 0 "Decision: ELIGIBLE" "3b. a head that is still the commit the run was for is eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
EXPECT_HEAD="$OLD" expect "$d" 1 "head commit $SHA is not the commit the run was for ($OLD); the pull request moved" "3b. a pull request whose head moved since the run is not eligible"
MOVED_CASE="$d"

# 4 expected checks
for result in failure cancelled skipped timed_out action_required; do
  new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
  edit "$d/runs.json" "(.workflow_runs[] | select(.name == \"DCO\") | .conclusion) = \"$result\""
  expect "$d" 1 "DCO is completed, $result, not completed with success (run 12)" "4. a $result check is not eligible"
done
FAILED_CASE="${TMP}/case$((N - 4))"
for status in queued in_progress pending; do
  new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
  edit "$d/runs.json" "(.workflow_runs[] | select(.name == \"Quality\")) |= (.status = \"$status\" | .conclusion = null)"
  expect "$d" 1 "Quality is $status, null, not completed with success (run 11)" "4. a $status check is not eligible"
done
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/runs.json" '(.workflow_runs[] | select(.name == "Quality") | .status) = "in_progress"'
expect "$d" 1 "Quality is in_progress, success, not completed with success" "4. a success conclusion on a run not completed (an ambiguous answer) is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/runs.json" 'del(.workflow_runs[] | select(.name == "DCO"))'
expect "$d" 1 "DCO has no run for the head commit $SHA" "4. a missing check is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
jq --arg old "$OLD" '(.workflow_runs[] | select(.name == "Quality") | .head_sha) = $old' "$d/runs.json" > "$d/runs.new" && mv "$d/runs.new" "$d/runs.json"
expect "$d" 1 "Quality has no run for the head commit $SHA" "4. a green run for an old head commit only (stale) is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/runs.json" '(.workflow_runs[] | select(.name == "Quality") | .path) = ".github/workflows/other.yml"'
expect "$d" 1 "Quality has no run for the head commit" "4. a run named Quality from another workflow file does not count"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/runs.json" '.workflow_runs += [{id: 21, name: "Quality", path: ".github/workflows/quality.yml", head_sha: .workflow_runs[0].head_sha, status: "completed", conclusion: "failure"}]'
expect "$d" 1 "Quality is completed, failure, not completed with success (run 21)" "4. the latest run of a workflow decides, not an older green one"
LATEST_CASE="$d"

# 5 mergeability and freshness
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/compare.json" '.behind_by = 2'
expect "$d" 1 "head is 2 commit(s) behind main" "5. a head behind main is not eligible"
BEHIND_CASE="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.mergeable = false | .mergeable_state = "dirty"'
expect "$d" 1 "not mergeable (mergeable false)" "5. mergeable false is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.mergeable_state = "unstable"'
expect "$d" 1 "mergeable state is 'unstable', not clean" "5. a mergeable state other than clean is not eligible"
UNCLEAN_CASE="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.mergeable = null | .mergeable_state = "unknown"'
expect "$d" 1 "mergeability not computed by GitHub after 3 read(s)" "5. mergeable null after the retries is not eligible"
if [[ "$(cat "$d/count.pr")" == 3 ]]; then echo "  ok: 5. an uncomputed mergeability is read 3 times"; else fail "5. the pull request was read $(cat "$d/count.pr") times, not 3"; fi
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
jq '.mergeable = null | .mergeable_state = "unknown"' "$d/pr.json" > "$d/pr.1.json"
expect "$d" 0 "Decision: ELIGIBLE" "5. a mergeability computed on the second read is used"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.state = "closed" | .mergeable = null | .mergeable_state = "unknown"'
expect "$d" 1 "pull request is closed, not open" "5. a closed pull request is not eligible"

# 6 API errors and unreadable answers
for kind in pr commit runs compare; do
  new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
  touch "$d/fail.$kind"
  expect "$d" 1 "GitHub API read failed:" "6. a failing gh read of the $kind is not eligible"
  [[ "$kind" != commit ]] || COMMIT_FAIL_CASE="$d"
done
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
echo "<html>502</html>" > "$d/runs.json"
expect "$d" 1 "GitHub API answer is not JSON: GET actions/runs" "6. an answer that is not JSON is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
echo '{"message": "no runs"}' > "$d/runs.json"
expect "$d" 1 "workflow runs answer has no workflow_runs list" "6. a runs answer without its list is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
echo '{"status": "diverged"}' > "$d/compare.json"
expect "$d" 1 "compare answer has no behind_by" "6. a compare answer without behind_by is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].commit.message = "bump actions/checkout from 7.0.1 to 7.0.2"'
expect "$d" 1 "commit metadata unreadable: no updated-dependencies block" "6. a commit message without metadata is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].commit.message |= sub("\n\\.\\.\\.\n\nSigned-off-by: [^\n]*"; "")'
expect "$d" 1 "commit metadata unreadable: updated-dependencies block not closed" "6. an unclosed metadata block is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].commit.message |= sub("  update-type"; "update-type")'
expect "$d" 1 "commit metadata unreadable: line not understood" "6. a metadata line it does not understand is not eligible"
new_case "$NPM_BRANCH" "$NPM_DEV_PATCH" "jscpd|direct:development|semver-patch|5.4.2|5.4.3"
edit "$d/commit.json" '.[0].commit.message |= sub("  dependency-type: direct:development\n  update-type: version-update:semver-patch\n\\.\\.\\."; "dependency-type: x\n...")'
expect "$d" 1 "commit metadata unreadable: line not understood: dependency-type: x" "6. a bad line in the last member of a group is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].commit.message += "\nupdated-dependencies:\n- dependency-name: x\n  update-type: version-update:semver-patch\n...\n"'
expect "$d" 1 "commit metadata unreadable: more than one updated-dependencies block" "6. two metadata blocks are not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].commit.message |= sub("  update-type: [^\n]*\n"; "")'
expect "$d" 1 "no update-type" "6. a member without update-type is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/pr.json" '.head.sha = "main"'
expect "$d" 1 "head commit 'main' is not a commit id" "6. a head that is not a commit id is not eligible"

# 7 config
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
run_policy "$d" "$d/none.conf"
want_exit "7. a missing config is not eligible" 1 "cannot be read"
printf 'allow github_actions * semver-patch\n' > "$d/noworkflow.conf"
run_policy "$d" "$d/noworkflow.conf"
want_exit "7. a config without workflows is not eligible" 1 "names no allow rule or no workflow"
printf 'allow github_actions * semver-patch\nworkflow .github/workflows/quality.yml Quality\nallwo npm_and_yarn * semver-patch\n' > "$d/typo.conf"
run_policy "$d" "$d/typo.conf"
want_exit "7. a config line not understood is not eligible" 1 "config line not understood: allwo"
printf 'allow npm_and_yarn direct:development semver-minor puppeteer-core htmlhint\nworkflow .github/workflows/quality.yml Quality\n' > "$d/fivefields.conf"
run_policy "$d" "$d/fivefields.conf"
want_exit "7. an allow line with more than one dependency name is not eligible" 1 "config line not understood: allow npm_and_yarn direct:development semver-minor puppeteer-core htmlhint"
printf 'allow npm_and_yarn semver-patch\nworkflow .github/workflows/quality.yml Quality\n' > "$d/twofields.conf"
run_policy "$d" "$d/twofields.conf"
want_exit "7. an allow line with two fields is not eligible" 1 "config line not understood: allow npm_and_yarn semver-patch"

# 12 deny rules (forsgren#668)
# The deny fixture config: Actions patch and minor and npm development patch
# and minor allowed, as an installation may have them, with deny rules for
# the reference the installation leaves to auto_update_level, for one npm
# development dependency and for a name prefix, and the same two workflows.
FORSGREN_REF="yveshanoulle/forsgren"
DENY_CONF="${TMP}/deny.conf"
printf '%s\n' "allow github_actions * semver-patch" "allow github_actions * semver-minor" \
  "allow npm_and_yarn direct:development semver-patch" "allow npm_and_yarn direct:development semver-minor" \
  "deny github_actions ${FORSGREN_REF}" "deny npm_and_yarn left-pad" "deny npm_and_yarn @acme/*" \
  "workflow .github/workflows/quality.yml Quality" "workflow .github/workflows/dco.yml DCO" > "$DENY_CONF"
FORSGREN_BRANCH=dependabot/github_actions/yveshanoulle/forsgren-1.9.0
FORSGREN_MINOR="${FORSGREN_REF}|direct:production|semver-minor|1.8.0|1.9.0"
SETUP_NODE_MINOR="actions/setup-node|direct:production|semver-minor|6.0.0|6.1.0"

# The same without the github_actions deny rule: with deny rules of other
# ecosystems only, the pull request's files are never read.
NPM_DENY_CONF="${TMP}/npmdeny.conf"
grep -v '^deny github_actions ' "$DENY_CONF" > "$NPM_DENY_CONF"

# workflow_files <case dir> <member...>: the pull request's files answer, one
# workflow file whose patch moves each member's uses: line from its old to its
# new version (the forsgren reference as a reusable workflow, the others as
# actions), and changed_files to match.
workflow_files() {
  local dir="$1" m name type upd from to ref patch="@@ -10,4 +10,4 @@ jobs:"
  shift
  for m in "$@"; do
    IFS='|' read -r name type upd from to <<< "$m"
    ref="$name"
    [[ "$name" != "$FORSGREN_REF" ]] || ref="${name}/.github/workflows/metrics.yml"
    patch+=$'\n'"-      - uses: ${ref}@${OLD} # v${from}"$'\n'"+      - uses: ${ref}@${SHA} # v${to}"
  done
  jq -n --arg p "$patch" '[{filename: ".github/workflows/ci.yml", status: "modified", patch: $p}]' > "$dir/files.json"
  edit "$dir/pr.json" '.changed_files = 1'
}

# package_files <case dir> <member...>: the files answer of an npm pull
# request, package.json moving each member's version.
package_files() {
  local dir="$1" m name type upd from to patch="@@ -20,4 +20,4 @@"
  shift
  for m in "$@"; do
    IFS='|' read -r name type upd from to <<< "$m"
    patch+=$'\n'"-    \"${name}\": \"${from}\","$'\n'"+    \"${name}\": \"${to}\","
  done
  jq -n --arg p "$patch" '[{filename: "package.json", status: "modified", patch: $p}]' > "$dir/files.json"
  edit "$dir/pr.json" '.changed_files = 1'
}

# add_line <case dir> <line>: one more line in the patch of the first file.
add_line() { jq --arg l "$2" '.[0].patch += "\n" + $l' "$1/files.json" > "$1/files.new" && mv "$1/files.new" "$1/files.json"; }

# deny_case <branch> <member...>: new_case judged with the deny fixture
# config, mutation proofs included, with the files answer of workflow_files
# for a github_actions branch and of package_files for any other.
deny_case() {
  local branch="$1"
  new_case "$@"
  cp "$DENY_CONF" "$d/merge.conf"
  shift
  if [[ "$branch" == dependabot/github_actions/* ]]; then workflow_files "$d" "$@"; else package_files "$d" "$@"; fi
}

deny_case "$FORSGREN_BRANCH" "$FORSGREN_MINOR"
expect "$d" 1 "${B}${FORSGREN_REF}${B} is denied by the rule 'deny github_actions ${FORSGREN_REF}' (github_actions, direct:production, version-update:semver-minor)" \
  "12. a forsgren bump above auto_update_level is not eligible, though Actions minor is allowed"
DENY_IGNORED_CASE="$d"
if grep -qF -- "- ${B}${FORSGREN_REF}${B} (github_actions, direct:production, version-update:semver-minor): 1.8.0 → 1.9.0, DENIED (deny github_actions ${FORSGREN_REF})" "$d/out.txt"; then
  echo "  ok: 12. the record lists the denied dependency as DENIED, with its rule"
else
  fail "12. the record does not list the denied dependency as DENIED: $(cat "$d/out.txt")"
fi
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
expect "$d" 0 "Decision: ELIGIBLE" "12. another Actions minor update is still eligible beside the deny rule"
deny_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH" "$FORSGREN_MINOR"
expect "$d" 1 "${B}${FORSGREN_REF}${B} is denied by the rule" "12. a group whose second member is denied is not eligible"
deny_case "$FORSGREN_BRANCH" "YvesHanoulle/Forsgren|direct:production|semver-minor|1.8.0|1.9.0"
expect "$d" 1 "${B}YvesHanoulle/Forsgren${B} is denied by the rule 'deny github_actions ${FORSGREN_REF}'" \
  "12. a denied name written in another case is denied (GitHub's owner and repository names ignore case)"
DENY_CASE_CASE="$d"
deny_case "$NPM_BRANCH" "@acme/ui|direct:development|semver-patch|2.0.0|2.0.1"
expect "$d" 1 "${B}@acme/ui${B} is denied by the rule 'deny npm_and_yarn @acme/*'" "12. a name that starts with a denied prefix (a pattern ending in *) is denied"
deny_case "$NPM_BRANCH" "@acmeco/ui|direct:development|semver-patch|2.0.0|2.0.1"
expect "$d" 0 "Decision: ELIGIBLE" "12. a name that only starts like a denied prefix is not denied"
deny_case "$NPM_BRANCH" "$NPM_DEV_PATCH" "left-pad|direct:development|semver-patch|1.3.0|1.3.1"
cp "$NPM_DENY_CONF" "$d/merge.conf"
expect "$d" 1 "${B}left-pad${B} is denied by the rule 'deny npm_and_yarn left-pad' (npm_and_yarn, direct:development, version-update:semver-patch)" \
  "12. an npm development patch an allow rule covers is not eligible when a deny rule names it (second member of a group)"
DENY_SECOND_CASE="$d"
deny_case "$ACTIONS_BRANCH" "left-pad|direct:production|semver-patch|1.3.0|1.3.1"
cp "$NPM_DENY_CONF" "$d/merge.conf"
expect "$d" 0 "Decision: ELIGIBLE" "12. a deny rule applies to its own ecosystem only"
deny_case "$NPM_BRANCH" "$NPM_DEV_PATCH"
printf 'allow npm_and_yarn * semver-patch\nworkflow .github/workflows/quality.yml Quality\ndeny npm_and_yarn\n' > "$d/deny1.conf"
run_policy "$d" "$d/deny1.conf"
want_exit "12. a deny line with one field is not eligible" 1 "config line not understood: deny npm_and_yarn"
printf 'allow npm_and_yarn * semver-patch\nworkflow .github/workflows/quality.yml Quality\ndeny npm_and_yarn left-pad htmlhint\n' > "$d/deny3.conf"
run_policy "$d" "$d/deny3.conf"
want_exit "12. a deny line with two names is not eligible" 1 "config line not understood: deny npm_and_yarn left-pad htmlhint"
printf 'allow npm_and_yarn * semver-patch\nworkflow .github/workflows/quality.yml Quality\ndeny npm_and_yarn *-pad\n' > "$d/denymid.conf"
run_policy "$d" "$d/denymid.conf"
want_exit "12. a deny pattern with * anywhere but at its end is not eligible" 1 "config line not understood: deny npm_and_yarn *-pad"
if [[ ! -e "$DENY_SECOND_CASE/count.files" ]]; then
  echo "  ok: 12. without a github_actions deny rule in play the pull request's files are not read"
else
  fail "12. an npm pull request judged by npm deny rules read the pull request's files"
fi

# 12 the changed workflow files: with a github_actions deny rule, every
# uses: line a pull request changes in a workflow file is held to the deny
# rules too, and a file or line it cannot read is not eligible.
deny_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
workflow_files "$d" "$ACTIONS_PATCH" "$FORSGREN_MINOR"
expect "$d" 1 "changed workflow file .github/workflows/ci.yml moves ${B}${FORSGREN_REF}/.github/workflows/metrics.yml${B}, denied by the rule 'deny github_actions ${FORSGREN_REF}'" \
  "12. a changed uses: line of a denied reference that the metadata does not name is not eligible"
FILES_UNREAD_CASE="$d"
if [[ "$(cat "$d/calls.log" | grep -c '^api repos/owner/repo/pulls/7/files?per_page=100$')" -eq 1 ]]; then
  echo "  ok: 12. the pull request's files are read once, 100 to a page"
else
  fail "12. the pull request's files are not read once with per_page=100: $(cat "$d/calls.log")"
fi
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
add_line "$d" "+        uses: ${D}{{ matrix.action }}"
expect "$d" 1 "changed workflow file .github/workflows/ci.yml has a uses: line it cannot read, so a denied dependency cannot be ruled out: +        uses: ${D}{{ matrix.action }}" \
  "12. a changed uses: line it cannot read is not eligible (fail closed)"
UNREADABLE_USES_CASE="$d"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
add_line "$d" "+  - uses : actions/cache"
expect "$d" 1 "changed workflow file .github/workflows/ci.yml has a uses: line it cannot read" "12. a changed uses: line without a ref after @ is not eligible"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
add_line "$d" "-      - uses: ./.github/actions/setup"
add_line "$d" "+      - uses: \"./.github/actions/setup-node\""
add_line "$d" "+      # uses: ${FORSGREN_REF}@main is the reusable one"
add_line "$d" "+      - uses: docker://alpine:3.22"
expect "$d" 0 "Decision: ELIGIBLE" "12. changed uses: lines of a local action, a docker image and a comment are read and none is denied"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
edit "$d/files.json" 'del(.[0].patch)'
expect "$d" 1 "changed workflow file .github/workflows/ci.yml has no patch in GitHub's answer, so its uses: lines cannot be read" \
  "12. a changed workflow file without a patch is not eligible"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
edit "$d/files.json" '.[0].filename = ".github/actions/setup/action.yaml"'
add_line "$d" "+    uses: ${FORSGREN_REF}/.github/workflows/metrics.yml@main"
expect "$d" 1 "changed workflow file .github/actions/setup/action.yaml moves ${B}${FORSGREN_REF}/.github/workflows/metrics.yml${B}" "12. a changed action.yaml of a composite action is read too"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
edit "$d/files.json" '.[0].filename = "docs/ci.md"'
add_line "$d" "+uses: ${D}{{ x }}"
expect "$d" 0 "Decision: ELIGIBLE" "12. a changed file that is no workflow file is not read for uses: lines"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
edit "$d/pr.json" '.changed_files = 2'
expect "$d" 1 "pull request files not read whole (1 of 2), so a denied uses: line cannot be ruled out" "12. a files answer with fewer files than the pull request changes is not eligible"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
edit "$d/pr.json" 'del(.changed_files)'
expect "$d" 1 "pull request files not read whole (1 of null)" "12. a pull request that does not say how many files it changes is not eligible"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
edit "$d/files.json" 'del(.[0].filename)'
expect "$d" 1 "pull request files answer names a file without a filename, so a denied uses: line cannot be ruled out" "12. a file without a filename in the files answer is not eligible"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
echo '{"message": "Not Found"}' > "$d/files.json"
expect "$d" 1 "pull request files answer is not a list" "12. a files answer that is not a list is not eligible"
deny_case "$ACTIONS_BRANCH" "$SETUP_NODE_MINOR"
touch "$d/fail.files"
expect "$d" 1 "GitHub API read failed: GET pulls/7/files?per_page=100" "12. a failing read of the pull request's files is not eligible"
deny_case "$FORSGREN_BRANCH" "$FORSGREN_MINOR"
edit "$d/commit.json" '.[0].commit.message |= sub("  update-type"; "update-type")'
workflow_files "$d" "$SETUP_NODE_MINOR"
expect "$d" 1 "commit metadata unreadable: line not understood" "12. with deny rules, metadata it cannot read is not eligible (fail closed)"

# 8 usage
capture env PATH="${TMP}/bin:${PATH}" GITHUB_REPOSITORY=owner/repo "$POLICY"
want_rc "8. no pull request number exits 2" 2
capture env PATH="${TMP}/bin:${PATH}" GITHUB_REPOSITORY=owner/repo "$POLICY" 7x
want_rc "8. a pull request number that is not a number exits 2" 2
capture env -u GITHUB_REPOSITORY PATH="${TMP}/bin:${PATH}" "$POLICY" 7
want_rc "8. no GITHUB_REPOSITORY exits 2" 2

# 9 read only: every gh call of every case was "api <path>" (the fake rejects
# anything else with exit 64, and a write needs -X, -f, -F or --method).
if cat "$TMP"/case*/calls.log | has -qvE '^api repos/owner/repo/[^ ]+$'; then
  fail "9. the policy made a gh call that is not a plain API read: $(cat "$TMP"/case*/calls.log | grep -vE '^api repos/owner/repo/[^ ]+$' | head -1)"
else
  echo "  ok: 9. the policy only reads the GitHub API"
fi

# 10 this repository's config and workflow
# on_events <workflow>: the top-level trigger names, sorted, one line.
on_events() {
  awk '/^on:/{i=1;next} i&&/^[^[:space:]#]/{i=0} i&&/^  [a-z_]+:/{s=$1;sub(/:/,"",s);print s}' "$1" | LC_ALL=C sort | tr '\n' ' '
}
NAMES=()
while read -r kind path name; do
  [[ "$kind" == workflow ]] || continue
  NAMES+=("$name")
  if [[ -f "$path" ]] && grep -qxF "name: $name" "$path"; then echo "  ok: 10. expected workflow $path is named $name"; else fail "10. expected workflow $path is missing or not named $name"; fi
  if [[ -f "$path" ]] && [[ " $(on_events "$path")" == *" pull_request "* ]]; then echo "  ok: 10. expected workflow $path runs on pull_request"; else fail "10. expected workflow $path does not run on pull_request, so it would never be green for a Dependabot head commit"; fi
done < "$CONF"
for wf in .github/workflows/*.yml; do
  [[ " $(on_events "$wf")" == *" pull_request "* ]] || continue
  if grep -qE "^workflow ${wf//./\\.} " "$CONF"; then
    echo "  ok: 10. ${wf} runs on pull_request and is expected"
  else
    fail "10. ${wf} runs on pull_request and ${CONF} does not expect it: a red run of it would not hold a merge back"
  fi
done
GO_ALLOW_OTHER="$(grep -E '^allow go_modules[[:space:]]' "$CONF" | grep -vE '^allow go_modules direct:production semver-(patch|minor) (github\.com/golangci/golangci-lint/v2|golang\.org/x/(tools|vuln))$' || true)"
if [[ -n "$GO_ALLOW_OTHER" ]] ||
  grep -qE '^allow docker[[:space:]]' "$CONF" || grep -qE '^allow .*semver-major' "$CONF"; then
  fail "10. ${CONF} allows a Go module other than golangci-lint/v2, x/tools and x/vuln patch and minor, Docker or a major update: those stay manual merges"
else
  echo "  ok: 10. Go modules (the toolchain included) other than golangci-lint/v2, x/tools and x/vuln, Docker and majors are not allowed"
fi
# The allow lines, exactly: a widened category changes this pin on purpose.
ALLOW_WANT="allow github_actions * semver-patch
allow github_actions * semver-minor
allow npm_and_yarn direct:development semver-patch
allow npm_and_yarn direct:development semver-minor
allow go_modules direct:production semver-patch github.com/golangci/golangci-lint/v2
allow go_modules direct:production semver-minor github.com/golangci/golangci-lint/v2
allow go_modules direct:production semver-patch golang.org/x/tools
allow go_modules direct:production semver-minor golang.org/x/tools
allow go_modules direct:production semver-patch golang.org/x/vuln
allow go_modules direct:production semver-minor golang.org/x/vuln"
if [[ "$(grep -E '^allow[[:space:]]' "$CONF")" == "$ALLOW_WANT" ]]; then
  echo "  ok: 10. ${CONF} allows exactly Actions patch and minor, npm development patch and minor (forsgren#677) golangci-lint/v2 (forsgren#738), x/tools and x/vuln (forsgren#741) patch and minor"
else
  fail "10. ${CONF} allow lines differ from the pinned ten: $(grep -E '^allow[[:space:]]' "$CONF" | tr '\n' ';')"
fi

# judge_workflow <file>: one line per rule the caller, this repository's
# merge workflow, breaks; no output when it holds them all. Every step and
# safeguard is in the called workflow, which
# Scripts/test_dependabot_merge_policy_workflow.sh pins; the caller starts
# it on exactly the expected workflows and hands it this repository's
# settings, the switch and the one secret, by name. It reads a copy without
# comment lines, in TMP.
judge_workflow() {
  local f want perms
  f="${TMP}/judged.$(basename "$1").code"
  # Comment lines are not code: the header may name what the file must not do.
  grep -vE '^[[:space:]]*#' "$1" > "$f" || true
  want="    workflows: [$(printf '%s, ' "${NAMES[@]}" | sed 's/, $//')]"
  grep -qxF "$want" "$f" || echo "it does not start on exactly the expected workflows ($want)"
  [[ "$(on_events "$f")" == "workflow_run " ]] || echo "its triggers are '$(on_events "$f")', not workflow_run alone"
  grep -qxF '    types: [completed]' "$f" || echo "it does not start on completed runs only"
  # The one zizmor ignore: counted in the file as written, comments included.
  [[ "$(grep -c 'zizmor: ignore' "$1")" -eq 1 ]] || echo "it carries $(grep -c 'zizmor: ignore' "$1") zizmor ignores, not exactly one"
  grep -qxF '  workflow_run:  # zizmor: ignore[dangerous-triggers]' "$1" || echo "its zizmor ignore is not dangerous-triggers on the workflow_run: line"
  ! grep -qE 'pull_request_target|workflow_call' "$f" || echo "it names pull_request_target or workflow_call"
  perms="$(sed -n '/^permissions:/,/^$/p' "$f" | sed '1d;/^$/d' | tr -d ' ' | LC_ALL=C sort | tr '\n' ' ')"
  [[ "$perms" == "actions:read contents:read pull-requests:write " ]] || echo "its permissions are '$perms', not the minimal three"
  [[ "$(grep -cE '^[[:space:]]+uses:' "$f")" -eq 1 ]] && grep -qxF "    uses: ./${CALLED_WF}" "$f" ||
    echo "it does not call ./${CALLED_WF} as its one job, from this commit"
  ! grep -qE '^[[:space:]]+(runs-on|steps):' "$f" || echo "it has steps of its own: every step belongs in the called workflow"
  grep -qxF "      settings-file: ${CONF}" "$f" || echo "it does not hand the called workflow ${CONF}"
  grep -qxF "      mode: ${D}{{ vars.DEPENDABOT_AUTOMERGE }}" "$f" || echo "it does not hand the kill switch DEPENDABOT_AUTOMERGE over as the mode"
  [[ "$(grep -c 'secrets\.' "$f")" -eq 1 ]] && grep -qxF "      DEPENDABOT_MERGE_TOKEN: ${D}{{ secrets.DEPENDABOT_MERGE_TOKEN }}" "$f" &&
    ! grep -qE 'secrets: *inherit' "$f" || echo "it does not pass DEPENDABOT_MERGE_TOKEN alone, by name (never secrets: inherit)"
  ! grep -qE "^name: Auto update$" "$f" || echo "it carries the name of auto_update.yml"
}
if [[ ! -f "$MERGE_WF" ]]; then
  fail "10. ${MERGE_WF} does not exist: no Dependabot pull request is judged"
else
  findings="$(judge_workflow "$MERGE_WF")"
  if [[ -z "$findings" ]]; then echo "  ok: 10. ${MERGE_WF} holds every rule"; else fail "10. ${MERGE_WF}: ${findings}"; fi
fi

# 11 the merge token check workflow
# judge_token_check <file>: one line per rule the token check breaks.
judge_token_check() {
  local f
  f="${TMP}/judged.$(basename "$1").code"
  grep -vE '^[[:space:]]*#' "$1" > "$f" || true
  [[ "$(on_events "$f")" == "workflow_dispatch " ]] || echo "its triggers are '$(on_events "$f")', not workflow_dispatch alone"
  [[ "$(sed -n '/^permissions:/,/^$/p' "$f" | sed '1d;/^$/d' | tr -d ' ' | tr '\n' ' ')" == "contents:read " ]] || echo "its permissions are not contents: read alone"
  ! grep -qE ': write|write-all|permissions: *[a-z]' "$f" || echo "it asks for more than contents: read"
  grep -qF "MERGE_TOKEN: ${D}{{ secrets.DEPENDABOT_MERGE_TOKEN }}" "$f" || echo "it does not read DEPENDABOT_MERGE_TOKEN through env:"
  [[ "$(grep -c 'secrets\.' "$f")" -eq 1 ]] || echo "it names another secret, or this one twice"
  ! grep -qE "(echo|printf|tee)[^|]*\\${D}\\{?MERGE_TOKEN" "$f" || echo "it prints the token"
  ! grep -qE "set -[a-z]*x|set -o xtrace" "$f" || echo "it traces commands, which would print the token"
  grep -qF "GH_TOKEN=\"${D}MERGE_TOKEN\" gh api \"repos/${D}GITHUB_REPOSITORY\" --jq '.permissions.push'" "$f" || echo "it does not ask GitHub whether the token can write here"
  grep -qF 'github_pat_*)' "$f" || echo "it does not report the github_pat_ prefix"
  grep -qF "length=\"${D}{#MERGE_TOKEN}\"" "$f" || echo "it does not report the length"
  ! grep -E 'gh api ' "$f" | grep -v 'gh api graphql ' | has -qE ' -X|--method| -f | -F |--input' || echo "it writes through the API"
  ! grep -E 'gh api graphql ' "$f" | has -qE ' -X|--method|--input' || echo "it sends GraphQL other than a query"
  ! grep -qiE 'mutation' "$f" || echo "it sends a GraphQL mutation (a write)"
  ! grep -E '^[[:space:]]+runs-on:' "$f" | has -qvE 'runs-on: ubuntu-latest$' || echo "a job runs elsewhere than on GitHub's hosted ubuntu-latest"
}
TOKEN_WF=".github/workflows/dependabot_merge_token_check.yml"
if [[ ! -f "$TOKEN_WF" ]]; then
  fail "11. ${TOKEN_WF} does not exist: the merge token of step 2 cannot be checked"
else
  findings="$(judge_token_check "$TOKEN_WF")"
  if [[ -z "$findings" ]]; then echo "  ok: 11. ${TOKEN_WF} holds every rule"; else fail "11. ${TOKEN_WF}: ${findings}"; fi
fi
# token_mutant <name> <sed> <what>: a broken copy must be judged red.
token_mutant() {
  local m="${TMP}/tokmut/$1.yml"
  mkdir -p "${TMP}/tokmut"
  sed "$2" "$TOKEN_WF" > "$m"
  if cmp -s "$TOKEN_WF" "$m"; then
    fail "mutation proof: the token check mutation $2 changed nothing: the proof would be vacuous"
  elif [[ -n "$(judge_token_check "$m")" ]]; then
    echo "  ok: mutation proof: $3 is caught"
  else
    fail "mutation proof: $3 is not caught"
  fi
}
token_mutant print "s/echo \"length: ${D}length characters\"/echo \"token: ${D}MERGE_TOKEN\"/" "the token printed"
token_mutant push 's/^  workflow_dispatch:$/  push:\
  workflow_dispatch:/' "a push trigger"
token_mutant write 's/^  contents: read$/  contents: write/' "a write permission"
token_mutant xtrace "s/length=\"${D}{#MERGE_TOKEN}\"/set -x; &/" "a command trace"
token_mutant mutation "s/\"query(/\"mutation(/" "a GraphQL mutation in place of the read"
token_mutant restwrite "s/gh api \"repos\\/\\${D}GITHUB_REPOSITORY\" --jq/gh api -X PATCH \"repos\\/${D}GITHUB_REPOSITORY\" --jq/" "a REST write"
token_mutant graphqlinput "s/gh api graphql -f query=/gh api graphql --input body.json -f query=/" "GraphQL sent from a file"

# 11 the step itself (forsgren#670): its run: block is cut out of the
# workflow and run as GitHub runs it (bash -eo pipefail), with a fake gh first
# on PATH. permissions.push answers the token owner's role, so only the
# GraphQL read gh pr merge does (a pull request's commits) shows whether the
# token itself has Pull requests access.
REFUSED='GraphQL: Resource not accessible by personal access token (repository.pullRequest.commits.nodes.0)'
mkdir -p "${TMP}/tokbin"
cat > "${TMP}/tokbin/gh" << 'FAKE'
#!/usr/bin/env bash
# The fake gh: answers the reads of the token check from fixtures, applies
# --jq with jq, refuses anything else.
echo "$*" >> "$FAKE_GH_LOG"
jq_expr="."
args=("$@")
for i in "${!args[@]}"; do [ "${args[$i]}" != --jq ] || jq_expr="${args[$((i + 1))]}"; done
case "$1 $2" in
  "api repos/owner/repo") echo '{"permissions": {"push": true}}' | jq -r "$jq_expr"; exit 0 ;;
  "api -i")
    [ "$3" = repos/owner/repo ] || { echo "fake gh: unexpected path $3" >&2; exit 64; }
    printf 'HTTP/2.0 200 OK\r\nGithub-Authentication-Token-Expiration: 2027-01-01 00:00:00 UTC\r\n\r\n{}\n'
    exit 0
    ;;
  "api graphql")
    case "$*" in *"pullRequests(last: 1)"*"commits(last: 1)"*) ;; *) echo "fake gh: not a read of a pull request's commits: $*" >&2; exit 64 ;; esac
    case "$*" in *"owner=owner"*"name=repo"*) ;; *) echo "fake gh: not this repository: $*" >&2; exit 64 ;; esac
    case "$FAKE_GH_GRAPHQL" in
      refused)
        echo '{"data": {"repository": {"pullRequests": {"nodes": [{"number": 41, "commits": {"nodes": [null]}}]}}}}' | jq -r "$jq_expr"
        echo "GraphQL: Resource not accessible by personal access token (repository.pullRequest.commits.nodes.0)" >&2
        exit 1
        ;;
      none) echo '{"data": {"repository": {"pullRequests": {"nodes": []}}}}' | jq -r "$jq_expr"; exit 0 ;;
      allowed)
        echo '{"data": {"repository": {"pullRequests": {"nodes": [{"number": 41, "commits": {"nodes": [{"commit": {"oid": "cccccccc"}}]}}]}}}}' | jq -r "$jq_expr"
        exit 0
        ;;
    esac
    ;;
esac
echo "fake gh: unexpected call: $*" >&2
exit 64
FAKE
chmod +x "${TMP}/tokbin/gh"

# run_block <workflow>: the step's run: block, its 10-space indent removed.
run_block() { awk '/^        run: \|$/{on=1; next} on && /^$/{print ""; next} on && /^          /{print substr($0, 11); next} on{exit}' "$1"; }

# run_check <workflow> <graphql answer>: runs the block; sets RUN_RC and
# RUN_OUT (its output, then its step summary).
run_check() {
  local box
  box="$(mktemp -d "${TMP}/run.XXXXXX")"
  run_block "$1" > "$box/step.sh"
  RUN_RC=0
  (
    cd "$box" && PATH="${TMP}/tokbin:${PATH}" FAKE_GH_LOG="$box/calls.log" FAKE_GH_GRAPHQL="$2" \
      MERGE_TOKEN=github_pat_fake GITHUB_REPOSITORY=owner/repo RUNNER_TEMP="$box" GITHUB_STEP_SUMMARY="$box/summary.md" \
      bash --noprofile --norc -eo pipefail "$box/step.sh"
  ) > "$box/out" 2>&1 || RUN_RC=$?
  RUN_OUT="$(cat "$box/out")
--- summary ---
$(cat "$box/summary.md" 2> /dev/null || true)"
}

# run_has <text>: RUN_OUT holds the line twice, in the output and in the step
# summary (tee writes both).
run_has() { [[ "$(grep -cxF -- "$1" <<< "$RUN_OUT" || true)" -ge 2 ]]; }

# judge_run <workflow>: one line per case the step gets wrong.
judge_run() {
  run_check "$1" allowed
  [[ "$RUN_RC" -eq 0 ]] || echo "allowed: the step went red (exit ${RUN_RC}): ${RUN_OUT}"
  run_has "✅ the token can read the commits of pull request #41, as gh pr merge does (Pull requests access)" ||
    echo "allowed: no ✅ line for the pull request read: ${RUN_OUT}"
  ! grep -qF "merge token usable here" <<< "$RUN_OUT" || echo "allowed: it still calls the token usable from permissions.push"
  grep -qF "the token owner's role, not the fine-grained token's own permissions" <<< "$RUN_OUT" ||
    echo "allowed: the permissions.push line does not say it is the owner's role"
  run_check "$1" refused
  [[ "$RUN_RC" -ne 0 ]] || echo "refused: the step stayed green"
  run_has "❌ the token cannot read a pull request's commits as gh pr merge does, so it lacks Pull requests: Read and write: ${REFUSED}" ||
    echo "refused: no ❌ line naming Pull requests: Read and write and the GraphQL error: ${RUN_OUT}"
  ! grep -qF "✅" <<< "$RUN_OUT" || echo "refused: a ✅ line next to the refusal"
  run_check "$1" none
  [[ "$RUN_RC" -ne 0 ]] || echo "no pull request: the step stayed green"
  run_has "❌ this repository has no pull request to read, so the Pull requests permission cannot be proven: run the check again once one exists" ||
    echo "no pull request: no ❌ line saying nothing could be proven: ${RUN_OUT}"
}
findings="$(judge_run "$TOKEN_WF")"
if [[ -z "$findings" ]]; then echo "  ok: 11. the token check's step: a readable pull request is green, a refused read or no pull request is red"; else fail "11. the token check's step: ${findings}"; fi

# run_mutant <name> <sed> <what>: a broken copy of the step must be judged
# wrong when run.
run_mutant() {
  local m="${TMP}/runmut/$1.yml"
  mkdir -p "${TMP}/runmut"
  sed "$2" "$TOKEN_WF" > "$m"
  if cmp -s "$TOKEN_WF" "$m"; then
    fail "mutation proof: the token check step mutation $2 changed nothing: the proof would be vacuous"
  elif [[ -n "$(judge_run "$m")" ]]; then
    echo "  ok: mutation proof: $3 is caught"
  else
    fail "mutation proof: $3 is not caught"
  fi
}
run_mutant ignored "/gh api graphql/,${D}s/exit 1${D}/true/" "a token check that goes on after a refused GraphQL read"
run_mutant nopr "/no pull request to read/,${D}s/exit 1${D}/true/" "no pull request taken as proof of the token's access"

# Mutation proofs: the policy. Each mutant runs on a case the real policy
# judges red; the mutant must call it eligible, so that case catches it.
# policy_mutant <name> <sed> <case dir> <what>
policy_mutant() {
  if selftest_mutant "$POLICY" "${TMP}/mut/$1/Scripts/dependabot_merge_policy.sh" "$2"; then
    SCRIPT="${TMP}/mut/$1/Scripts/dependabot_merge_policy.sh"
    rm -f "$3"/count.*
    run_policy "$3"
    unset SCRIPT
    if [[ "$RC" -eq 0 ]]; then echo "  ok: mutation proof: $4 is caught"; else fail "mutation proof: $4 is not caught (the mutant exits ${RC}). Output: ${OUT}"; fi
  fi
}

# The metadata commit (pulls/<n>/commits): the newest Dependabot commit of
# the pull request, not its head commit; a merge of main on top (GitHub's
# "Update branch") is accepted, any other commit blocks.
MD_DEP=eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
MD_BASE=ffffffffffffffffffffffffffffffffffffffff
MD_MUTANTS=""
IFS= read -r -d '' MD_MUTANTS <<'MUTANTS_END' || true
m1	s/ && contained "\$second"; then/; then/
m2	s/block "commit \$sha (author/: "/
m3	s/\[ "\$verified" = true \]/true/
m4	s/\[ "\$committer" = web-flow \]/true/
m5	s/block "commit metadata unreadable: no Dependabot commit/: "/
m6	s/if ! jq -e --arg h/if false \&\& jq -e --arg h/
m7	s/if \[ "\$n" -ge 100 \]/if false/
m8	s/meta="\$i"$/[ "\$meta" -ge 0 ] || meta="\$i"/
MUTANTS_END
mdx() { awk -F'\t' -v k="$1" '$1 == k { sub(/^[^\t]*\t/, ""); print; exit }' <<<"$MD_MUTANTS"; }

# md_on_top <case dir> <author> <parents json>: Dependabot's commit becomes
# MD_DEP and a commit by <author> with those parents goes on top as the head.
md_on_top() {
  edit "$1/commit.json" "(.[0].sha = \"$MD_DEP\") | . + [{sha: \"$SHA\", author: {login: \"$2\"}, committer: {login: \"web-flow\"},
    parents: $3, commit: {message: \"Merge branch 'main' into $ACTIONS_BRANCH\", verification: {verified: true}}}]"
}
MD_MERGE="[{\"sha\": \"$MD_DEP\"}, {\"sha\": \"$MD_BASE\"}]"

echo "Metadata commit (pulls/<n>/commits):"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
md_on_top "$d" someone "$MD_MERGE"
expect "$d" 0 "Decision: ELIGIBLE" "Dependabot's commit with an update-branch merge of main on top is eligible"
if grep -qxF -- "- Metadata commit: $MD_DEP" "$d/out.txt" && grep -qxF -- "- Head commit: $SHA" "$d/out.txt" &&
  grep -qxF "api repos/owner/repo/compare/$MD_BASE...main" "$d/calls.log"; then
  echo "  ok: the record names the head and the metadata commit, and the merge parent is checked against main"
else
  fail "the merge case lacks the metadata commit or the parent check: $(cat "$d/out.txt")"
fi
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
md_on_top "$d" someone "$MD_MERGE"
echo '{"behind_by": 2, "ahead_by": 1}' >"$d/contained.json"
expect "$d" 1 "commit $SHA (author someone, committer web-flow, verified true, 2 parent(s)) is neither Dependabot's nor a merge of main" "a merge of a commit main does not contain is not eligible"
MD_MERGE_OTHER="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
md_on_top "$d" someone "[{\"sha\": \"$MD_DEP\"}]"
expect "$d" 1 "commit $SHA (author someone, committer web-flow, verified true, 1 parent(s)) is neither Dependabot's nor a merge of main" "a person's commit on top of Dependabot's is not eligible"
MD_EXTRA="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
md_on_top "$d" "dependabot[bot]" "[{\"sha\": \"$MD_DEP\"}]"
edit "$d/commit.json" '(.[1].commit.message = .[0].commit.message) | (.[0].commit.message = "bump dependencies")'
expect "$d" 0 "Decision: ELIGIBLE" "a newer Dependabot commit is the metadata commit, not an older one"
MD_NEWER="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
md_on_top "$d" someone "$MD_MERGE"
touch "$d/fail.contained"
expect "$d" 1 "GitHub API read failed: GET compare/$MD_BASE...main" "a failing read of the merge parent's compare is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].commit.verification.verified = false'
expect "$d" 1 "commit $SHA (author dependabot[bot], committer web-flow, verified false, 1 parent(s)) is neither Dependabot's" "an unverified commit in Dependabot's name is not eligible"
MD_UNVERIFIED="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" '.[0].committer.login = "someone"'
expect "$d" 1 "commit $SHA (author dependabot[bot], committer someone," "a commit in Dependabot's name not committed by GitHub is not eligible"
MD_NOT_WEB_FLOW="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" "(.[0].author.login = \"someone\") | (.[0].parents += [{sha: \"$MD_BASE\"}])"
expect "$d" 1 "commit metadata unreadable: no Dependabot commit (author dependabot[bot], committer web-flow, verified) in the pull request" "a pull request with no Dependabot commit is not eligible"
MD_NO_DEPENDABOT="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
md_on_top "$d" someone "$MD_MERGE"
edit "$d/commit.json" '.[0].commit.message = "bump actions/checkout from 7.0.1 to 7.0.2"'
expect "$d" 1 "commit metadata unreadable: no updated-dependencies block" "a Dependabot commit without metadata under a merge is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" ".[0].sha = \"$OLD\""
expect "$d" 1 "head commit $SHA is not among the pull request's commits (it moved)" "a head missing from the commit list is not eligible"
MD_HEAD_NOT_LISTED="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
edit "$d/commit.json" "[range(99) as \$i | .[0] | .sha = (\$i | tostring | (\"0\" * (40 - length)) + .)] + ."
expect "$d" 1 "pull request lists 100 commits, the most one read returns: the list may be cut" "a commit list of 100 (maybe cut) is not eligible"
MD_CUT="$d"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
echo '{"message": "Not Found"}' >"$d/commit.json"
expect "$d" 1 "pull request commits answer is not a list" "a commits answer that is not a list is not eligible"
new_case "$ACTIONS_BRANCH" "$ACTIONS_PATCH"
echo '[]' >"$d/commit.json"
expect "$d" 1 "pull request lists no commit" "an empty commit list is not eligible"

md_proof() { policy_mutant "md_$2" "$(mdx "$2")" "$3" "$1"; }
md_proof "a merge of any commit accepted" m1 "$MD_MERGE_OTHER"
md_proof "any commit on top of Dependabot's accepted" m2 "$MD_EXTRA"
md_proof "an unverified commit taken as Dependabot's" m3 "$MD_UNVERIFIED"
md_proof "any committer for Dependabot's commit accepted" m4 "$MD_NOT_WEB_FLOW"
md_proof "a pull request without a Dependabot commit accepted" m5 "$MD_NO_DEPENDABOT"
md_proof "a head missing from the commit list accepted" m6 "$MD_HEAD_NOT_LISTED"
md_proof "a commit list that may be cut accepted" m7 "$MD_CUT"
# The other way round: a policy that reads the oldest Dependabot commit must
# turn the newer-commit case not eligible (the older one has no metadata).
if selftest_mutant "$POLICY" "${TMP}/mut/md8/Scripts/dependabot_merge_policy.sh" "$(mdx m8)"; then
  SCRIPT="${TMP}/mut/md8/Scripts/dependabot_merge_policy.sh"
  rm -f "$MD_NEWER"/count.*
  run_policy "$MD_NEWER"
  unset SCRIPT
  if [[ "$RC" -eq 1 ]] && grep -qF "commit metadata unreadable: no updated-dependencies block" <<< "$OUT"; then
    echo "  ok: mutation proof: a policy that reads the oldest Dependabot commit is caught"
  else
    fail "mutation proof: a policy that reads the oldest Dependabot commit is not caught (the mutant exits ${RC}). Output: ${OUT}"
  fi
fi
policy_mutant status "s/\\[ \"\\${D}status\" = completed \\] \\&\\& \\[ \"\\${D}conclusion\" = success \\] ||/true ||/" "$FAILED_CASE" "a check not completed with success taken as green"
policy_mutant allowed 's/^  return 1$/  return 0/' "$DEV_MINOR_CASE" "every update allowed"
policy_mutant name "s/{ \\[ -z \"\\${D}name\" \\] || \\[ \"\\${D}name\" = \"\\${D}4\" \\]; }/true/" "$DEV_MINOR_CASE" "a rule that names a dependency allowing every dependency"
policy_mutant update "s/\\[ \"version-update:\\${D}upd\" = \"\\${D}3\" \\]/true/" "$PUPPETEER_MAJOR_CASE" "any update type allowed (a puppeteer-core major)"
policy_mutant goname "s/{ \\[ -z \"\\${D}name\" \\] || \\[ \"\\${D}name\" = \"\\${D}4\" \\]; }/true/" "$XNET_MINOR_CASE" "a rule that names the three developer tools allowing every Go module (golang.org/x/net minor)"
policy_mutant type "s/{ \\[ \"\\${D}type\" = \"\\*\" \\] || \\[ \"\\${D}type\" = \"\\${D}2\" \\]; }/true/" "$PUPPETEER_PRODUCTION_CASE" "any dependency type allowed (puppeteer-core as a production dependency)"
policy_mutant behind "s/elif \\[ \"\\${D}behind\" -ne 0 \\]/elif false/" "$BEHIND_CASE" "a head behind main taken as fresh"
policy_mutant author "s/\\[ \"\\${D}login\" = \"\\${D}AUTHOR\" \\] ||/true ||/" "$AUTHOR_CASE" "any author accepted"
policy_mutant repository "s/elif \\[ \"\\${D}head_repo\" != \"\\${D}REPO\" \\]; then/elif false; then/" "$REPO_CASE" "any head repository accepted"
policy_mutant branch "s#=~ ^dependabot/(\\[a-z_\\]+)/ \\]\\]#=~ ^[a-z]+/([a-z_]+)/ ]]#" "$BRANCH_CASE" "any branch prefix accepted"
EXPECT_HEAD="$OLD"
policy_mutant head "s/if \\[ -n \"\\${D}EXPECTED_HEAD\" \\] \\&\\& \\[ \"\\${D}HEAD_SHA\" != \"\\${D}EXPECTED_HEAD\" \\]; then/if false; then/" "$MOVED_CASE" "a head that moved since the run accepted"
unset EXPECT_HEAD
policy_mutant clean "s/\\[ \"\\${D}mstate\" = clean \\] ||/true ||/" "$UNCLEAN_CASE" "a mergeable state other than clean accepted"
policy_mutant apiblock 's/block "GitHub API read failed: .*/return 1/' "$COMMIT_FAIL_CASE" "a failed read that does not block"
policy_mutant oldest 's/sort_by(.id) | last/sort_by(.id) | first/' "$LATEST_CASE" "the oldest run deciding"
# forsgren#668: each mutant weakens one part of the deny rule; its case,
# otherwise eligible, is red only for that part.
policy_mutant denyignored "s/^  \\[ \"\\${D}{#DENY\\[@\\]}\" -ne 0 \\] || return 1${D}/  return 1/" "$DENY_IGNORED_CASE" "the deny rule ignored (a forsgren bump with Actions minor allowed)"
policy_mutant denyfirst "s/if denied \"\\${D}ECOSYSTEM\" \"\\${D}name\"; then/if [ \"${D}{#DEPS[@]}\" -eq 0 ] \\&\\& denied \"${D}ECOSYSTEM\" \"${D}name\"; then/" "$DENY_SECOND_CASE" "the deny rule checked on the first member only"
policy_mutant denycase "s/tr '\\[:upper:\\]' '\\[:lower:\\]'/cat/" "$DENY_CASE_CASE" "the deny pattern compared case-sensitively, though GitHub's names ignore case"
policy_mutant denyopen "s/block \"changed workflow file \\${D}1 has a uses: line it cannot read.*/return 0/" "$UNREADABLE_USES_CASE" "a uses: line it cannot read taken as allowed (fail closed turned into allow)"
policy_mutant denyfiles "s/^check_workflow_files${D}/:/" "$FILES_UNREAD_CASE" "the changed workflow files not read"

# Mutation proofs: the caller. Each broken copy must be judged red.
# workflow_mutant <name> <sed> <what>
workflow_mutant() {
  local m="${TMP}/wfmut/$1.yml"
  mkdir -p "${TMP}/wfmut"
  sed "$2" "$MERGE_WF" > "$m"
  if cmp -s "$MERGE_WF" "$m"; then
    fail "mutation proof: the workflow mutation $2 changed nothing: the proof would be vacuous"
  elif [[ -n "$(judge_workflow "$m")" ]]; then
    echo "  ok: mutation proof: $3 is caught"
  else
    fail "mutation proof: $3 is not caught"
  fi
}
workflow_mutant perms 's/^  contents: read$/  contents: write/' "a write permission on contents"
workflow_mutant trigger 's/^  workflow_run:/  pull_request_target:\
  workflow_run:/' "a pull_request_target trigger"
workflow_mutant onlyone 's/^    workflows: \[Quality, DCO\]$/    workflows: [Quality]/' "an expected workflow dropped from the trigger"
workflow_mutant types 's/^    types: \[completed\]$/    types: [requested, completed]/' "a start on requested runs"
workflow_mutant ignoreabove 's/^  workflow_run:  # zizmor: ignore\[dangerous-triggers\]$/  # zizmor: ignore[dangerous-triggers]\
  workflow_run:/' "the zizmor ignore moved to its own line"
workflow_mutant ignoretwice 's/^    types: \[completed\]$/    types: [completed]  # zizmor: ignore[dangerous-triggers]/' "a second zizmor ignore"
workflow_mutant ignoreother 's/ignore\[dangerous-triggers\]/ignore[template-injection]/' "an ignore of another rule"
workflow_mutant remote 's#^    uses: \./\.github/workflows/dependabot_merge_policy\.yml$#    uses: owner/forsgren/.github/workflows/dependabot_merge_policy.yml@main#' "a call of a branch instead of this commit's file"
workflow_mutant steps 's/^    uses: .*/    runs-on: ubuntu-latest\
    steps:\
      - run: echo/' "steps of its own"
workflow_mutant settings 's/^      settings-file: .*/      settings-file: other.conf/' "another settings file"
workflow_mutant modeon 's/^      mode: .*/      mode: on/' "the switch forced on"
workflow_mutant inherit 's/^    secrets:$/    secrets: inherit/;/DEPENDABOT_MERGE_TOKEN:/d' "secrets: inherit"
workflow_mutant extrasecret "s/^      DEPENDABOT_MERGE_TOKEN: .*/&\\
      OTHER: ${D}{{ secrets.OTHER }}/" "a second secret passed"

selftest_end "the Dependabot merge policy does not hold" \
  "dependabot merge policy: only an allowed Dependabot update with both expected workflows green on its head, mergeable, clean and fresh is eligible; every error is not eligible; read only; the workflow and config pinned; mutation proven"
