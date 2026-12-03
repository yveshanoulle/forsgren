#!/usr/bin/env bash
# canon: test_check_private_names v5
# Scripts/test_check_private_names.sh
#
# Self-test for Scripts/check_private_names.sh, run before the
# gate it validates. The gate keeps the real private repository names out of
# this public repository's tracked files. The list of names lives OUTSIDE the
# repository (Yves's ruling, 2026-10-04): locally in a file, in CI in an
# Actions secret passed through env. Every name below is made up
# (acme-secret-repo, globex-internal); none is a real repository.
#
# The gate's interface, as pinned here:
#   Scripts/check_private_names.sh [repo-dir]    (default: the current directory)
#   list source, first that is set and non-empty wins:
#     1. env FORSGREN_PRIVATE_NAMES, newline-separated (CI secret)
#     2. the file FORSGREN_PRIVATE_NAMES_FILE, else
#        $HOME/.config/forsgren/private-names, one name per line
#   blank lines and lines starting with # are not names.
#   exit 0 clean (prints an OK: line), 1 a name found, 2 the scan read nothing.
#   Yves's corrected ruling (2026-10-04): only an EXISTING names file that
#   holds no names (empty, or only blanks and comments) passes, with
#   `0 names searched`; FBP creates such an empty file locally when it is
#   missing. Everything else without names is exit 2: no list at all (CI always
#   fails without the secret), FORSGREN_PRIVATE_NAMES set but holding no names
#   (an emptied CI secret must fail), and FORSGREN_PRIVATE_NAMES_FILE naming a
#   file that does not exist.
#
# THE MATCH RULE (Yves's ruling): a name matches case-insensitively, as a
# SUBSTRING, the data guard's `grep -iF` matching. A listed name anywhere
# inside a longer token is a hit: `acme-secret-repo` is found in
# `github.com/Acme-Secret-Repo`, in `acme-secret-repo.`, and also in
# `acme-secret-repository`, `my-acme-secret-repo`, `xacme-secret-repo` and
# `apply-acme-secret-repo.yml`. There is no boundary; a fixture or prose that
# needs such a string must not contain a listed name.
#
# The FAIL line names `file:line` (or `tracked path #N in git ls-files` for a
# path hit) and never the matched name or path, so a CI log never reveals it.
#
#   1. a clean tree                                -> exit 0, OK:
#   2. a tracked file with a listed name           -> exit 1, `file:line`, and
#                                                     the output has no name
#   3. the same name in other letter case          -> exit 1
#   4. the list from the file (FORSGREN_PRIVATE_NAMES_FILE)   -> works
#   5. the list from the default file under $HOME  -> works
#   6. the list from env (FORSGREN_PRIVATE_NAMES)  -> works, no name printed
#   7. no list at all (nothing set, no default file)
#                                                  -> exit 2, a message
#   7b. FORSGREN_PRIVATE_NAMES_FILE naming a file
#      that does not exist                         -> exit 2, names the file
#   8. an EXISTING names file (FORSGREN_PRIVATE_NAMES_FILE or the default
#      file) with no names: empty, or only comments
#      and blanks                                  -> exit 0, OK: with
#                                                     `0 names searched`
#   8b. FORSGREN_PRIVATE_NAMES set but with no
#      names (only blanks and comments)            -> exit 2, `no names`
#   8c. the same empty names file with a grep first on
#      PATH whose empty -f pattern list matches
#      everything (ugrep does)                    -> exit 0, OK: with
#                                                     `0 names searched`: with
#                                                     no names the gate does not
#                                                     search at all
#   9. a name inside a longer token                -> exit 1 (see the rule)
#  10. a name at a boundary (slash, dot, quote)    -> exit 1
#  11. an untracked, not-ignored file with a name  -> exit 1, `file:line`, no
#                                                     name (git add -A stages it);
#                                                     an IGNORED one -> exit 0
#  12. a repository with no files at all           -> exit 2,
#                                                     the scan read nothing
#  13. a tracked PATH with a name                  -> exit 1, `tracked path #N`,
#                                                     never the path or name
#  14. a tracked file that cannot be read          -> red (exit 2), `tracked path
#                                                     #N could not be read`, never
#                                                     the path nor grep's message
#  15. a tracked link or file whose WORKING TREE
#      state is a link naming a name (FBP stages
#      with git add -A, not the index)            -> exit 1, `tracked path #N
#                                                     (link target)`, no name
#  16. an existing names file that cannot be read (chmod 000)
#                                                  -> exit 2, one FAIL line `cannot
#                                                     be read`, never cat's own
#                                                     `Permission denied`; the same
#                                                     in --message mode
#  17. a repository-specific EXTRA list, merged with the shared one: a name
#      only on it is found in a file and in a message (file variable, default
#      file named after the origin remote, env), the shared list is unchanged
#      and still searched, a missing extra list is fine, an unreadable extra
#      file is exit 2, and an extra list never stands in for a missing or
#      emptied shared one
#  18. the repository's OWN name (canon v2): the basename of the origin remote
#      (https, scp, ssh; with or without .git) is left out, case-insensitively,
#      in the tree scan and in --message; another listed name in the same
#      repository stays red; no origin keeps every name; the output names none
#  19. the allowed lines (canon v3): the tree's Scripts/private_names_allowed.txt
#      holds rows path|sha256 of the exact line content; a hit passes only in
#      that file on that exact line; every row must match exactly one hit line
#      (stale and duplicated are red); a malformed row is red by row number; a
#      missing data file is red; a comments-only file allows nothing
#  20. canon v4: a file with a canon marker in its first 40 lines (line 40
#      yes, line 41 no) is checked against every listed name, the own name
#      included, because a canon file is copied to every site and to public
#      forsgren; a file without the marker and --message keep the own-name
#      exception; a canon file with no listed name passes
#  21. CI fails closed: with FORSGREN_PRIVATE_NAMES_FILE set to the sentinel
#      /dev/null/ci-reads-only-the-secret the secret is used when present, and
#      the run is exit 2 when it is missing, whether or not a valid list sits
#      in the home directory; without the sentinel the local fallback works
#  22. canon v5, bytes not characters, run under a UTF-8 locale: a name on a
#      line with a curly quote and an e-acute is red; a name after a byte
#      invalid in UTF-8 on the same line is red; a canon file holding such a
#      byte keeps its canon rule; a binary file passes without any tool
#      printing `illegal byte sequence`; a tool that fails during the scan is
#      exit 2 naming the file by number; mutation proof: the old command shape
#      (grep and sed under the caller's locale) misses the name
# Mutation proof: a copy of the gate that prints the matched line must reveal
# the name, so the no-name assertion can fail.

set -euo pipefail

cd "$(dirname "$0")/.." || exit 1

# shellcheck source=Scripts/lib_git_sandbox.sh
source Scripts/lib_git_sandbox.sh

GATE="$(pwd)/Scripts/check_private_names.sh"

# shellcheck source=Scripts/lib_selftest.sh
source Scripts/lib_selftest.sh
selftest_begin "private-names gate self-test"

if [[ ! -x "$GATE" ]]; then
  selftest_abort "Scripts/check_private_names.sh is missing or not executable: nothing to test"
fi

NAME_A="acme-secret-repo"
NAME_B="globex-internal"

# The test owns the extra-list variables: CI passes the real extra secret in
# the environment, which would add a name to every case that sets none.
unset FORSGREN_PRIVATE_NAMES_EXTRA FORSGREN_PRIVATE_NAMES_EXTRA_FILE

NAMES_FILE="${TMP}/names-file"
printf '# made-up private names\n%s\n\n%s\n' "$NAME_A" "$NAME_B" > "$NAMES_FILE"
NAMES_ENV="$(printf '%s\n\n%s' "$NAME_A" "$NAME_B")"
EMPTY_FILE="${TMP}/empty-names"
ZERO_FILE="${TMP}/zero-byte-names"
: > "$ZERO_FILE"
EMPTY_DEFAULT_HOME="${TMP}/home-with-empty-list"
mkdir -p "${EMPTY_DEFAULT_HOME}/.config/forsgren"
: > "${EMPTY_DEFAULT_HOME}/.config/forsgren/private-names"
printf '# only a comment\n\n   \n' > "$EMPTY_FILE"
EMPTY_HOME="${TMP}/empty-home"
mkdir -p "$EMPTY_HOME"

# new_repo <name>: a git repository with one ordinary tracked file.
new_repo() {
  REPO="${TMP}/$1"
  mkdir -p "$REPO"
  git -C "$REPO" init -q
  write_file "main.go" $'package main\n\nfunc main() {}\n' track
  write_file "Scripts/private_names_allowed.txt" $'# nothing is allowed here\n' track
}

# write_file <path> <content> [track]: writes a file; `track` git-adds it.
write_file() {
  mkdir -p "$(dirname "${REPO}/$1")"
  printf '%s' "$2" > "${REPO}/$1"
  if [[ "${3:-}" == "track" ]]; then
    git -C "$REPO" add "$1"
  fi
}

# run_file_with <gate> <names-file>: the list from the file; env list unset.
run_file_with() {
  capture env -u FORSGREN_PRIVATE_NAMES HOME="$EMPTY_HOME" \
    FORSGREN_PRIVATE_NAMES_FILE="$2" "$1" "$REPO"
}

# run_file <names-file>: run_file_with the gate under test.
run_file() {
  run_file_with "$GATE" "$1"
}

# run_home <home>: no env list, no file variable: only the default file under
# <home> can supply a list.
run_home() {
  capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_FILE \
    HOME="$1" "$GATE" "$REPO"
}

# run_env <list>: the list from env; no file anywhere.
run_env() {
  capture env -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" \
    FORSGREN_PRIVATE_NAMES="$1" "$GATE" "$REPO"
}

# reveals <text...>: succeeds when OUT contains any of the texts, ignoring case.
reveals() {
  local text
  for text in "$@"; do
    if grep -qiF -- "$text" <<< "$OUT"; then
      REVEALED="$text"
      return 0
    fi
  done
  return 1
}

# want_not_said <case> <text...>: the output contains none of the texts.
want_not_said() {
  local case_name="$1"
  shift
  if reveals "$@"; then
    fail "${case_name}: the output reveals '${REVEALED}'. Output: ${OUT}"
  else
    echo "  ok: ${case_name}: the output names no private name"
  fi
}

new_repo "clean"
write_file "README.md" $'# acme-app\nNothing private here.\n' track
run_file "$NAMES_FILE"
want_green_ok "a clean tree is green"

new_repo "listed"
write_file "docs/notes.md" $'line one\nsee acme-secret-repo for details\n' track
run_file "$NAMES_FILE"
want_red "a listed name is red, naming file:line" "docs/notes.md:2"
want_not_said "a listed name" "$NAME_A" "$NAME_B"

new_repo "case"
write_file "docs/notes.md" $'ACME-Secret-Repo\n' track
run_file "$NAMES_FILE"
want_red "matching is case-insensitive" "docs/notes.md:1"
want_not_said "case-insensitive match" "$NAME_A"

new_repo "default-file"
write_file "docs/notes.md" $'globex-internal\n' track
DEFAULT_HOME="${TMP}/home-with-list"
mkdir -p "${DEFAULT_HOME}/.config/forsgren"
cp "$NAMES_FILE" "${DEFAULT_HOME}/.config/forsgren/private-names"
run_home "$DEFAULT_HOME"
want_red "the default file under HOME is read" "docs/notes.md:1"

new_repo "from-file"
write_file "a.txt" $'ok\n' track
write_file "b/c.txt" $'x\ny\nGlobex-Internal\n' track
run_file "$NAMES_FILE"
want_red "the list from FORSGREN_PRIVATE_NAMES_FILE, second name, right line" "b/c.txt:3"
want_not_said "the list from the file" "$NAME_A" "$NAME_B"

new_repo "from-env"
write_file "docs/notes.md" $'a\nb\nacme-secret-repo\n' track
run_env "$NAMES_ENV"
want_red "the list from FORSGREN_PRIVATE_NAMES (CI secret)" "docs/notes.md:3"
want_not_said "the list from env" "$NAME_A" "$NAME_B"

new_repo "env-second-name"
write_file "docs/notes.md" $'globex-internal\n' track
run_env "$NAMES_ENV"
want_red "every name of a newline-separated env list is searched" "docs/notes.md:1"

new_repo "no-list"
run_home "$EMPTY_HOME"
want_exit "no list at all is exit 2, loudly" 2 "FORSGREN_PRIVATE_NAMES"
want_not_said "no list" "$NAME_A"

# --message - reads the message from stdin (FBP.sh): no file.
new_repo "message-on-stdin"
capture env -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES="$NAMES_ENV" \
  "$GATE" --message - <<< "touch the Pre-ACME-Secret-Repo-v2 notes"
want_exit "--message - on a message naming a private name is exit 1" 1 "the commit message names a private name"
want_not_said "--message - naming" "$NAME_A" "$NAME_B"
capture env -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES="$NAMES_ENV" \
  "$GATE" --message - <<< "a clean message"
want_rc "--message - on a clean message is exit 0" 0

# In CI the missing list is the Actions secret, which a fork's pull request
# never receives: the line names the secret and says so, and
# the local wording stays for a local run. Exit 2 either way.
new_repo "no-list-in-actions"
capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_FILE GITHUB_ACTIONS=true \
  HOME="$EMPTY_HOME" "$GATE" "$REPO"
want_exit "no list in GitHub Actions is exit 2 and names the Actions secret" 2 "the Actions secret FORSGREN_PRIVATE_NAMES is not set or is empty"
want_said "no list in GitHub Actions says a fork's pull request gets no secrets" "pull request from a fork gets no secrets"
want_not_said "no list in GitHub Actions" ".config/forsgren/private-names"
capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_FILE -u GITHUB_ACTIONS \
  HOME="$EMPTY_HOME" "$GATE" "$REPO"
want_exit "no list outside GitHub Actions keeps the local wording" 2 "or create ~/.config/forsgren/private-names"
want_not_said "no list outside GitHub Actions" "the Actions secret"

new_repo "empty-list"
run_file "$EMPTY_FILE"
want_exit "an existing names file with only comments and blanks is exit 0, 0 names searched" 0 "0 names searched"
want_green_ok "a comments-only names file passes with the OK line"
run_file "$ZERO_FILE"
want_exit "an existing, zero-byte names file is exit 0, 0 names searched" 0 "0 names searched"
want_green_ok "a zero-byte names file passes with the OK line"
run_home "$EMPTY_DEFAULT_HOME"
want_exit "an existing, empty default names file is exit 0, 0 names searched" 0 "0 names searched"
want_green_ok "an empty default names file passes with the OK line"

# With no names the gate must not search at all: some grep replacements (ugrep)
# match every line when -f gets an empty pattern file. A fake grep first on PATH
# does that; it is on PATH for this one gate run only.
new_repo "empty-list-greedy-grep"
write_file "docs/notes.md" $'harmless\n' track
FAKE_BIN="${TMP}/greedy-grep-bin"
mkdir -p "$FAKE_BIN"
cat > "${FAKE_BIN}/grep" <<'FAKE'
#!/usr/bin/env bash
# A grep whose empty -f pattern list matches every line.
args=("$@")
for ((i = 0; i < ${#args[@]} - 1; i++)); do
  if [[ "${args[$i]}" == "-f" && ! -s "${args[$((i + 1))]}" ]]; then
    echo "1:match"
    exit 0
  fi
done
exec /usr/bin/grep "$@"
FAKE
chmod +x "${FAKE_BIN}/grep"
capture env -u FORSGREN_PRIVATE_NAMES PATH="${FAKE_BIN}:${PATH}" HOME="$EMPTY_HOME" \
  FORSGREN_PRIVATE_NAMES_FILE="$EMPTY_FILE" "$GATE" "$REPO"
want_exit "a grep that matches everything on an empty pattern list is not asked: exit 0, 0 names searched" 0 "0 names searched"
want_green_ok "an empty names file passes with the OK line even with a greedy grep first on PATH"

new_repo "env-no-names"
capture env -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" \
  FORSGREN_PRIVATE_NAMES=$'\n  \n# c\n' "$GATE" "$REPO"
want_exit "an env list with no names is exit 2: an emptied CI secret fails" 2 "no names"

new_repo "missing-file"
run_file "${TMP}/does-not-exist"
want_exit "a names file that does not exist is exit 2" 2 "does-not-exist"

# 16. an existing names file that cannot be read (chmod 000) is exit 2 with
# one FAIL line saying so, in gate mode and in --message mode, and never cat's
# own `Permission denied`. Exit 1 would read as `a name found`. Root reads a
# mode 000 file, so the case is skipped there.
new_repo "unreadable-names"
write_file "notes/plain.md" $'nothing to see\n' track
printf 'clean message\n' > "${TMP}/unreadable-msg"
UNREADABLE_NAMES="${TMP}/names-cannot-be-read"
cp "$NAMES_FILE" "$UNREADABLE_NAMES"
if [[ "$(id -u)" -eq 0 ]]; then
  echo "  skip: an unreadable names file is exit 2: running as root, which reads a mode 000 file"
else
  chmod 000 "$UNREADABLE_NAMES"
  run_file "$UNREADABLE_NAMES"
  chmod 644 "$UNREADABLE_NAMES"
  want_exit "an unreadable names file is exit 2, saying it cannot be read" 2 "cannot be read"
  want_said "an unreadable names file gives a FAIL line" "❌ FAIL"
  want_not_said "an unreadable names file" "Permission denied"
  chmod 000 "$UNREADABLE_NAMES"
  capture env -u FORSGREN_PRIVATE_NAMES HOME="$EMPTY_HOME" \
    FORSGREN_PRIVATE_NAMES_FILE="$UNREADABLE_NAMES" "$GATE" --message "${TMP}/unreadable-msg"
  chmod 644 "$UNREADABLE_NAMES"
  want_exit "--message on an unreadable names file is exit 2, saying it cannot be read" 2 "cannot be read"
  want_said "--message on an unreadable names file gives a FAIL line" "❌ FAIL"
  want_not_said "--message on an unreadable names file" "Permission denied"
fi

new_repo "substring"
write_file "docs/notes.md" $'acme-secret-repository\nmy-acme-secret-repo\nacme-secret-repo2\nxacme-secret-repo\nacme-secret-repo_v2\n' track
run_file "$NAMES_FILE"
want_red "a name inside a longer word is a match (line 1)" "docs/notes.md:1"
for n in 2 3 4 5; do
  want_said "a name inside a longer word is a match (line ${n})" "docs/notes.md:${n}"
done
want_not_said "a name inside a longer word" "$NAME_A" "$NAME_B"

# The ruling: the gate takes over the data guard's substring matching, so a
# name joined to a longer token on both sides (a workflow file name) is a hit.
new_repo "embedded"
write_file ".github/workflows/ci.yml" $'name: ci\nuses: apply-acme-secret-repo.yml\n' track
run_file "$NAMES_FILE"
want_red "a name embedded in a longer token is red, naming file:line" ".github/workflows/ci.yml:2"
want_not_said "a name embedded in a longer token" "$NAME_A" "$NAME_B"

new_repo "boundaries"
write_file "a.md" $'https://github.com/acme-secret-repo\n' track
write_file "b.md" $'"globex-internal".\n' track
write_file "c.md" $'(acme-secret-repo)\n' track
write_file "d.md" $'acme-secret-repo.\n' track
run_file "$NAMES_FILE"
want_red "a name at a boundary is found (a.md)" "a.md:1"
want_said "a name at a boundary is found (b.md)" "b.md:1"
want_said "a name at a boundary is found (c.md)" "c.md:1"
want_said "a name at a boundary is found (d.md)" "d.md:1"

new_repo "untracked"
write_file "scratch.md" $'acme-secret-repo\n'
run_file "$NAMES_FILE"
want_red "an untracked, not-ignored file is judged (git add -A stages it)" "scratch.md:1"
want_not_said "an untracked file" "$NAME_A" "$NAME_B"

new_repo "untracked-ignored"
write_file ".gitignore" $'scratch.md\n' track
write_file "scratch.md" $'acme-secret-repo\n'
run_file "$NAMES_FILE"
want_green_ok "an ignored untracked file is not judged (git add -A skips it)"

new_repo "nothing-tracked"
git -C "$REPO" rm -q -f main.go Scripts/private_names_allowed.txt
printf 'Scripts/private_names_allowed.txt\n' > "${REPO}/.git/info/exclude"
write_file "Scripts/private_names_allowed.txt" $'# nothing is allowed here\n'
run_file "$NAMES_FILE"
want_exit "a repository with no files at all is exit 2: the scan read nothing" 2 "no tracked or untracked files"

new_repo "path"
write_file "docs/Acme-Secret-Repo.notes.md" $'harmless\n' track
write_file "docs/other.md" $'harmless\n' track
run_file "$NAMES_FILE"
want_red "a tracked path with a name is red, by its number" "tracked path #"
want_not_said "a tracked path" "$NAME_A" "docs/Acme" "notes.md"

# A tracked path that names a private name AND whose content does too: the
# content hit's `file:line` must not print the path, or the name leaks.
new_repo "path-and-content"
write_file "docs/acme-secret-repo.md" $'see acme-secret-repo for details\n' track
run_file "$NAMES_FILE"
want_red "a path and its content both naming a name is red" "tracked path #"
want_not_said "a path that names a name, with a content hit" "$NAME_A" "docs/acme"

# A tracked symlink is stored as its target text. A target that names a name
# is a hit, even when the link dangles; it is reported by number, never by
# name or path.
new_repo "symlink-target"
ln -s acme-secret-repo "${REPO}/link"
git -C "$REPO" add link
run_file "$NAMES_FILE"
want_red "a symlink whose target names a name is red" "tracked path #"
want_said "a symlink target hit says so" "(link target)"
want_not_said "a symlink target" "$NAME_A" "$NAME_B"

# FBP stages with `git add -A`, the WORKING TREE, so a link is judged by what
# the working tree holds, not by its index entry. (a) A tracked link retargeted
# in the working tree only; (b) a tracked regular file replaced by a dangling
# link in the working tree only. Neither change is staged here.
new_repo "symlink-worktree"
ln -s plain-target "${REPO}/lnk"
git -C "$REPO" add lnk
rm "${REPO}/lnk"
ln -s acme-secret-repo-target "${REPO}/lnk"
run_file "$NAMES_FILE"
want_red "a tracked link retargeted in the working tree to a name is red" "tracked path #"
want_said "a retargeted working tree link says so" "(link target)"
want_not_said "a retargeted working tree link" "$NAME_A" "$NAME_B"
new_repo "symlink-worktree-replaces-file"
write_file "a.txt" $'harmless\n' track
rm "${REPO}/a.txt"
ln -s ACME-SECRET-REPO "${REPO}/a.txt"
run_file "$NAMES_FILE"
want_red "a tracked file replaced by a link naming a name is red" "tracked path #"
want_said "a link replacing a tracked file says so" "(link target)"
want_not_said "a link replacing a tracked file" "$NAME_A" "$NAME_B"

# The gate turns tracing off for itself: under bash -x, a trace of the list
# would print every name.
new_repo "traced"
capture env -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" \
  FORSGREN_PRIVATE_NAMES="$NAMES_ENV" bash -x "$GATE" "$REPO"
want_green_ok "a traced run on a clean tree is green"
want_not_said "a bash -x run" "$NAME_A" "$NAME_B"

# A tracked file that cannot be read cannot be judged: that is not a clean
# scan. Red, by number only (its path may hold a name, and grep's own
# `Permission denied` line would print the path). Root reads mode 000 files,
# so the case is skipped there.
new_repo "unreadable"
write_file "notes/widget-plan.md" $'nothing to see\n' track
chmod 000 "${REPO}/notes/widget-plan.md"
if [[ "$(id -u)" -eq 0 ]]; then
  echo "  skip: an unreadable tracked file is red: running as root, which reads a mode 000 file"
else
  run_file "$NAMES_FILE"
  chmod 644 "${REPO}/notes/widget-plan.md"
  want_red "an unreadable tracked file is red" "tracked path #"
  want_said "an unreadable file says it could not be read" "could not be read"
  want_not_said "an unreadable file" "widget-plan" "Permission denied"
fi

# --- A repository-specific EXTRA list, merged with the shared one ------------
# A name that only the extra list holds must be found in a file and in a
# message, the shared list unchanged. Sources, merged with the shared list:
#   locally  FORSGREN_PRIVATE_NAMES_EXTRA_FILE, else the file
#            $HOME/.config/forsgren/private-names-extra/<name>, <name> being
#            the basename of the origin remote URL without .git
#   in CI    env FORSGREN_PRIVATE_NAMES_EXTRA (from a secret of that name)
# A missing extra list is fine; a present but unreadable file is exit 2.
NAME_X="initech-vault"
EXTRA_FILE="${TMP}/extra-names"
printf '# made-up extra names of one repository\n%s\n' "$NAME_X" > "$EXTRA_FILE"

# run_extra <env-assignment...>: the shared list from the file, plus the given
# extra settings; HOME is the empty home unless an assignment sets it.
run_extra() {
  capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_EXTRA -u FORSGREN_PRIVATE_NAMES_EXTRA_FILE \
    HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" "$@" "$GATE" "$REPO"
}

new_repo "extra-file"
write_file "docs/notes.md" $'harmless\nsee initech-vault for details\n' track
run_extra FORSGREN_PRIVATE_NAMES_EXTRA_FILE="$EXTRA_FILE"
want_red "a name only on the extra list (file variable) is found, file:line" "docs/notes.md:2"
want_not_said "an extra-list name" "$NAME_X" "$NAME_A" "$NAME_B"

run_extra
want_green_ok "without any extra list the same name passes (the shared list is unchanged)"

new_repo "extra-shared"
write_file "docs/notes.md" $'see acme-secret-repo\n' track
run_extra FORSGREN_PRIVATE_NAMES_EXTRA_FILE="$EXTRA_FILE"
want_red "the extra list ADDS: a shared-list name is still found" "docs/notes.md:1"

new_repo "extra-default"
git -C "$REPO" remote add origin "https://example.invalid/acme/widget-site.git"
write_file "docs/notes.md" $'initech-vault\n' track
EXTRA_HOME="${TMP}/home-with-extra"
mkdir -p "${EXTRA_HOME}/.config/forsgren/private-names-extra"
cp "$EXTRA_FILE" "${EXTRA_HOME}/.config/forsgren/private-names-extra/widget-site"
run_extra HOME="$EXTRA_HOME"
want_red "the default extra file is named by the origin remote's basename" "docs/notes.md:1"
cp "$EXTRA_FILE" "${EXTRA_HOME}/.config/forsgren/private-names-extra/other-site"
rm "${EXTRA_HOME}/.config/forsgren/private-names-extra/widget-site"
run_extra HOME="$EXTRA_HOME"
want_green_ok "another repository's extra file is not read"

new_repo "extra-env"
write_file "docs/notes.md" $'initech-vault\n' track
run_extra FORSGREN_PRIVATE_NAMES_EXTRA="$NAME_X"
want_red "a name only in env FORSGREN_PRIVATE_NAMES_EXTRA (CI) is found" "docs/notes.md:1"
want_not_said "an extra-env name" "$NAME_X"

capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_EXTRA_FILE HOME="$EMPTY_HOME" \
  FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" FORSGREN_PRIVATE_NAMES_EXTRA="$NAME_X" \
  "$GATE" --message - <<< "touch the Pre-Initech-Vault-v2 notes"
want_exit "--message - finds a name only the extra list holds" 1 "the commit message names a private name"
want_not_said "--message - extra" "$NAME_X"
capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_EXTRA_FILE -u FORSGREN_PRIVATE_NAMES_EXTRA \
  HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" "$GATE" --message - <<< "touch the Pre-Initech-Vault-v2 notes"
want_rc "--message - passes that message without the extra list" 0

# The extra list does not stand in for the shared one: CI with the extra
# secret but no shared list still fails.
capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" \
  FORSGREN_PRIVATE_NAMES_EXTRA="$NAME_X" "$GATE" "$REPO"
want_exit "an extra list alone does not replace a missing shared list" 2 "no list of private names"

# An emptied shared env secret stays an error although the extra list has names.
capture env -u FORSGREN_PRIVATE_NAMES_FILE HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES=$'# nothing\n' \
  FORSGREN_PRIVATE_NAMES_EXTRA="$NAME_X" "$GATE" "$REPO"
want_exit "an emptied shared secret is still exit 2 beside a full extra list" 2 "has no names in it"

new_repo "extra-unreadable"
write_file "docs/notes.md" $'harmless\n' track
UNREADABLE_EXTRA="${TMP}/extra-unreadable-names"
cp "$EXTRA_FILE" "$UNREADABLE_EXTRA"
chmod 000 "$UNREADABLE_EXTRA"
if [[ "$(id -u)" -eq 0 ]]; then
  echo "  skip: an unreadable extra file is exit 2: running as root, which reads a mode 000 file"
else
  run_extra FORSGREN_PRIVATE_NAMES_EXTRA_FILE="$UNREADABLE_EXTRA"
  want_exit "a present but unreadable extra file is exit 2" 2 "cannot be read"
  want_not_said "an unreadable extra file" "Permission denied" "$NAME_X"
fi
chmod 644 "$UNREADABLE_EXTRA"

# Mutation proofs: the extra list is what finds the name, and it adds.
new_repo "extra-mutants"
write_file "docs/notes.md" $'initech-vault\nacme-secret-repo\n' track
EXTRA_IGNORED="${TMP}/mutant-ignore/Scripts/check_private_names.sh"
if selftest_mutant "$GATE" "$EXTRA_IGNORED" "s/^  LIST=\"\${LIST}\".*\$/  :/"; then
  cp Scripts/lib_private_names.sh Scripts/lib_sha256.sh "$(dirname "$EXTRA_IGNORED")/"
  capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_EXTRA HOME="$EMPTY_HOME" \
    FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" FORSGREN_PRIVATE_NAMES_EXTRA_FILE="$EXTRA_FILE" "$EXTRA_IGNORED" "$REPO"
  if grep -qF "docs/notes.md:1" <<< "$OUT"; then
    fail "mutation proof: a gate that ignores the extra list still found the extra-only name"
  else
    echo "  ok: mutation proof: a gate that ignores the extra list misses the extra-only name"
  fi
fi
EXTRA_REPLACES="${TMP}/mutant-replace/Scripts/check_private_names.sh"
if selftest_mutant "$GATE" "$EXTRA_REPLACES" "s/^  LIST=\"\${LIST}\".*\$/  LIST=\"\${EXTRA}\"/"; then
  cp Scripts/lib_private_names.sh Scripts/lib_sha256.sh "$(dirname "$EXTRA_REPLACES")/"
  capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_EXTRA HOME="$EMPTY_HOME" \
    FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" FORSGREN_PRIVATE_NAMES_EXTRA_FILE="$EXTRA_FILE" "$EXTRA_REPLACES" "$REPO"
  if grep -qF "docs/notes.md:2" <<< "$OUT"; then
    fail "mutation proof: a gate whose extra list replaces the shared one still found the shared name"
  else
    echo "  ok: mutation proof: a gate whose extra list replaces the shared one misses the shared name"
  fi
fi

# Mutation proof: the no-name assertion can fail. A gate that prints the
# matched line (the mutation turns `file:line` into `file:line:content`) must
# be caught by the very assertion the cases above use.
new_repo "reveal"
write_file "docs/notes.md" $'see acme-secret-repo for details\n' track
MUTANT="${TMP}/mutant/Scripts/check_private_names.sh"
if selftest_mutant "$GATE" "$MUTANT" "s/lineno=\${hit%%:\*}/lineno=\$hit/"; then
  # The gate sources its list parser from beside itself; so does the mutant.
  cp Scripts/lib_private_names.sh Scripts/lib_sha256.sh "$(dirname "$MUTANT")/"
  run_file_with "$MUTANT" "$NAMES_FILE"
  if [[ "$RC" -eq 1 ]] && reveals "$NAME_A"; then
    echo "  ok: mutation proof: a gate that prints the matched line fails the no-name assertion"
  else
    fail "mutation proof: the mutant gate that prints the matched line was not caught (exit ${RC}). Output: ${OUT}"
  fi
  run_file "$NAMES_FILE"
  if reveals "$NAME_A"; then
    fail "the real gate reveals the name on the mutation proof's repository. Output: ${OUT}"
  else
    echo "  ok: mutation proof: the real gate, on the same repository, reveals nothing"
  fi
fi

# --- The repository's OWN name is not private inside it (canon v2) -----------
# NAME_A is listed. A repository whose origin basename is NAME_A may name it;
# NAME_B, another listed name, stays blocked there; a repository with no origin
# keeps both. The name is compared ignoring case, for every URL form.

# run_own <repo>: the gate on <repo> with the shared list from the file.
run_own() {
  capture env -u FORSGREN_PRIVATE_NAMES HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" "${OWN_GATE:-$GATE}" "$1"
}

# own_message <text>: --message - run INSIDE $REPO, as FBP.sh runs it.
own_message() {
  # shellcheck disable=SC2016
  capture env -u FORSGREN_PRIVATE_NAMES HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" \
    bash -c 'cd "$1" && "$2" --message - <<< "$3"' _ "$REPO" "${OWN_GATE:-$GATE}" "$1"
}

own_url=0
for url in "https://example.invalid/acme/acme-secret-repo.git" "https://example.invalid/acme/Acme-Secret-Repo" \
  "git@example.invalid:acme/acme-secret-repo.git" "ssh://git@example.invalid/acme/ACME-SECRET-REPO.git"; do
  own_url=$((own_url + 1))
  new_repo "own-${own_url}"
  git -C "$REPO" remote add origin "$url"
  write_file "docs/notes.md" $'see acme-secret-repo issue 1\nAcme-Secret-Repo\n' track
  run_own "$REPO"
  want_green_ok "own name ${own_url}: a file naming the repository's own name passes"
  want_not_said "own name ${own_url}" "$NAME_A"
  own_message "acme-secret-repo: Pre-ACME-Secret-Repo notes"
  want_rc "own name ${own_url}: --message names the own name and passes" 0
  want_not_said "own name ${own_url} message" "$NAME_A"
done

# 19. the allowed lines (canon v3). allow_row <path> <line>: the row
# path|sha256 of the exact line content (no trailing newline).
allow_row() {
  printf '%s|%s\n' "$1" "$(printf '%s' "$2" | shasum -a 256 | awk '{ print $1 }')"
}
ALLOWED_LINE="probe path initech-vault/probe"
NAMES_ALLOW="${TMP}/names-allow"
printf 'initech-vault\n' > "$NAMES_ALLOW"
set_allowed() { write_file "Scripts/private_names_allowed.txt" "$1"; }

new_repo "allow-ok"
write_file "src/probe.txt" "${ALLOWED_LINE}"$'\nother\n' track
set_allowed "$(printf '# header\n\n'; allow_row "src/probe.txt" "$ALLOWED_LINE")"$'\n'
run_file "$NAMES_ALLOW"
want_green_ok "allowed lines: an allowed exact line passes"
want_not_said "allowed lines, pass" "initech-vault"

new_repo "allow-moved"
write_file "src/other.txt" "${ALLOWED_LINE}"$'\n' track
set_allowed "$(allow_row "src/probe.txt" "$ALLOWED_LINE")"$'\n'
run_file "$NAMES_ALLOW"
want_red "allowed lines: the same line in another file is red" "src/other.txt:1"
want_red "allowed lines: the row of the moved line is stale" "is stale"
want_not_said "allowed lines, moved" "initech-vault"

new_repo "allow-dup"
write_file "src/probe.txt" "${ALLOWED_LINE}"$'\n' track
write_file "src/copy.txt" "${ALLOWED_LINE}"$'\n' track
set_allowed "$(allow_row "src/probe.txt" "$ALLOWED_LINE")"$'\n'
run_file "$NAMES_ALLOW"
want_red "allowed lines: a line hash on two lines is red" "is duplicated"
want_red "allowed lines: the second copy is red" "src/copy.txt:1"
want_not_said "allowed lines, duplicated" "initech-vault"

new_repo "allow-changed"
write_file "src/probe.txt" "${ALLOWED_LINE}x"$'\n' track
set_allowed "$(allow_row "src/probe.txt" "$ALLOWED_LINE")"$'\n'
run_file "$NAMES_ALLOW"
want_red "allowed lines: a line changed by one character is red" "src/probe.txt:1"
want_red "allowed lines: the row of the changed line is stale" "is stale"

new_repo "allow-stale"
write_file "src/probe.txt" $'harmless\n' track
set_allowed "$(allow_row "src/probe.txt" "$ALLOWED_LINE")"$'\n'
run_file "$NAMES_ALLOW"
want_red "allowed lines: a row that matches no line is red" "row #1 is stale"

new_repo "allow-malformed"
write_file "src/probe.txt" $'harmless\n' track
set_allowed $'# header\nsrc/probe.txt|not-a-hash\n'
run_file "$NAMES_ALLOW"
want_red "allowed lines: a malformed row is red, named by its row number" "row #2 is malformed"

new_repo "allow-missing"
git -C "$REPO" rm -q -f Scripts/private_names_allowed.txt
run_file "$NAMES_ALLOW"
want_exit "allowed lines: a missing data file is red (exit 2)" 2 "private_names_allowed.txt is missing"

new_repo "allow-empty"
write_file "src/probe.txt" $'harmless\n' track
run_file "$NAMES_ALLOW"
want_green_ok "allowed lines: a comments-only data file with no hits passes"
write_file "src/probe.txt" "${ALLOWED_LINE}"$'\n' track
run_file "$NAMES_ALLOW"
want_red "allowed lines: a comments-only data file allows nothing" "src/probe.txt:1"

new_repo "own-other"
git -C "$REPO" remote add origin "https://example.invalid/acme/acme-secret-repo.git"
write_file "docs/notes.md" $'acme-secret-repo\nsee globex-internal here\n' track
run_own "$REPO"
want_red "own name: another listed name in the same repository is still red" "docs/notes.md:2"
want_not_said "own name, other name" "$NAME_A" "$NAME_B"
own_message "see globex-internal and acme-secret-repo"
want_exit "own name: --message with another listed name is still exit 1" 1 "the commit message names a private name"
want_not_said "own name, other name in a message" "$NAME_A" "$NAME_B"

new_repo "own-no-origin"
write_file "docs/notes.md" $'acme-secret-repo\n' track
run_own "$REPO"
want_red "no origin keeps every name: the file is red" "docs/notes.md:1"
own_message "acme-secret-repo"
want_exit "no origin keeps every name: --message is exit 1" 1 "the commit message names a private name"

# Mutation proof: a gate that does not leave the own name out is caught.
new_repo "own-mutant"
git -C "$REPO" remote add origin "https://example.invalid/acme/acme-secret-repo.git"
write_file "docs/notes.md" $'acme-secret-repo\n' track
OWN_MUTANT="${TMP}/mutant-own/Scripts/check_private_names.sh"
# shellcheck disable=SC2016
if selftest_mutant "$GATE" "$OWN_MUTANT" 's/^  own="\$(origin_repo_name \.)" || return 0$/  return 0/'; then
  cp Scripts/lib_private_names.sh Scripts/lib_sha256.sh "$(dirname "$OWN_MUTANT")/"
  OWN_GATE="$OWN_MUTANT" run_own "$REPO"
  if [[ "$RC" -eq 1 ]] && grep -qF "docs/notes.md:1" <<< "$OUT"; then
    echo "  ok: mutation proof: a gate that does not leave the own name out is red on the own name"
  else
    fail "mutation proof: a gate that does not leave the own name out was not caught (exit ${RC}). Output: ${OUT}"
  fi
  run_own "$REPO"
  want_green_ok "mutation proof: the real gate, on the same repository, passes"
fi
OWN_GATE=""

# 20. canon v4: a canon-marked file is checked against the own name too.
CANON_LINE="# canon: probe_file v1"
# canon_filler <n>: n harmless lines.
canon_filler() { local i; for ((i = 1; i <= $1; i++)); do printf 'filler %s\n' "$i"; done; }

# canon_repo <name> <file-content>: a repository whose own name is NAME_A,
# with Scripts/probe.sh tracked.
canon_repo() {
  new_repo "$1"
  git -C "$REPO" remote add origin "https://example.invalid/acme/acme-secret-repo.git"
  write_file "Scripts/probe.sh" "$2"$'\n' track
}

canon_repo "canon-own" "$(printf '#!/usr/bin/env bash\n%s\nsee acme-secret-repo\n' "$CANON_LINE")"
run_own "$REPO"
want_red "canon v4: a canon file with its own repository's name is red" "Scripts/probe.sh:3"
want_not_said "canon own name" "$NAME_A" "$NAME_B"

canon_repo "noncanon-own" "$(printf '#!/usr/bin/env bash\n# not a marker\nsee acme-secret-repo\n')"
run_own "$REPO"
want_green_ok "canon v4: a non-canon file with its own name still passes"

canon_repo "canon-other" "$(printf '#!/usr/bin/env bash\n%s\nsee globex-internal\n' "$CANON_LINE")"
run_own "$REPO"
want_red "canon v4: a canon file with another private name is red" "Scripts/probe.sh:3"
want_not_said "canon other name" "$NAME_A" "$NAME_B"

canon_repo "canon-line-40" "$(canon_filler 39; printf '%s\nsee acme-secret-repo\n' "$CANON_LINE")"
run_own "$REPO"
want_red "canon v4: a marker on line 40 is recognised" "Scripts/probe.sh:41"

canon_repo "canon-line-41" "$(canon_filler 40; printf '%s\nsee acme-secret-repo\n' "$CANON_LINE")"
run_own "$REPO"
want_green_ok "canon v4: a marker on line 41 is not recognised"

canon_repo "canon-clean" "$(printf '#!/usr/bin/env bash\n%s\nnothing private\n' "$CANON_LINE")"
run_own "$REPO"
want_green_ok "canon v4: a canon file with no private name passes"

# 22. canon v5: bytes, not characters. The gate runs here under a UTF-8
# locale, the shell locale of a Mac, where BSD grep stops matching a line at
# its first byte that is not valid UTF-8 and BSD sed stops with `illegal byte
# sequence`. The gate must compare every byte whatever the caller's locale.
UTF8_LOCALE="C.UTF-8"
if ! grep -qx -- "C.UTF-8" <<< "$(locale -a 2>/dev/null || true)"; then
  UTF8_LOCALE="en_US.UTF-8"
fi
# run_utf8 <repo>: run_own under the UTF-8 locale.
run_utf8() {
  capture env -u FORSGREN_PRIVATE_NAMES LC_ALL="$UTF8_LOCALE" HOME="$EMPTY_HOME" \
    FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" "${OWN_GATE:-$GATE}" "$1"
}

new_repo "utf8-line"
write_file "docs/notes.md" $'caf\xc3\xa9 \xe2\x80\x9cglobex-internal\xe2\x80\x9d\n' track
run_utf8 "$REPO"
want_red "canon v5: a name on a line with a curly quote and an e-acute is red" "docs/notes.md:1"
want_not_said "canon v5 UTF-8 line" "$NAME_A" "$NAME_B"

new_repo "invalid-byte-line"
write_file "docs/notes.md" $'ok\nbad \xff byte then globex-internal\n' track
run_utf8 "$REPO"
want_red "canon v5: a name after a byte invalid in UTF-8, on the same line, is red" "docs/notes.md:2"
want_not_said "canon v5 invalid byte" "$NAME_A" "$NAME_B"
if grep -qF "illegal byte sequence" <<< "$OUT"; then
  fail "canon v5: a byte invalid in UTF-8 still makes a tool print 'illegal byte sequence'. Output: ${OUT}"
else
  echo "  ok: canon v5: no tool prints 'illegal byte sequence'"
fi

canon_repo "canon-invalid-byte" "$(printf '#!/usr/bin/env bash\n%s\n# \xff\nsee acme-secret-repo\n' "$CANON_LINE")"
run_utf8 "$REPO"
want_red "canon v5: a canon file holding a byte invalid in UTF-8 is still canon (own name red)" "Scripts/probe.sh:4"

canon_repo "binary-clean" "$(printf '\x89PNG\r\n\xff\xfe\x01 no name\n')"
run_utf8 "$REPO"
want_green_ok "canon v5: a binary file with no listed name passes, quietly"
want_not_said "canon v5 binary" "illegal byte sequence"

# A tool that fails during the scan fails the gate: exit 2, the file by its
# number, never a pass. The shim's head fails for every file.
new_repo "tool-error"
write_file "docs/notes.md" $'harmless\n' track
SHIM="${TMP}/shim-head"
mkdir -p "$SHIM"
printf '#!/bin/sh\necho "head: simulated failure" >&2\nexit 3\n' > "${SHIM}/head"
chmod +x "${SHIM}/head"
capture env -u FORSGREN_PRIVATE_NAMES PATH="${SHIM}:${PATH}" HOME="$EMPTY_HOME" \
  FORSGREN_PRIVATE_NAMES_FILE="$NAMES_FILE" "$GATE" "$REPO"
want_exit "canon v5: a tool error during the scan is exit 2, naming the file by number" 2 "tracked path #1 could not be scanned"

# Mutation proof: the old command shape (grep and sed under the caller's
# locale) misses the name after the invalid byte, so the case above catches it.
new_repo "locale-mutant"
write_file "docs/notes.md" $'bad \xff byte then globex-internal\n' track
LOCALE_MUTANT="${TMP}/mutant-locale/Scripts/check_private_names.sh"
if selftest_mutant "$GATE" "$LOCALE_MUTANT" 's/^export LC_ALL=C$/:/'; then
  cp Scripts/lib_private_names.sh Scripts/lib_sha256.sh "$(dirname "$LOCALE_MUTANT")/"
  OWN_GATE="$LOCALE_MUTANT" run_utf8 "$REPO"
  if grep -qF "docs/notes.md:1 names a private name" <<< "$OUT"; then
    fail "mutation proof: a gate under the caller's UTF-8 locale still found the name after the invalid byte (exit ${RC}). Output: ${OUT}"
  else
    echo "  ok: mutation proof: a gate under the caller's UTF-8 locale misses the name after the invalid byte"
  fi
  run_utf8 "$REPO"
  want_red "mutation proof: the real gate, on the same repository, finds it" "docs/notes.md:1 names a private name"
fi
OWN_GATE=""

# 21. CI fails closed. The sentinel names a file that cannot exist.
CI_SENTINEL="/dev/null/ci-reads-only-the-secret"
new_repo "ci-clean"
write_file "docs/notes.md" $'see acme-secret-repo\n' track
capture env HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES_FILE="$CI_SENTINEL" FORSGREN_PRIVATE_NAMES="$NAMES_ENV" "$GATE" "$REPO"
want_red "CI: the secret present is used, with the sentinel set" "docs/notes.md:1"
want_not_said "CI secret present" "$NAME_A" "$NAME_B"
capture env -u FORSGREN_PRIVATE_NAMES HOME="$DEFAULT_HOME" FORSGREN_PRIVATE_NAMES_FILE="$CI_SENTINEL" "$GATE" "$REPO"
want_exit "CI: secret missing, sentinel set, a valid local list present: exit 2" 2 "does not exist"
want_not_said "CI secret missing, local list" "$NAME_A" "$NAME_B"
capture env -u FORSGREN_PRIVATE_NAMES HOME="$EMPTY_HOME" FORSGREN_PRIVATE_NAMES_FILE="$CI_SENTINEL" "$GATE" "$REPO"
want_exit "CI: secret missing, sentinel set, no local list: exit 2" 2 "does not exist"
capture env -u FORSGREN_PRIVATE_NAMES -u FORSGREN_PRIVATE_NAMES_FILE HOME="$DEFAULT_HOME" "$GATE" "$REPO"
want_red "local run without the sentinel: the local list fallback still works" "docs/notes.md:1"

selftest_end "the private-names gate does not keep listed names out of tracked files, or passes without a list, or fails an emptied secret" \
  "private-names gate is red with file:line (never the name) on a listed name, case-insensitively and as a substring, reads its list from a file or from env, passes an existing names file with no names, and is exit 2 when no list, an env list with no names, a missing names file or no tracked file is there"
