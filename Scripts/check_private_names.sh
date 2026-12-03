#!/usr/bin/env bash
# canon: check_private_names v5
# Scripts/check_private_names.sh
#
# This repository is public, so no tracked or untracked file
# (one git add -A would stage) may name a private repository. The names live OUTSIDE the repository (Yves's ruling,
# 2026-10-04); writing them here to keep them out of here would publish them.
#
# Usage: Scripts/check_private_names.sh [repo-dir]   (default: the current directory)
#        Scripts/check_private_names.sh --message <file>   (<file> - : stdin)
#
# The list, the first source that is set and non-empty wins:
#   1. env FORSGREN_PRIVATE_NAMES, newline-separated (the CI Actions secret)
#   2. the file FORSGREN_PRIVATE_NAMES_FILE, else
#      ${HOME}/.config/forsgren/private-names; one name per line
# Blank lines and lines starting with # are not names.
#
# EXTRA list, merged with the shared one (it adds, never replaces): names that
# only this repository must keep out. In CI env FORSGREN_PRIVATE_NAMES_EXTRA
# (an Actions secret of that name); locally the file
# FORSGREN_PRIVATE_NAMES_EXTRA_FILE, else
# ${HOME}/.config/forsgren/private-names-extra/<name>, <name> being the
# basename of the origin remote URL without .git. A missing extra list is fine
# (only the shared list is used); an extra file that exists but cannot be read
# is exit 2. Both modes (the scan and --message) use it.
#
# It searches the CONTENT and the PATH of every tracked file (git ls-files) and
# of every untracked, not-ignored file (git ls-files -o --exclude-standard:
# exactly what git add -A would stage; an untracked symlink is judged by its
# readlink target; a tracked symlink is judged by the WORKING TREE too, which
# is what git add -A stages, plus its index entry when that is a link, so a
# staged link that was changed since is judged both ways; no content is read
# through a link: git commits the link text, not the target's content),
# case-insensitively, for a SUBSTRING: a listed name anywhere inside a longer
# token is a hit (so `acme-secret-repo` is found inside `acme-secret-repository`,
# `my-acme-secret-repo` and `apply-acme-secret-repo.yml`). Yves's ruling: the
# gate takes over the data guard's `grep -iF` matching.
#
# THE OWN NAME (canon v2): a repository's own name is not private inside that
# repository. The basename of the origin remote URL (https, scp or ssh form,
# with or without .git, as the extra-list lookup derives it) is left out of
# the list, compared ignoring case, in the tree scan and in --message. Every
# other listed name stays blocked; a repository with no origin keeps every
# name. The own name is never printed.
#
# THE OWN NAME, canon v4: the exception ends for a canon-marked file. A file
# whose first 40 lines hold a marker line `# canon: <name> v<N>` (the estate
# parity check's definition: sed -n -E
# 's/^# canon: ([a-z0-9_]+) v([1-9][0-9]*)( .*)?$/\1/p' on the first 40 lines;
# line 40 is recognised, line 41 is not) is checked against EVERY listed name,
# the own name included. Reason: a canon file is copied to every site and to
# public forsgren, so it has to be safe in every repository that receives it,
# not only in the one it was edited in. A file without the marker, and
# --message (a commit message is not a canon file), keep the own-name
# exception above.
#
# THE ALLOWED LINES (canon v3): the data file Scripts/private_names_allowed.txt
# of the checked tree lists the only content hits that pass: one row per line,
# `path|sha256`, the sha256 (lowercase hex) of the EXACT line content without
# its trailing newline. A hit of a listed name passes only when its file is
# that path AND its line hash matches a row; no name is ever in the file.
# Blank lines and lines starting with # are not rows. Red (named by row number,
# never a name): a malformed row; a row that matches no hit line (stale); a row
# whose hash is on two or more hit lines anywhere in the tree (duplicated).
# A missing data file is exit 2; a file with comments only allows nothing. A
# path hit or a link target is never allowed. With no names nothing is
# searched, so the rows are only checked for their format then.
#
# The FAIL lines name `file:line` for a content hit (`tracked path #N:line`
# when the path itself names a private name) and `tracked path #N in
# git ls-files` for a path hit, NEVER the name and never a matching path:
# sfl and FBP.sh quote FAIL lines and CI prints them on the job summary.
#
# --message <file> (FBP.sh, before anything else): searches only the text of
# <file>, a commit message, with the same list sources and the same substring,
# case-insensitive matching, and no repository scan. It prints nothing when
# the message is clean and ONE FAIL line, never the name nor the message, on a
# hit (exit 1). A message cannot be judged without a list, so no list at all,
# an env list or a names file with no names all pass (exit 0): locally FBP.sh
# makes an empty list itself, and CI never commits through FBP.sh. Exit 2 only
# when <file> cannot be read, or the names file exists but cannot be read.
# FBP.sh hands the message in on stdin (--message -), never as an argument and
# never in a file, so no trace or process list shows it.
#
# Exit 0 clean. Exit 1 a name found. Exit 2 when:
#   - there is no list at all (no env list, no names file); in GitHub Actions
#     (GITHUB_ACTIONS=true) the FAIL line names the Actions secret
#     FORSGREN_PRIVATE_NAMES and says a fork's pull request gets no secrets,
#     elsewhere it names the three local sources;
#   - the env list FORSGREN_PRIVATE_NAMES has no names (an emptied CI secret);
#   - the names file FORSGREN_PRIVATE_NAMES_FILE names does not exist (an
#     empty FORSGREN_PRIVATE_NAMES_FILE counts as unset);
#   - the names file exists but cannot be read (one FAIL line, no path of cat);
#   - there is no tracked or untracked file (the scan read nothing);
#   - a tracked or untracked path (or the blob of a tracked symlink) could not
#     be read: `tracked path #N could not be read`, by number only, since
#     grep's own message would print the path (its stderr is discarded).
#     A scan that could not read is not a clean scan. Precedence: when a name
#     was also found, exit 1 stays (a name found outranks an unreadable file).
# An EXISTING names file with no names (zero bytes, blanks, comments) is not
# an error: the scan still lists every path (so the count and the `scan read
# nothing` check stay right) but searches nothing, finds nothing and exits 0
# with `0 names searched`. With no names nothing is searched, so the result does
# not depend on how a grep treats an empty pattern list (some match every
# line). No file's content is read then either, so an unreadable FILE is not
# reported. A symlink is different: its target text is read while the paths
# are listed, before any name is searched, so a tracked symlink whose blob
# cannot be read (or an untracked one whose readlink fails) is still reported
# as `could not be read` and exits 2 at 0 names. In CI the secret is the only
# source, so CI always fails without it or with an emptied one (fork pull
# requests included).
#
# The names never touch the disk: they are held in a variable and handed to
# grep through a process substitution (-f /dev/fd/N), so no process list,
# trace or temp file shows them, and no temp file is left behind when the
# gate is killed.
#
# BYTES, NOT CHARACTERS (canon v5): the whole gate runs under LC_ALL=C, set
# before anything else, whatever the caller's locale. Under a UTF-8 locale
# (a Mac shell's) BSD grep stopped matching a line at its first byte that is
# not valid UTF-8, so a name after such a byte was never found, and BSD sed
# stopped with `illegal byte sequence` on every binary file while the canon
# marker was read, so a canon file holding such a byte lost its canon rule;
# the gate printed the error and passed. Under LC_ALL=C every byte is a
# character, so every line of every file is compared whatever its bytes.
# Case folding (grep -i, and tr in the own-name rule) then folds ASCII only,
# which is what the names need: they are repository names, ASCII.
# A tool that fails while a path is scanned (the canon-marker read, a grep
# on the path or the link target) is exit 2 with `tracked path #N could not
# be scanned`, by number like an unreadable file; it never passes.
#
# Known limit: names are matched as BYTES in the file's own encoding. A file
# in an encoding that is not ASCII-compatible (UTF-16 or UTF-32, with or
# without a byte-order mark; EBCDIC) stores an ASCII name as other bytes (in
# UTF-16 a zero byte between the letters), so the gate does not search such a
# file effectively: a name in it is not found, and the file passes.

set -euo pipefail
# Tracing off: the list must never reach a trace (bash -x, or a CI debug run).
set +x
# Bytes, not characters (canon v5, see the header): before any grep or sed.
export LC_ALL=C

# The list parsing, shared with Scripts/sync_private_names_secrets.sh.
# Sourced from beside this script, before the cd below into the repository.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=Scripts/lib_private_names.sh
source "${ROOT}/Scripts/lib_private_names.sh"
# The sha256 helper of the allowed lines: sha256sum or shasum,
# whichever this machine has; Git for Windows has no shasum.
# shellcheck source=Scripts/lib_sha256.sh
source "${ROOT}/Scripts/lib_sha256.sh"

# 1 in --message mode: a missing or empty list passes (see the header).
MESSAGE_MODE=0

# read_list: the raw list text in LIST, from the first source that has one;
# SOURCE is env or file. The repository's EXTRA list is then added to it
# (add_extra_names); it never stands in for the shared list.
read_list() {
  read_shared_list
  PRIMARY_LIST="$LIST"
  if ! private_names_extra_read . EXTRA; then
    echo "❌ FAIL: the extra private-names file cannot be read"
    exit 2
  fi
  add_extra_names
}

# add_extra_names: the extra names ADD to the shared list.
add_extra_names() {
  LIST="${LIST}"$'\n'"${EXTRA}"
}

# read_shared_list: LIST from the shared list alone.
read_shared_list() {
  if [[ -n "${FORSGREN_PRIVATE_NAMES:-}" ]]; then
    LIST="$FORSGREN_PRIVATE_NAMES"
    SOURCE="env"
    return 0
  fi
  local file
  file="$(private_names_file)"
  if [[ ! -f "$file" ]]; then
    [[ "$MESSAGE_MODE" -eq 1 ]] && exit 0
    if private_names_file_given; then
      echo "❌ FAIL: the private-names file ${file} does not exist"
    elif [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
      echo "❌ FAIL: no list of private names: the Actions secret FORSGREN_PRIVATE_NAMES is not set or is empty here. A pull request from a fork gets no secrets, so this gate cannot run on it: the maintainer runs ./FBP.sh on the branch instead"
    else
      echo "❌ FAIL: no list of private names: set FORSGREN_PRIVATE_NAMES (newline-separated) or FORSGREN_PRIVATE_NAMES_FILE, or create ~/.config/forsgren/private-names"
    fi
    exit 2
  fi
  if ! private_names_read "$file" LIST; then
    echo "❌ FAIL: the private-names file ${file} cannot be read"
    exit 2
  fi
  SOURCE="file"
}

# drop_own_name: removes the repository's own name from PRIVATE_NAMES (one
# name per line, newline-terminated) and lowers PRIVATE_NAMES_COUNT by the
# lines removed. Case-insensitive; nothing is printed.
drop_own_name() {
  local own line kept="" count=0 lower_own lower_line
  own="$(origin_repo_name .)" || return 0
  lower_own="$(printf '%s' "$own" | tr '[:upper:]' '[:lower:]')"
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    lower_line="$(printf '%s' "$line" | tr '[:upper:]' '[:lower:]')"
    [[ "$lower_line" == "$lower_own" ]] && continue
    kept+="${line}"$'\n'
    count=$((count + 1))
  done <<< "$PRIVATE_NAMES"
  PRIVATE_NAMES="$kept"
  PRIVATE_NAMES_COUNT="$count"
}

# build_patterns: one ERE per name, newline-separated, in PATTERNS,
# regex-escaped, no boundary (a substring match). Sets COUNT to the number of
# names; exit 2 on none in an env list. The patterns stay in this variable and
# never touch the disk: grep reads them through match_names below. An existing
# file with no names gives empty PATTERNS, which are never handed to grep
# (judge_path and check_message skip them at 0 names).
build_patterns() {
  private_names_parse "$PRIMARY_LIST"
  COUNT="$PRIVATE_NAMES_COUNT"
  PATTERNS="$(printf '%s' "$PRIVATE_NAMES" | sed 's/[][\.*^$+?(){}|/]/\\&/g')"
  if [[ "$COUNT" -eq 0 && "$SOURCE" == env && "$MESSAGE_MODE" -eq 0 ]]; then
    echo "❌ FAIL: the list of private names in FORSGREN_PRIVATE_NAMES has no names in it: an emptied secret is not a clean scan"
    exit 2
  fi
  private_names_parse "$LIST"
  ALL_COUNT="$PRIVATE_NAMES_COUNT"
  ALL_PATTERNS="$(printf '%s' "$PRIVATE_NAMES" | sed 's/[][\.*^$+?(){}|/]/\\&/g')"
  drop_own_name
  COUNT="$PRIVATE_NAMES_COUNT"
  PATTERNS="$(printf '%s' "$PRIVATE_NAMES" | sed 's/[][\.*^$+?(){}|/]/\\&/g')"
}

# match_names <grep options...>: grep -i -E with the escaped names as its
# pattern list and the caller's options and operands. The list goes in through
# a process substitution (-f /dev/fd/N), never as an argument and never as a
# file: a process list shows no name, and a SIGKILL leaves none on disk.
# PATTERNS holds no trailing newline (command substitution strips it), so the
# pattern list holds no empty line, which would match every line.
match_names() {
  grep -i -E -f <(printf '%s\n' "${MATCH_PATTERNS-$PATTERNS}") "$@"
}

# is_canon_file <path>: succeeds when the first 40 lines of the regular file
# hold a canon marker line (the parity check's definition, see the header).
# Returns 1 when it does not, 2 when head or sed failed (the caller reports
# it). An unreadable file is not canon here; judge_path reports it as unreadable.
is_canon_file() {
  local found
  [[ -f "$1" && ! -L "$1" ]] || return 1
  [[ -r "$1" ]] || return 1
  found="$(head -n 40 -- "$1" 2>/dev/null | sed -n -E 's/^# canon: ([a-z0-9_]+) v([1-9][0-9]*)( .*)?$/\1/p' 2>/dev/null)" || return 2
  [[ -n "$found" ]]
}

# scan_error: a tool failed while path #N was scanned; reported by number
# (the tool's own message would print the path), and the run is exit 2.
scan_error() {
  echo "❌ FAIL: tracked path #${N} could not be scanned: a tool failed on it, so it cannot be judged"
  UNREAD=1
}

# names_in <text>: succeeds when the text holds a listed name, fails with 1
# when not, and reports a scan error (returning 1) when grep itself failed.
names_in() {
  local rc=0
  # A here-string, not a pipe: under pipefail, grep -q closing the pipe early
  # can SIGPIPE the printf and turn a match into a miss.
  match_names -q <<< "$1" 2>/dev/null || rc=$?
  [[ "$rc" -le 1 ]] || { scan_error; return 1; }
  return "$rc"
}

# line_allowed <path> <line>: records the hit's hash and succeeds when the
# allowed-lines file has the row path|hash for it.
line_allowed() {
  local hash
  # A hash that cannot be taken is exit 2 (sha256_of said why): an empty one
  # would only make every allowed line a finding, for a reason nobody sees.
  hash="$(printf '%s' "$2" | sha256_of -)" || { echo "❌ FAIL: cannot take the sha256 of a hit line, so the allowed lines cannot be judged"; exit 2; }
  HIT_KEYS+="${1}|${hash}"$'\n'
  HIT_HASHES+="${hash}"$'\n'
  grep -qxF -- "${1}|${hash}" <<< "$ALLOWED_KEYS"
}

# load_allowed: reads Scripts/private_names_allowed.txt of the checked tree
# into ALLOWED_KEYS (path|hash per line); exit 2 when it is missing, exit 1
# on malformed rows (by row number, the line number in the file).
load_allowed() {
  local file="Scripts/private_names_allowed.txt" line n=0 bad=0
  if [[ ! -f "$file" ]]; then
    echo "❌ FAIL: ${file} is missing: it lists the allowed lines (comments only when none is allowed)"
    exit 2
  fi
  while IFS= read -r line || [[ -n "$line" ]]; do
    n=$((n + 1))
    [[ -z "$line" || "$line" == \#* ]] && continue
    if [[ "$line" =~ ^[^|]+\|[0-9a-f]{64}$ ]]; then
      ALLOWED_KEYS+="${line}"$'\n'
      ALLOWED_ROWS+=("${n}|${line}")
    else
      echo "❌ FAIL: ${file} row #${n} is malformed: expected path|sha256 (lowercase hex)"
      bad=1
    fi
  done < "$file"
  [[ "$bad" -eq 0 ]] || exit 1
}

# check_allowed_rows: every row matches exactly one hit line (stale: none;
# duplicated: its hash on two or more hit lines). Sets FOUND on a bad row.
check_allowed_rows() {
  local entry n row hash keys hashes
  for entry in ${ALLOWED_ROWS[@]+"${ALLOWED_ROWS[@]}"}; do
    n="${entry%%|*}"
    row="${entry#*|}"
    hash="${row##*|}"
    keys="$(grep -cxF -- "$row" <<< "$HIT_KEYS" || true)"
    hashes="$(grep -cxF -- "$hash" <<< "$HIT_HASHES" || true)"
    if [[ "$hashes" -ge 2 ]]; then
      echo "❌ FAIL: Scripts/private_names_allowed.txt row #${n} is duplicated: its line hash is on ${hashes} lines in the tree"
      FOUND=1
    elif [[ "$keys" -eq 0 ]]; then
      echo "❌ FAIL: Scripts/private_names_allowed.txt row #${n} is stale: it matches no line"
      FOUND=1
    fi
  done
}

# judge_path <path> <link-target-or-empty> <is-link 0|1> [index-target]: judges
# one path, its symlink target text (the working tree's, and the index
# entry's when given) and its content (not for a link); counts it in N (the numbering
# runs over the tracked list, then the untracked one). Sets FOUND to 1 on a hit.
judge_path() {
  local path="$1" target="$2" islink="$3" shown hits hit lineno rc canon
  N=$((N + 1))
  # No names: nothing to search, and grep is not asked (see the header).
  [[ "$ALL_COUNT" -eq 0 ]] && return 0
  # A canon file is judged against every name, the own one included.
  MATCH_PATTERNS="$PATTERNS"
  canon=0
  is_canon_file "$path" || canon=$?
  if [[ "$canon" -eq 2 ]]; then
    scan_error
    return 0
  fi
  if [[ "$canon" -eq 0 ]]; then
    MATCH_PATTERNS="$ALL_PATTERNS"
  fi
  [[ -n "$MATCH_PATTERNS" ]] || return 0
  shown="$path"
  if names_in "$path"; then
    echo "❌ FAIL: tracked path #${N} in git ls-files names a private name"
    FOUND=1
    shown="tracked path #${N}"
  fi
  # A symlink is judged by its target text, which may dangle.
  if [[ "$islink" -eq 1 ]] && names_in "$target"; then
    echo "❌ FAIL: tracked path #${N} (link target) names a private name"
    FOUND=1
  elif [[ -n "${4:-}" ]] && names_in "$4"; then
    echo "❌ FAIL: tracked path #${N} (link target) names a private name"
    FOUND=1
  fi
  # No content through a link: git commits the link text, not the target file.
  [[ "$islink" -eq 1 ]] && return 0
  [[ -f "$path" ]] || return 0
  # grep exits 0 on a hit, 1 on none, above 1 when it could not read the file.
  # Its stderr names the path, so it goes nowhere; the failure is told by number.
  rc=0
  hits="$(match_names -a -n -- "$path" 2>/dev/null)" || rc=$?
  if [[ "$rc" -gt 1 ]]; then
    echo "❌ FAIL: tracked path #${N} could not be read: a file that cannot be read cannot be judged"
    UNREAD=1
    return 0
  fi
  [[ -z "$hits" ]] && return 0
  while IFS= read -r hit; do
    lineno=${hit%%:*}
    if line_allowed "$path" "${hit#*:}"; then
      continue
    fi
    echo "❌ FAIL: ${shown}:${lineno} names a private name"
    FOUND=1
  done <<< "$hits"
}

# scan_tracked: judges every tracked file (git ls-files), then every
# untracked, not-ignored one (git ls-files -o --exclude-standard: exactly what
# git add -A would stage). Sets N to the number of paths and FOUND to 1 on any hit.
scan_tracked() {
  local entry path mode sha target idx islink
  FOUND=0
  UNREAD=0
  N=0
  while IFS= read -r -d '' entry; do
    path="${entry#*$'\t'}"
    mode="${entry%% *}"
    sha="${entry#* }"
    sha="${sha%% *}"
    target=""
    idx=""
    islink=0
    if [[ -L "$path" ]]; then
      islink=1
      target="$(readlink -- "$path" 2>/dev/null)" || {
        N=$((N + 1))
        echo "❌ FAIL: tracked path #${N} could not be read: a file that cannot be read cannot be judged"
        UNREAD=1
        continue
      }
    fi
    if [[ "$mode" == 120000 ]]; then
      idx="$(git cat-file blob "$sha" 2>/dev/null)" || {
        N=$((N + 1))
        echo "❌ FAIL: tracked path #${N} could not be read: a file that cannot be read cannot be judged"
        UNREAD=1
        continue
      }
    fi
    judge_path "$path" "$target" "$islink" "$idx"
  done < <(git ls-files -s -z)
  while IFS= read -r -d '' path; do
    target=""
    if [[ -L "$path" ]]; then
      target="$(readlink -- "$path" 2>/dev/null)" || {
        N=$((N + 1))
        echo "❌ FAIL: tracked path #${N} could not be read: a file that cannot be read cannot be judged"
        UNREAD=1
        continue
      }
      judge_path "$path" "$target" 1
    else
      judge_path "$path" "" 0
    fi
  done < <(git ls-files -o --exclude-standard -z)
}

# check_message <file>: the --message mode; exits, never returns.
check_message() {
  local msg="$1"
  MESSAGE_MODE=1
  # "-" is the message on stdin (FBP.sh): no file to leave behind.
  [[ "$msg" == "-" ]] || [[ -f "$msg" && -r "$msg" ]] || { echo "❌ FAIL: cannot read the commit message file"; exit 2; }
  read_list
  build_patterns
  [[ "$COUNT" -eq 0 ]] && exit 0
  local rc=0
  match_names -a -q -- "$msg" 2>/dev/null || rc=$?
  if [[ "$rc" -eq 0 ]]; then
    echo "❌ FAIL: the commit message names a private name: reword it (Scripts/check_private_names.sh)"
    exit 1
  fi
  if [[ "$rc" -gt 1 ]]; then
    echo "❌ FAIL: the commit message file could not be read"
    exit 2
  fi
  exit 0
}

if [[ "${1:-}" == "--message" ]]; then
  check_message "${2:-}"
fi

REPO="${1:-.}"
cd "$REPO" || { echo "❌ FAIL: cannot enter ${REPO}"; exit 2; }

LIST=""
PRIMARY_LIST=""
EXTRA=""
SOURCE=""
PATTERNS=""
ALL_PATTERNS=""
ALL_COUNT=0
read_list

ALLOWED_KEYS=""
ALLOWED_ROWS=()
HIT_KEYS=""
HIT_HASHES=""
load_allowed
build_patterns
scan_tracked
[[ "$ALL_COUNT" -eq 0 ]] || check_allowed_rows

if [[ "$N" -eq 0 ]]; then
  echo "❌ FAIL: no tracked or untracked files: the scan read nothing"
  exit 2
fi

if [[ "$FOUND" -ne 0 ]]; then
  exit 1
fi
if [[ "$UNREAD" -ne 0 ]]; then
  exit 2
fi
echo "OK: no private name in ${N} tracked and untracked paths and files (${COUNT} names searched)"
