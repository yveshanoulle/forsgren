#!/usr/bin/env bash
# canon: check_yamllint v3
# Yamllint — every YAML file git tracks or will commit (tracked, or untracked
# and not ignored: Scripts/lib_repo_files.sh). Config in .yamllint.yml.
#
# The targets are DERIVED, not a named directory: every *.yml / *.yaml at any
# depth. A workflow, a tool config or any other YAML is covered the moment it
# exists, instead of when someone remembers to name its directory. (A named
# `yamllint .github/workflows/` also exits 255 on a tree without that
# directory.)
#
# Never empty today: .yamllint.yml is itself tracked YAML and is linted under
# its own rules. So zero targets means the collection broke, and it is red,
# never a green over nothing.
#
# NOT what actionlint does. actionlint reads a workflow as a WORKFLOW and misses
# nothing about its schema; yamllint reads it as YAML — indentation that parses
# but means something else, trailing whitespace, a duplicate key where the last
# one silently wins.
#
# Testing seam: YAMLLINT_ROOT overrides the repo root so
# Scripts/test_check_yamllint.sh can drive target collection against a
# synthetic git tree (same seam as check_shellcheck.sh's SHELLCHECK_ROOT).
# The config is always this repository's .yamllint.yml, so the fixture tests
# the rules that run here.
#
# Optional file list (estate issue 301): with paths after the program name
# (relative to the root), only those files are linted, under the same config;
# without, the derived list above, exactly as before. A listed path that is
# not a file is red, named.
#
# yamllint comes from our own pinned, hashed lock (v3, the estate ruling of
# agileRetroflection#212), never from Homebrew: Scripts/lib_pinned_yamllint.sh
# finds or builds it and puts it first on PATH. A Homebrew yamllint is only
# noted as ignored.
#
# Local invocation: ./Scripts/check_yamllint.sh [file...]

set -euo pipefail

# shellcheck source=Scripts/lib_repo_files.sh
source "$(cd "$(dirname "$0")" && pwd)/lib_repo_files.sh"
# shellcheck source=Scripts/lib_pinned_yamllint.sh
source "$(cd "$(dirname "$0")" && pwd)/lib_pinned_yamllint.sh"

CONFIG="$(cd "$(dirname "$0")/.." && pwd)/.yamllint.yml"
ROOT="${YAMLLINT_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$ROOT"

pinned_yamllint_ensure

if ! command -v yamllint >/dev/null 2>&1; then
  echo "❌ FAIL: the pinned yamllint is not available — this gate cannot run, and a gate that cannot run must not report a pass" >&2
  echo "   see Scripts/lib_pinned_yamllint.sh and docs/quality-gates.md (the lock is Scripts/darwin_yamllint_requirements.txt)" >&2
  exit 1
fi

# The listing goes through a variable, not a process substitution: a failing
# `git ls-files` inside `< <(...)` is invisible, and an empty listing would
# then read as "no YAML here".
if [ "$#" -gt 0 ]; then
  for f in "$@"; do
    if [ ! -f "$f" ]; then
      echo "❌ FAIL: yamllint: listed file not found: ${f}" >&2
      exit 1
    fi
  done
  listing="$(printf '%s\n' "$@")"
elif ! listing="$(repo_files . '*.yml' '*.yaml')"; then
  echo "❌ FAIL: git ls-files (tracked and untracked) failed in ${ROOT} — no verdict" >&2
  exit 1
fi

# A plain loop rather than mapfile: bash 3.2 has no mapfile.
targets=()
while IFS= read -r f; do
  [ -n "$f" ] || continue
  targets+=("$f")
done <<< "$listing"

if [ "${#targets[@]}" -eq 0 ]; then
  echo "❌ FAIL: yamllint: no .yml or .yaml file found under ${ROOT} — .yamllint.yml alone should be one, so the collection is broken" >&2
  exit 1
fi

# Same reasoning as the shellcheck gate: the full report to a gitignored
# file, because sfl's summary block quotes only its first lines.
mkdir -p .build
rc=0
yamllint -c "$CONFIG" "${targets[@]}" 2>&1 | tee .build/yamllint.log || rc=$?

if [ "$rc" -ne 0 ]; then
  echo "(full report: ${ROOT}/.build/yamllint.log)" >&2
fi
exit "$rc"
