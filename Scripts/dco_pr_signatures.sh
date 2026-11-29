#!/usr/bin/env bash
# Scripts/dco_pr_signatures.sh
#
# The signatures of a pull request's commits, for Scripts/check_dco.sh
# (forsgren#728). A listed automation identity other than Dependabot is
# exempt from the sign-off in a pull request only on a commit GitHub itself
# signed for it: a commit a GitHub App makes through the API with its
# installation token, with no author, committer or signature of its own
# choosing, is signed by GitHub with its web-flow key and verified; a commit
# made in a checkout and pushed with the same token is unsigned. The commits
# API's verification object says verified, not who signed: a person's own
# key verifies too. GraphQL says it: Commit.signature's isValid, state,
# wasSignedByGitHub and signer, next to the account GitHub linked the author
# to (Commit.author.user). docs/ci.md, DCO, has the research.
#
# One line per commit, from the pull request's commits (at most 250, as the
# commits API):
#   <sha> <isValid> <state> <wasSignedByGitHub> <signer login>:<signer id> <author login>:<author id>
# An unsigned commit is `false UNSIGNED false -:-`; an account GitHub does
# not know is -:-. gh is on every GitHub-hosted runner, and its --jq is gh's
# own. The call goes through dco_api (Scripts/lib_dco_api.sh): a failed call
# is asked once more; a second failure is red and lists nothing.
#
# Usage: Scripts/dco_pr_signatures.sh <owner/repo> <pull-request-number>
# Exit: 0 and the lines on stdout; 1 on a wrong call or a call that failed
# twice.
# Fixture: Scripts/test_check_dco.sh (gh stubbed, its --jq run on a made-up
# answer).

set -uo pipefail

if [ "$#" -ne 2 ] || [[ "$1" != */* ]] || ! [[ "$2" =~ ^[0-9]+$ ]]; then
  echo "❌ FAIL: usage: Scripts/dco_pr_signatures.sh <owner/repo> <pull-request-number>"
  exit 1
fi

# shellcheck source=Scripts/lib_dco_api.sh
source "$(dirname "$0")/lib_dco_api.sh"

# GraphQL variables, not shell expansions: single quotes on purpose.
# shellcheck disable=SC2016
QUERY='query($owner: String!, $name: String!, $number: Int!, $endCursor: String) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $number) {
      commits(first: 100, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes { commit {
          oid
          author { user { login databaseId } }
          signature { isValid state wasSignedByGitHub signer { login databaseId } }
        } }
      }
    }
  }
}'

# A jq program, not shell expansions.
# shellcheck disable=SC2016
JQ='def account(a): if a == null then "-:-" else "\(a.login):\(a.databaseId)" end;
  .data.repository.pullRequest.commits.nodes[].commit
  | "\(.oid) \(if .signature == null then "false UNSIGNED false -:-"
      else "\(.signature.isValid) \(.signature.state) \(.signature.wasSignedByGitHub) \(account(.signature.signer))" end) \(account(.author.user))"'

dco_api "the signatures of pull request #${2}" graphql --paginate \
  -f query="$QUERY" -F owner="${1%%/*}" -F name="${1#*/}" -F number="$2" --jq "$JQ"
