#!/usr/bin/env bash
# Scripts/selftests_superseded.sh (forsgren#744)
#
# Is this Self-tests run still the newest one on its branch? The end of an old
# run must never overwrite the state a newer run reported, and a run that is no
# longer main must not open a failure issue: the `report` job (the push to the
# maintainer's receiving repository) and the `failure_issue` job of
# .github/workflows/selftests.yml ask this script first.
#
#   Scripts/selftests_superseded.sh <owner/name> <run id> <branch>
#
# It asks the GitHub API (gh, the job's own GITHUB_TOKEN as GH_TOKEN, which
# needs `actions: read`) for the newest runs of the workflow selftests.yml on
# <branch>, any event and any status:
#   gh api "repos/<owner/name>/actions/workflows/selftests.yml/runs?branch=<branch>&per_page=100"
# The API lists the newest run first, so its first page holds every newer run
# that exists (run ids rise with creation). A run counts as newer when its id
# is greater than <run id>; the newest of those, by id, decides.
#
# Prints, on stdout, exactly one line:
#   newest                   no newer run exists: this run's state is the state
#   superseded <id> <sha>    a newer run exists (the newest one: its id and the
#                            commit it checked); its state decides
# Exit 0: one of the two lines was printed. 1: the API call failed or answered
# something that is no run list (named on stderr, NOTHING on stdout: a failed
# operation fails, there is no fallback that says "newest"). 64: an argument is
# missing or malformed (named).
#
# The tests put a stub `gh` on PATH. Self-test:
# Scripts/test_selftests_superseded.sh.

set -uo pipefail

repo="${1:-}"
run_id="${2:-}"
branch="${3:-}"

bad=""
[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || bad="repository '${repo}' is no owner/name"
[[ "$run_id" =~ ^[0-9]+$ ]] || bad="${bad:+${bad}; }run id '${run_id}' is no run id"
[[ "$branch" =~ ^[A-Za-z0-9_./-]+$ ]] || bad="${bad:+${bad}; }branch '${branch}' is no branch name"
if [[ -n "$bad" ]]; then
  echo "❌ selftests_superseded: ${bad} (usage: selftests_superseded.sh <owner/name> <run id> <branch>)" >&2
  exit 64
fi

if ! runs="$(gh api "repos/${repo}/actions/workflows/selftests.yml/runs?branch=${branch}&per_page=100")"; then
  echo "❌ selftests_superseded: gh could not list the Self-tests runs of ${repo} on ${branch}, so it is unknown whether run ${run_id} is the newest" >&2
  exit 1
fi

if ! verdict="$(jq -er --argjson run "$run_id" '
  .workflow_runs
  | map(select(.id > $run))
  | sort_by(.id)
  | last
  | if . == null then "newest" else "superseded \(.id) \(.head_sha)" end
' <<< "$runs")"; then
  echo "❌ selftests_superseded: the answer of the API for ${repo} on ${branch} is no run list, so it is unknown whether run ${run_id} is the newest" >&2
  exit 1
fi

echo "$verdict"
