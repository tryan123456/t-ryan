#!/bin/bash
# Install lazygit with no network access.
#
# lazygit ships no install script: upstream's Ubuntu instructions are just
# "download the release tarball, extract the binary, put it on PATH". This does
# the same from artifacts/, after checking the tarball against the sha256
# upstream published (copied into manifest.txt).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ARTIFACTS="$HERE/artifacts"
MANIFEST="$HERE/manifest.txt"

TARGET=""
PREFIX="$HOME/.local"
LIST=no

usage() {
  cat <<'USAGE'
usage: install-offline.sh [options]

Installs lazygit from the tarball in artifacts/. Nothing is downloaded.

options:
  --prefix <dir>   install to <dir>/bin (default: ~/.local).
                   For a system-wide install: sudo ./install-offline.sh --prefix /usr/local
  --target <t>     override platform detection: linux-x86_64, linux-arm64
  --list           show which artifacts are present and verified
  -h, --help       this message
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --prefix) PREFIX="${2:?--prefix needs a value}"; shift ;;
    --prefix=*) PREFIX="${1#*=}" ;;
    --target) TARGET="${2:?--target needs a value}"; shift ;;
    --target=*) TARGET="${1#*=}" ;;
    --list) LIST=yes ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

detect_target() {
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64|Linux-amd64) echo linux-x86_64 ;;
    Linux-aarch64|Linux-arm64) echo linux-arm64 ;;
    *) return 1 ;;
  esac
}

HOST_TARGET="$(detect_target || true)"

if [ -z "$TARGET" ] && [ "$LIST" = no ]; then
  if [ -z "$HOST_TARGET" ]; then
    echo "unsupported host: $(uname -s) $(uname -m) — this bundle only carries linux builds" >&2
    exit 1
  fi
  TARGET="$HOST_TARGET"
fi

# Installing another platform's binary would succeed and then fail to execute,
# so refuse it here. --target is for inspecting a bundle (--list).
if [ "$LIST" = no ] && [ "$TARGET" != "$HOST_TARGET" ]; then
  echo "refusing to install $TARGET on a ${HOST_TARGET:-$(uname -s)-$(uname -m)} host" >&2
  echo "run this on the target machine, or use --list to inspect the bundle" >&2
  exit 1
fi

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

# field <n> -> column n of lazygit's row for $TARGET
field() {
  awk -v t="$TARGET" -v n="$1" \
    '$1 == "lazygit" && $2 == t { print $(n); found = 1 } END { exit !found }' "$MANIFEST"
}

# Only the resolved path goes to stdout; progress and errors go to stderr.
verify() {
  local file sha path got
  file="$(field 4)" || { echo "the bundle does not carry lazygit for $TARGET" >&2; return 1; }
  sha="$(field 5)"
  path="$ARTIFACTS/$file"
  if [ ! -f "$path" ]; then
    echo "missing artifact: $path" >&2
    return 1
  fi
  printf 'verifying %s ... ' "$file" >&2
  got="$(sha256_of "$path")"
  if [ "$got" != "$sha" ]; then
    printf 'FAILED\n' >&2
    echo "  expected $sha" >&2
    echo "  got      $got" >&2
    return 1
  fi
  printf 'ok\n' >&2
  printf '%s' "$path"
}

if [ "$LIST" = yes ]; then
  for t in linux-x86_64 linux-arm64; do
    TARGET="$t"
    if field 1 >/dev/null 2>&1; then
      printf '  %-13s %-8s ' "$t" "$(field 3)"
      if verify >/dev/null 2>&1; then echo "verified"; else echo "PROBLEM"; fi
    else
      printf '  %-13s %s\n' "$t" "not in bundle"
    fi
  done
  exit 0
fi

tarball="$(verify)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
tar -xzf "$tarball" -C "$TMP" lazygit

# install(1) writes to a temp file and renames, so rerunning over a running
# lazygit is safe.
echo "installing lazygit $(field 3) ($TARGET) to $PREFIX/bin"
install -D -m 755 "$TMP/lazygit" "$PREFIX/bin/lazygit"
"$PREFIX/bin/lazygit" --version

echo
echo "done — installed offline, nothing was downloaded"

command -v git >/dev/null 2>&1 || echo "warning: git is not installed; lazygit needs it at runtime" >&2

case ":$PATH:" in
  *":$PREFIX/bin:"*) ;;
  *)
    echo
    echo "$PREFIX/bin is not on PATH. Add it, e.g.:"
    echo "  echo 'export PATH=\"$PREFIX/bin:\$PATH\"' >> ~/.bashrc && exec bash"
    ;;
esac
