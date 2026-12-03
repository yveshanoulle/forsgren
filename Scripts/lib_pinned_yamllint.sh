#!/usr/bin/env bash
# canon: lib_pinned_yamllint v1
# Scripts/lib_pinned_yamllint.sh
#
# Where Scripts/check_yamllint.sh gets yamllint from: our own pinned, hashed
# lock, never a Homebrew formula.
# Homebrew has no lockfile, and its yamllint and PyYAML change under a gate.
#
#   pinned_yamllint_ensure
#     finds or builds the pinned yamllint and puts its bin directory FIRST on
#     PATH (exported), so `yamllint` is the pinned one even when a Homebrew
#     copy is earlier on PATH. A Homebrew copy is only reported, on stderr, as
#     ignored; it is never a source. Every failure is a red line and exit 1:
#     no lock, a lock with no hash, no pinned python, an install pip refuses (a
#     hash that does not match is that), or a result that does not report the
#     pinned version. There is no fallback to another yamllint, because that
#     would hide the cause.
#
# macOS and other local machines: a virtual environment on the pinned Python
# (python-build-standalone's python@3.14, ~/.estate-tools/python@3.14/*/bin),
# built with `pip install --require-hashes --only-binary=:all: --no-deps` from
# Scripts/darwin_yamllint_requirements.txt (Apple Silicon and Intel alike: the lock
# hashes every published file of its pins, so pip takes the cp314 macosx wheel of the
# machine it runs on; the Python under python@3.14 must be that machine's). It is CACHED in
# ${ESTATE_TOOLS_DIR:-$HOME/.estate-tools}/yamllint-lock/<version>-<first 12
# hex of the lock's sha256>/: reused while its stamp (the lock's sha256 and the
# Python's version) matches and it reports the pinned version, rebuilt when the
# lock changed. bin/yamllint there is a wrapper that runs `python -m yamllint`
# of that venv.
#
# Linux (the CI lint job): the repository's Linux tool installer (in forsgren,
# install_tools_linux.sh) has ALREADY built the
# pinned venv from Scripts/linux_yamllint_requirements.txt and put its
# yamllint on PATH (a link to .../yamllint-venv/bin/yamllint). That one is
# reused, once it reports the version the lock pins, and a second venv is not
# built. Only where it is not present does the Linux lock build one as above.
#
# Seams for Scripts/test_lib_pinned_yamllint.sh: PINNED_YAMLLINT_OS (default
# `uname -s`), PINNED_YAMLLINT_LOCK (the macOS lock), PINNED_YAMLLINT_LINUX_LOCK,
# PINNED_YAMLLINT_PYTHON (the interpreter that builds the venv),
# PINNED_YAMLLINT_PIP_ARGS (extra pip arguments, a fixture's --no-index
# --find-links <dir>) and ESTATE_TOOLS_DIR.
#
# SOURCED, never run. The EXIT trap it needs while building is put back as it
# was before it returns.

PINNED_YAMLLINT_SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=Scripts/lib_sha256.sh
source "${PINNED_YAMLLINT_SCRIPTS}/lib_sha256.sh"
# shellcheck source=Scripts/lib_tmp.sh
source "${PINNED_YAMLLINT_SCRIPTS}/lib_tmp.sh"

PINNED_YAMLLINT_WORK=""
PINNED_YAMLLINT_COMPLETED=0

# The EXIT trap while building. COMPLETED is the last statement of a finished
# build: an abort that would end with exit 0 (bash 3.2 under set -e) is turned
# into exit 1.
pinned_yamllint__cleanup() {
  local rc=$?
  [ -z "$PINNED_YAMLLINT_WORK" ] || rm -rf "$PINNED_YAMLLINT_WORK"
  if [ "$PINNED_YAMLLINT_COMPLETED" -ne 1 ]; then
    echo "❌ FAIL: the pinned yamllint build aborted before completing" >&2
    [ "$rc" -ne 0 ] || rc=1
    exit "$rc"
  fi
}

pinned_yamllint__die() {
  echo "❌ FAIL: pinned yamllint: $*" >&2
  exit 1
}

# pinned_yamllint__reports <yamllint> <version>: it runs and says that version.
pinned_yamllint__reports() {
  local out
  out="$("$1" --version 2>&1)" || return 1
  [ "$out" = "yamllint $2" ]
}

# pinned_yamllint__note_homebrew <pinned> <original PATH>: say, never use, a
# Homebrew yamllint. PATH lookups in this file are `type -P yamllint`: a file on
# PATH, never a function or alias, and no run of yamllint, so the self-test job
# needs no yamllint of its own (Scripts/test_quality_jobs.sh, pin 3g).
pinned_yamllint__note_homebrew() {
  local first
  first="$(PATH="$2" type -P yamllint 2>/dev/null)" || return 0
  [ "$first" != "$1" ] || return 0
  case "$first" in
    /opt/homebrew/* | /usr/local/* | */Cellar/*)
      echo "note: ignoring the Homebrew yamllint at ${first}; the gate uses the pinned ${1}" >&2
      ;;
  esac
}

# pinned_yamllint__use <dir> <original PATH> <yamllint>: the bin directory first.
pinned_yamllint__use() {
  PATH="$1:$2"
  export PATH
  pinned_yamllint__note_homebrew "$3" "$2"
}

pinned_yamllint_ensure() {
  local os lock version lockhash tools dest py pyver stamp old_trap orig_path="$PATH"
  local found link pip_extra=()
  os="${PINNED_YAMLLINT_OS:-$(uname -s)}"
  if [ "$os" = Linux ]; then
    lock="${PINNED_YAMLLINT_LINUX_LOCK:-${PINNED_YAMLLINT_SCRIPTS}/linux_yamllint_requirements.txt}"
  else
    lock="${PINNED_YAMLLINT_LOCK:-${PINNED_YAMLLINT_SCRIPTS}/darwin_yamllint_requirements.txt}"
  fi
  [ -f "$lock" ] || pinned_yamllint__die "the lock ${lock} is missing — nothing says which yamllint to trust, and a Homebrew one is not a substitute"
  grep -q -- '--hash=sha256:' "$lock" || pinned_yamllint__die "${lock} carries no --hash line — an unhashed install would trust whatever PyPI serves"
  version="$(sed -n 's/^yamllint==\([0-9][0-9A-Za-z.+!-]*\).*/\1/p' "$lock" | head -1)"
  [ -n "$version" ] || pinned_yamllint__die "${lock} pins no yamllint==<version>"

  # Linux: the venv install_tools_linux.sh built, reused as it is.
  if [ "$os" = Linux ]; then
    found="$(type -P yamllint 2>/dev/null || true)"
    if [ -n "$found" ]; then
      link="$(readlink "$found" 2>/dev/null || true)"
      case "${link:-$found}" in
        */yamllint-venv/bin/yamllint)
          if pinned_yamllint__reports "$found" "$version"; then
            PATH="$(dirname "$found"):${PATH}"
            export PATH
            return 0
          fi
          ;;
      esac
    fi
  fi

  lockhash="$(sha256_of "$lock")" || pinned_yamllint__die "cannot take the sha256 of ${lock}"
  tools="${ESTATE_TOOLS_DIR:-$HOME/.estate-tools}"
  dest="${tools}/yamllint-lock/${version}-${lockhash:0:12}"
  stamp="${dest}/stamp"

  py="${PINNED_YAMLLINT_PYTHON:-}"
  if [ -z "$py" ]; then
    if [ "$os" = Linux ]; then
      py="$(command -v python3 2>/dev/null || true)"
    else
      # The glob is sorted, so the last one is the newest build.
      for found in "${tools}"/python@3.14/*/bin/python3; do
        [ ! -x "$found" ] || py="$found"
      done
    fi
  fi
  pyver=""
  if [ -n "$py" ] && [ -x "$py" ]; then
    pyver="$("$py" -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])' 2>/dev/null || true)"
  fi

  # The cached venv: the lock's hash and the Python's version are its stamp.
  if [ -x "${dest}/bin/yamllint" ] && [ -f "$stamp" ] \
    && [ "$(sed -n 1p "$stamp")" = "$lockhash" ] \
    && { [ -z "$pyver" ] || [ "$(sed -n 2p "$stamp")" = "$pyver" ]; } \
    && pinned_yamllint__reports "${dest}/bin/yamllint" "$version"; then
    pinned_yamllint__use "${dest}/bin" "$orig_path" "${dest}/bin/yamllint"
    return 0
  fi

  [ -n "$py" ] && [ -x "$py" ] || pinned_yamllint__die "no pinned python: expected ${tools}/python@3.14/*/bin/python3 (or PINNED_YAMLLINT_PYTHON) — Homebrew's python is not used"
  [ -n "$pyver" ] || pinned_yamllint__die "${py} does not run"
  if [ -z "${PINNED_YAMLLINT_PYTHON:-}" ] && [ "$os" != Linux ]; then
    case "$pyver" in
      3.14.*) ;;
      *) pinned_yamllint__die "${py} is Python ${pyver}, the lock ${lock} covers 3.14 wheels only" ;;
    esac
  fi

  PINNED_YAMLLINT_COMPLETED=0
  PINNED_YAMLLINT_WORK="$(tmp_dir lib_pinned_yamllint)" || pinned_yamllint__die "cannot make a temp folder under ${TMPDIR:-/tmp}"
  old_trap="$(trap -p EXIT)"
  trap pinned_yamllint__cleanup EXIT
  echo "pinned yamllint ${version}: building ${dest} from ${lock}" >&2
  read -r -a pip_extra <<<"${PINNED_YAMLLINT_PIP_ARGS:-}" || true
  "$py" -m venv "${PINNED_YAMLLINT_WORK}/venv" >&2 \
    || pinned_yamllint__die "creating the virtual environment with ${py} failed"
  "${PINNED_YAMLLINT_WORK}/venv/bin/python" -m pip install --quiet --disable-pip-version-check \
    --require-hashes --only-binary=:all: --no-deps ${pip_extra[@]+"${pip_extra[@]}"} -r "$lock" >&2 \
    || pinned_yamllint__die "pip install --require-hashes from ${lock} failed (a hash that does not match shows up here); no other yamllint is used"
  mkdir -p "${tools}/yamllint-lock" || pinned_yamllint__die "cannot create ${tools}/yamllint-lock"
  rm -rf "${dest}.new.$$" "$dest"
  mv "${PINNED_YAMLLINT_WORK}/venv" "${dest}.new.$$" || pinned_yamllint__die "cannot move the venv to ${dest}"
  mv "${dest}.new.$$" "$dest" || pinned_yamllint__die "cannot move the venv to ${dest}"
  # The venv is ${dest} itself (its bin/ is pip's); our wrapper is in ${dest}/bin
  # too, named yamllint, so pip's own script cannot be the one that runs.
  rm -f "${dest}/bin/yamllint"
  printf '#!/bin/sh\nexec "%s/bin/python" -m yamllint "$@"\n' "$dest" > "${dest}/bin/yamllint"
  chmod 755 "${dest}/bin/yamllint"
  pinned_yamllint__reports "${dest}/bin/yamllint" "$version" \
    || { rm -rf "$dest"; pinned_yamllint__die "the built yamllint does not report ${version}"; }
  printf '%s\n%s\n' "$lockhash" "$pyver" > "$stamp"
  rm -rf "$PINNED_YAMLLINT_WORK"
  PINNED_YAMLLINT_WORK=""
  trap - EXIT
  [ -z "$old_trap" ] || eval "$old_trap"
  PINNED_YAMLLINT_COMPLETED=1
  pinned_yamllint__use "${dest}/bin" "$orig_path" "${dest}/bin/yamllint"
}
