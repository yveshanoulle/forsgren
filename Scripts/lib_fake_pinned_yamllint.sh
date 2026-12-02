#!/usr/bin/env bash
# Scripts/lib_fake_pinned_yamllint.sh
#
# Fixtures for the tests of Scripts/lib_pinned_yamllint.sh and of
# Scripts/check_yamllint.sh's use of it, with no network: a local wheel of a
# fake `yamllint` package that pip installs from a folder
# (PINNED_YAMLLINT_PIP_ARGS="--no-index --find-links <dir>"), and a lock whose
# hash is that wheel's. The real pip, with --require-hashes, does the checking.
#
#   fake_pinned_python            prints an interpreter that has venv and pip:
#                                 the pinned python@3.14 of ~/.estate-tools
#                                 when there is one, else python3
#   fake_wheel_dir <dir>          writes yamllint-1.38.0-py3-none-any.whl into
#                                 <dir>; `yamllint --version` says
#                                 `yamllint 1.38.0`, any other run prints
#                                 PINNED-YAMLLINT and exits with the status
#                                 FAKE_YAMLLINT_RC (default 0)
#   fake_lock <file> <dir> [hash] writes a one-line lock for that wheel; [hash]
#                                 replaces its real sha256 (a mismatch)
#
# SOURCED, never run. It sets no shell options and no traps.

fake_pinned_python() {
  local p="" c
  for c in "${HOME}"/.estate-tools/python@3.14/*/bin/python3; do
    [ ! -x "$c" ] || p="$c"
  done
  if [ -n "$p" ]; then
    printf '%s\n' "$p"
  else
    command -v python3
  fi
}

fake_wheel_dir() {
  mkdir -p "$1"
  "$(fake_pinned_python)" -I - "$1" <<'PY'
import sys, zipfile
dest = sys.argv[1]
name = "yamllint-1.38.0-py3-none-any.whl"
dist = "yamllint-1.38.0.dist-info"
files = {
    "yamllint/__init__.py": "",
    "yamllint/__main__.py": (
        "import os, sys\n"
        "if sys.argv[1:] == ['--version']:\n"
        "    print('yamllint 1.38.0')\n"
        "    sys.exit(0)\n"
        "print('PINNED-YAMLLINT')\n"
        "sys.exit(int(os.environ.get('FAKE_YAMLLINT_RC', '0')))\n"
    ),
    dist + "/METADATA": "Metadata-Version: 2.1\nName: yamllint\nVersion: 1.38.0\n",
    dist + "/WHEEL": "Wheel-Version: 1.0\nGenerator: fixture\nRoot-Is-Purelib: true\nTag: py3-none-any\n",
    dist + "/RECORD": "",
}
with zipfile.ZipFile(dest + "/" + name, "w") as z:
    for path, body in files.items():
        z.writestr(path, body)
PY
}

fake_lock() {
  local file="$1" dir="$2" hash="${3:-}"
  [ -n "$hash" ] || hash="$(sha256_of "${dir}/yamllint-1.38.0-py3-none-any.whl")"
  printf 'yamllint==1.38.0 \\\n    --hash=sha256:%s\n' "$hash" > "$file"
}
