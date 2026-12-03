#!/usr/bin/env bash
# canon: test_lib_pinned_yamllint v1
# Scripts/test_lib_pinned_yamllint.sh
#
# Self-test of Scripts/lib_pinned_yamllint.sh, which finds or builds the pinned
# yamllint for Scripts/check_yamllint.sh. No network: the install is the real
# pip with --require-hashes, from a local fixture wheel
# (Scripts/lib_fake_pinned_yamllint.sh), into an ESTATE_TOOLS_DIR of its own.
#
# Pinned behaviours:
#   1. the lock builds a venv under ESTATE_TOOLS_DIR/yamllint-lock/<version>-<hash>
#      and the bin of it is first on PATH
#   2. the second call reuses it (no build); a stamp that names another lock
#      hash makes it rebuild; another lock content lands in another folder
#   3. a Homebrew-style yamllint EARLIER on PATH is not the one that runs
#   4. a missing lock is red, naming the lock, and nothing is built
#   5. a hash that does not match the wheel is red (pip refuses), nothing is
#      cached, and no other yamllint runs
#   6. a lock with no --hash line is red
#   7. no pinned python is red (Homebrew's is no substitute)
#   8. Linux: the venv install_tools_linux.sh built (a link to
#      .../yamllint-venv/bin/yamllint on PATH, at the pinned version) is reused,
#      with no second build
#   9. Linux: a yamllint on PATH that is not that venv (a hosted image's own)
#      is not trusted: it falls to the build, red here without a python
#  10. the real macOS lock serves Apple Silicon AND Intel: it carries the hash of
#      PyYAML's cp314 macosx_11_0_arm64 wheel and of its cp314 macosx_10_13_x86_64
#      wheel (pip, with --require-hashes, takes the one of its own machine; the
#      hashes are PyPI's, checked with `pip download --platform
#      macosx_10_13_x86_64 --python-version 3.14` from an arm64 Mac)
#  11. the real macOS lock and the Linux lock pin the same packages at the same
#      versions (no drift between the two)
# Mutation proofs (a weakened COPY of the lib must flip the case):
#   A. --require-hashes dropped: case 5 turns green
#   B. the PATH order swapped: case 3 runs the other yamllint
#   C. the stamp's lock hash not compared: case 2's rebuild does not happen
#   D. the Linux venv reuse dropped: case 8 builds (red without a python)
#   E. any yamllint on PATH trusted on Linux: case 9 runs the image's one
#   F. a copy of the macOS lock without the x86_64 PyYAML hash: case 10 is red
#   G. a copy of the macOS lock with another PyYAML version: case 11 is red

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# shellcheck source=Scripts/lib_sha256.sh
source "${ROOT}/Scripts/lib_sha256.sh"
# shellcheck source=Scripts/lib_has.sh
source "${ROOT}/Scripts/lib_has.sh"
# shellcheck source=Scripts/lib_tmp.sh
source "${ROOT}/Scripts/lib_tmp.sh"
# shellcheck source=Scripts/lib_fake_pinned_yamllint.sh
source "${ROOT}/Scripts/lib_fake_pinned_yamllint.sh"
LIB="${ROOT}/Scripts/lib_pinned_yamllint.sh"

TMP="$(tmp_dir test_lib_pinned_yamllint)" || exit 1
trap 'rm -rf "$TMP"' EXIT

failed=0
ok() { echo "OK:   $*"; }
fail() { echo "❌ FAIL: $*"; failed=1; }
indent_out() { echo "      ${1//$'\n'/$'\n'      }"; }

PY="$(fake_pinned_python)"
WHEELS="${TMP}/wheels"
fake_wheel_dir "$WHEELS" || { echo "❌ FAIL: cannot build the fixture wheel"; exit 1; }
LOCK="${TMP}/lock.txt"
fake_lock "$LOCK" "$WHEELS"
PIP_ARGS="--no-index --find-links ${WHEELS}"

# A yamllint that is not ours: first on PATH, it reports the pinned version (as
# a hosted image's might) but any real run says BROKEN-OTHER and fails.
OTHER="${TMP}/other/bin"
mkdir -p "$OTHER"
cat > "${OTHER}/yamllint" <<'STUB'
#!/bin/sh
[ "$1" = --version ] && { echo "yamllint 1.38.0"; exit 0; }
echo BROKEN-OTHER
exit 7
STUB
chmod 755 "${OTHER}/yamllint"

# The shell every case runs the lib in: source it, ensure, then the command.
DRIVER="${TMP}/driver.sh"
cat > "$DRIVER" <<'DRV'
set -euo pipefail
source "$1"
pinned_yamllint_ensure
if [ -n "${2:-}" ]; then eval "$2"; fi
DRV

# run_lib <lib> <estate-dir> <command> [VAR=value...]: sets RC and OUT.
run_lib() {
  local lib="$1" estate="$2" cmd="$3"
  shift 3
  OUT="$(env ESTATE_TOOLS_DIR="$estate" PINNED_YAMLLINT_OS=Darwin PINNED_YAMLLINT_LOCK="$LOCK" \
    PINNED_YAMLLINT_PIP_ARGS="$PIP_ARGS" PINNED_YAMLLINT_PYTHON="$PY" "$@" \
    bash "$DRIVER" "$lib" "$cmd" 2>&1)"
  RC=$?
}

# --- the cases, each a function of the lib under test: status 0 when its
# expectation holds. The real lib must satisfy all; a mutant must break one.

case1() {
  local e="${TMP}/c1"
  run_lib "$1" "$e" "y=\$(type -P yamllint); echo \"\$y\"; \"\$y\" x.yml"
  [ "$RC" -eq 0 ] && [[ "$OUT" == *"${e}/yamllint-lock/1.38.0-"*"/bin/yamllint"* ]] \
    && [[ "$OUT" == *PINNED-YAMLLINT* ]] && [ -f "$(ls -d "${e}"/yamllint-lock/*/stamp)" ]
}

case2() {
  local e="${TMP}/c2" first second third stamp
  run_lib "$1" "$e" 'true'
  first="$OUT"
  run_lib "$1" "$e" 'true'
  second="$OUT"
  [ "$RC" -eq 0 ] && [[ "$first" == *"building"* ]] && [[ "$second" != *"building"* ]] || return 1
  stamp="$(ls -d "${e}"/yamllint-lock/*/stamp)"
  printf 'not-the-lock-hash\n%s\n' "$("$PY" -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])')" > "$stamp"
  run_lib "$1" "$e" 'true'
  third="$OUT"
  [ "$RC" -eq 0 ] && [[ "$third" == *"building"* ]]
}

case2b() {
  local e="${TMP}/c2b" lock2="${TMP}/lock2.txt"
  run_lib "$1" "$e" 'true'
  { cat "$LOCK"; echo "# another lock content"; } > "$lock2"
  run_lib "$1" "$e" 'true' PINNED_YAMLLINT_LOCK="$lock2"
  local folders=("${e}"/yamllint-lock/*/)
  [ "$RC" -eq 0 ] && [ "${#folders[@]}" -eq 2 ]
}

case3() {
  local e="${TMP}/c3"
  run_lib "$1" "$e" "y=\$(type -P yamllint); echo \"\$y\"; \"\$y\" x.yml" PATH="${OTHER}:${PATH}"
  [ "$RC" -eq 0 ] && [[ "$OUT" == *PINNED-YAMLLINT* ]] && [[ "$OUT" != *BROKEN-OTHER* ]]
}

case4() {
  local e="${TMP}/c4"
  run_lib "$1" "$e" 'true' PINNED_YAMLLINT_LOCK="${TMP}/no-such-lock.txt" PATH="${OTHER}:${PATH}"
  [ "$RC" -ne 0 ] && [[ "$OUT" == *"no-such-lock.txt"* ]] && [[ "$OUT" == *missing* ]] \
    && [ ! -d "${e}/yamllint-lock" ]
}

case5() {
  local e="${TMP}/c5" bad="${TMP}/lock_bad.txt"
  fake_lock "$bad" "$WHEELS" "0000000000000000000000000000000000000000000000000000000000000000"
  run_lib "$1" "$e" 'true' PINNED_YAMLLINT_LOCK="$bad" PATH="${OTHER}:${PATH}"
  [ "$RC" -ne 0 ] && [[ "$OUT" == *"pip install --require-hashes"* ]] && [[ "$OUT" != *BROKEN-OTHER* ]] \
    && [ -z "$(ls -A "${e}/yamllint-lock" 2>/dev/null)" ]
}

case6() {
  local e="${TMP}/c6" nohash="${TMP}/lock_nohash.txt"
  printf 'yamllint==1.38.0\n' > "$nohash"
  run_lib "$1" "$e" 'true' PINNED_YAMLLINT_LOCK="$nohash"
  [ "$RC" -ne 0 ] && [[ "$OUT" == *"no --hash line"* ]]
}

case7() {
  local e="${TMP}/c7"
  mkdir -p "$e"
  OUT="$(env -u PINNED_YAMLLINT_PYTHON ESTATE_TOOLS_DIR="$e" PINNED_YAMLLINT_OS=Darwin PINNED_YAMLLINT_LOCK="$LOCK" \
    PINNED_YAMLLINT_PIP_ARGS="$PIP_ARGS" PATH="${OTHER}:${PATH}" bash "$DRIVER" "$1" "" 2>&1)"
  RC=$?
  [ "$RC" -ne 0 ] && [[ "$OUT" == *"no pinned python"* ]]
}

# The venv install_tools_linux.sh leaves: <root>/yamllint-venv/bin/yamllint, and
# <root>/pinned-tools/bin/yamllint a link to it.
make_ci_venv() {
  local root="$1" version="$2"
  mkdir -p "${root}/yamllint-venv/bin" "${root}/pinned-tools/bin"
  printf '#!/bin/sh\necho "yamllint %s"\n' "$version" > "${root}/yamllint-venv/bin/yamllint"
  chmod 755 "${root}/yamllint-venv/bin/yamllint"
  ln -sf "${root}/yamllint-venv/bin/yamllint" "${root}/pinned-tools/bin/yamllint"
}

case8() {
  local e="${TMP}/c8" ci="${TMP}/ci8"
  make_ci_venv "$ci" 1.38.0
  # No python at all: the only way through is reusing the CI venv.
  OUT="$(env ESTATE_TOOLS_DIR="$e" PINNED_YAMLLINT_OS=Linux PINNED_YAMLLINT_LINUX_LOCK="$LOCK" \
    PINNED_YAMLLINT_PYTHON="${TMP}/no-python" PATH="${ci}/pinned-tools/bin:${PATH}" \
    bash "$DRIVER" "$1" "type -P yamllint" 2>&1)"
  RC=$?
  [ "$RC" -eq 0 ] && [[ "$OUT" == *"${ci}/pinned-tools/bin/yamllint"* ]] && [ ! -d "${e}/yamllint-lock" ]
}

case9() {
  local e="${TMP}/c9"
  OUT="$(env ESTATE_TOOLS_DIR="$e" PINNED_YAMLLINT_OS=Linux PINNED_YAMLLINT_LINUX_LOCK="$LOCK" \
    PINNED_YAMLLINT_PYTHON="${TMP}/no-python" PATH="${OTHER}:${PATH}" \
    bash "$DRIVER" "$1" "yamllint" 2>&1)"
  RC=$?
  [ "$RC" -ne 0 ] && [[ "$OUT" != *BROKEN-OTHER* ]] && [[ "$OUT" == *"no pinned python"* ]]
}

# The real locks, not the fixture: the macOS lock must serve both CPUs.
REAL_DARWIN_LOCK="${ROOT}/Scripts/darwin_yamllint_requirements.txt"
REAL_LINUX_LOCK="${ROOT}/Scripts/linux_yamllint_requirements.txt"
PYYAML_MACOS_ARM64_HASH="34d5fcd24b8445fadc33f9cf348c1047101756fd760b4dacb5c3e99755703310"
PYYAML_MACOS_X86_64_HASH="8d1fab6bb153a416f9aeb4b8763bc0f22a5586065f86f7664fc23339fc1c1fac"

# case10 <lock>: the hashes of both PyYAML macOS cp314 wheels are in it.
case10() {
  OUT=""
  RC=0
  grep -F -q -- "--hash=sha256:${PYYAML_MACOS_ARM64_HASH}" "$1" \
    && grep -F -q -- "--hash=sha256:${PYYAML_MACOS_X86_64_HASH}" "$1"
}

# pins <lock>: its package==version lines, sorted.
pins() {
  sed -n 's/^\([A-Za-z0-9_.-][A-Za-z0-9_.-]*==[0-9][^ ]*\).*/\1/p' "$1" | sort
}

# case11 <lock>: the same package==version lines as the Linux lock.
case11() {
  local mine theirs
  OUT=""
  RC=0
  mine="$(pins "$1")"
  theirs="$(pins "$REAL_LINUX_LOCK")"
  [ -n "$mine" ] && [ "$mine" = "$theirs" ]
}

check() { # <label> <function> <text> [argument, default the lib]
  local out
  if "$2" "${4:-$LIB}"; then
    ok "$1: $3"
  else
    out="$OUT"
    fail "$1: $3 (exit ${RC})"
    indent_out "$out"
  fi
}

check "case 1" case1 "the lock builds a venv under ESTATE_TOOLS_DIR and its bin is first on PATH"
check "case 2" case2 "a second call reuses the venv, a stamp of another lock hash rebuilds"
check "case 2b" case2b "another lock content lands in another folder"
check "case 3" case3 "a yamllint earlier on PATH is not the one that runs"
check "case 4" case4 "a missing lock is red, naming it, nothing built"
check "case 5" case5 "a hash that does not match is red, nothing cached, no other yamllint"
check "case 6" case6 "a lock with no --hash line is red"
check "case 7" case7 "no pinned python is red"
check "case 8" case8 "Linux reuses the venv install_tools_linux.sh built, no second one"
check "case 9" case9 "Linux does not trust a yamllint that is not that venv"
check "case 10" case10 "the macOS lock carries both PyYAML macOS wheels (Apple Silicon and Intel)" "$REAL_DARWIN_LOCK"
check "case 11" case11 "the macOS lock pins what the Linux lock pins" "$REAL_DARWIN_LOCK"

# --- Mutation proofs: the case must FAIL against the weakened copy.
mutant() { # <label> <case-function> <text> <sed arguments...>
  local label="$1" fn="$2" text="$3" md="${TMP}/mutant_${1}"
  shift 3
  mkdir -p "$md"
  cp "${ROOT}/Scripts/lib_sha256.sh" "${ROOT}/Scripts/lib_tmp.sh" "$md/"
  sed "$@" "$LIB" > "${md}/lib_pinned_yamllint.sh"
  if cmp -s "$LIB" "${md}/lib_pinned_yamllint.sh"; then
    fail "mutation ${label}: the sed changed nothing, the proof would be vacuous"
    return 0
  fi
  if "$fn" "${md}/lib_pinned_yamllint.sh"; then
    fail "mutation proof ${label}: the weakened copy still satisfied ${fn}, so it is not what holds ${text}"
  else
    ok "mutation proof ${label}: ${text}"
  fi
}

# The sed scripts of the two mutants that need a dollar sign are files, quoted
# heredocs, so no shell expands them.
cat > "${TMP}/mutant_B.sed" <<'SED'
s/^  PATH="$1:$2"$/  PATH="$2:$1"/
SED
cat > "${TMP}/mutant_C.sed" <<'SED'
s/\[ "$(sed -n 1p "$stamp")" = "$lockhash" \]/true/
SED

mutant A case5 "a copy without --require-hashes accepts the wheel whose hash does not match" \
  -e 's/--require-hashes //'
mutant B case3 "a copy with the pinned bin last runs the other yamllint" -f "${TMP}/mutant_B.sed"
mutant C case2 "a copy that ignores the stamp's lock hash does not rebuild" -f "${TMP}/mutant_C.sed"
mutant D case8 "a copy without the Linux venv reuse builds a second one (red without a python)" \
  -e 's#\*/yamllint-venv/bin/yamllint)#*/no-such-venv/bin/yamllint)#'
mutant E case9 "a copy trusting any yamllint on Linux runs the image's one" \
  -e 's#\*/yamllint-venv/bin/yamllint)#*)#'

# Mutants of the LOCK: a copy that lost what the case holds must turn it red.
lock_mutant() { # <label> <case-function> <text> <sed arguments...>
  local label="$1" fn="$2" text="$3" ml="${TMP}/lockmutant_${1}.txt"
  shift 3
  sed "$@" "$REAL_DARWIN_LOCK" > "$ml"
  if cmp -s "$REAL_DARWIN_LOCK" "$ml"; then
    fail "mutation ${label}: the sed changed nothing, the proof would be vacuous"
    return 0
  fi
  if "$fn" "$ml"; then
    fail "mutation proof ${label}: the weakened lock still satisfied ${fn}, so it is not what holds ${text}"
  else
    ok "mutation proof ${label}: ${text}"
  fi
}

lock_mutant F case10 "a lock without the x86_64 PyYAML hash is red" \
  -e "/${PYYAML_MACOS_X86_64_HASH}/d"
lock_mutant G case11 "a lock with another PyYAML version is red" \
  -e 's/^pyyaml==6\.0\.3/pyyaml==6.0.2/'

if [ "$failed" -ne 0 ]; then
  echo "❌ lib_pinned_yamllint self-test failed"
  exit 1
fi
echo "✅ lib_pinned_yamllint self-test passed"
