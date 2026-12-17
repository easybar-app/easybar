#!/usr/bin/env bash
# Test cleanup safeguards and behavior.
set -Eeuo pipefail

trap 'echo "$(basename "${BASH_SOURCE[0]}") failed at line ${LINENO}: ${BASH_COMMAND}" >&2' ERR

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

# Assert that invalid input is rejected.
assert_rejected() {
  local dist_dir="$1"
  local expected="$2"
  local error_file="$tmp_dir/error"

  if make -s -C "$repo_root" clean-dist DIST_DIR="$dist_dir" >/dev/null 2>"$error_file"; then
    echo "Expected unsafe distribution path to be rejected: $dist_dir" >&2
    exit 1
  fi
  grep -F "$expected" "$error_file" >/dev/null
}

assert_rejected . "must not be the project root"
assert_rejected / "must not be the filesystem root"
assert_rejected "$(dirname -- "$repo_root")" "must not be the project root"
assert_rejected .git "must not be inside Git metadata"
assert_rejected Sources "contains tracked project files"
assert_rejected Makefile "contains tracked project files"

symlink_target="$tmp_dir/symlink-target"
symlink_path="$repo_root/.test-clean-symlink.$$"
mkdir -p "$symlink_target"
touch "$symlink_target/preserved"
ln -s "$symlink_target" "$symlink_path"
assert_rejected "$symlink_path" "must not be a symbolic link"
rm -f "$symlink_path"
if [ ! -f "$symlink_target/preserved" ]; then
  echo "Rejected distribution symlink modified its target" >&2
  exit 1
fi

safe_dist="$tmp_dir/dist"
mkdir -p "$safe_dist/subdirectory"
touch "$safe_dist/subdirectory/file"
make -s -C "$repo_root" clean-dist DIST_DIR="$safe_dist"
if [ -e "$safe_dist" ]; then
  echo "Safe distribution directory was not removed: $safe_dist" >&2
  exit 1
fi

# An unavailable Git index must never be interpreted as an empty directory.
probe="$(mktemp -d "$repo_root/.test-clean-git.XXXXXX")"
trap 'rm -rf "$tmp_dir" "$probe"' EXIT
touch "$probe/preserved"
GIT_DIR="$tmp_dir/missing-repository" assert_rejected "$probe" "could not be checked"
[ -f "$probe/preserved" ]
