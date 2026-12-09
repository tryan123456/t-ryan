#!/bin/bash
# Install herdr with no network access — the offline equivalent of
#
#   curl -fsSL https://herdr.dev/install.sh | sh
#
# Upstream's install.sh runs verbatim from the version folder. It hardcodes
# https://herdr.dev/latest.json and the GitHub download URLs it finds there, so
# instead of a mirror, a curl shim on PATH answers exactly those URLs from the
# version folder and refuses every other one. latest.json is upstream's own,
# so upstream's sha256 check runs unchanged: a damaged or substituted binary is
# rejected exactly as it would be online. If a future install.sh reaches for
# any other URL, the install fails instead of quietly going online.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
  cat <<'USAGE'
usage: install-offline.sh [--list] [--version X.Y.Z]

Installs herdr from a version folder in this bundle. Nothing is downloaded.

  (no option)      install the newest version folder's herdr into
                   $HERDR_INSTALL_DIR (default ~/.local/bin), like upstream
  --version X.Y.Z  use that version folder instead of the newest
  --list           check every version folder's binaries against its sha256
  -h, --help       this message
USAGE
}

MODE=install
DIR=
while [ $# -gt 0 ]; do
  case "$1" in
    --list) MODE=list ;;
    --version) [ $# -ge 2 ] || { usage >&2; exit 2; }; DIR="$HERE/$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# verify <dir> <target>: prints the binary's path if it matches latest.json.
verify() {
  local dir="$1" target="$2" version url name want path got
  version="$(version_of "$dir/latest.json")"
  url="$(field "$dir/latest.json" assets "$target")"
  want="$(field "$dir/latest.json" sha256 "$target" | tr 'A-F' 'a-f')"
  [ -n "$url" ] && [ -n "$want" ] || { echo "no $target build in $dir/latest.json" >&2; return 1; }
  name="${url##*/}"
  path="$dir/$name"
  [ -f "$path" ] || { echo "missing: $path (run fetch.sh $target on a machine with network)" >&2; return 1; }
  got="$(sha256_of "$path")"
  if [ "$got" != "$want" ]; then
    echo "checksum mismatch: $path" >&2
    echo "  expected $want" >&2
    echo "  got      $got" >&2
    return 1
  fi
  printf '%s' "$path"
}

if [ "$MODE" = list ]; then
  found=no
  for dir in $(ls -d "$HERE"/[0-9]*/ 2>/dev/null | sed 's|/$||' | sort -V); do
    found=yes
    echo "herdr $(version_of "$dir/latest.json")"
    for target in $TARGETS; do
      printf '  %-14s ' "$target"
      if verify "$dir" "$target" >/dev/null 2>&1; then echo verified; else echo missing; fi
    done
  done
  [ "$found" = yes ] || echo "no version folders; run fetch.sh on a machine with network"
  exit 0
fi

[ -n "$DIR" ] || DIR="$(latest_dir)"
[ -n "$DIR" ] && [ -f "$DIR/install.sh" ] && [ -f "$DIR/latest.json" ] ||
  { echo "no usable version folder${DIR:+: $DIR}" >&2; exit 1; }
VERSION="$(version_of "$DIR/latest.json")"

# Same detection as install.sh, so the pre-check looks at the binary it will ask for.
case "$(uname -s)" in Linux) os=linux ;; Darwin) os=macos ;; *) echo "unsupported OS: $(uname -s)" >&2; exit 1 ;; esac
case "$(uname -m)" in x86_64|amd64) arch=x86_64 ;; aarch64|arm64) arch=aarch64 ;; *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; esac
TARGET="$os-$arch"

printf 'verifying herdr %s %s ... ' "$VERSION" "$TARGET"
verify "$DIR" "$TARGET" >/dev/null
echo ok

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/bin"
cat > "$TMP/bin/curl" <<'SHIM'
#!/bin/sh
# Answers install.sh's two downloads from the version folder; refuses the rest.
url= out=
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift ;;
    *://*) url="$1" ;;
  esac
  shift
done
case "$url" in
  "$HERDR_OFFLINE_MANIFEST_URL") src="$HERDR_OFFLINE_DIR/latest.json" ;;
  "$HERDR_OFFLINE_ASSET_PREFIX"*/*) src= ;;
  "$HERDR_OFFLINE_ASSET_PREFIX"?*) src="$HERDR_OFFLINE_DIR/${url#"$HERDR_OFFLINE_ASSET_PREFIX"}" ;;
  *) src= ;;
esac
if [ -z "$src" ] || [ ! -f "$src" ]; then
  echo "install-offline: blocked a network fetch: $url" >&2
  echo "$url" >> "$HERDR_OFFLINE_BLOCKED"
  exit 7
fi
if [ -n "$out" ]; then cp "$src" "$out"; else cat "$src"; fi
SHIM
chmod +x "$TMP/bin/curl"

PATH="$TMP/bin:$PATH" \
HERDR_OFFLINE_DIR="$DIR" \
HERDR_OFFLINE_MANIFEST_URL="$MANIFEST_URL" \
HERDR_OFFLINE_ASSET_PREFIX="$ASSET_BASE/v$VERSION/" \
HERDR_OFFLINE_BLOCKED="$TMP/blocked" \
  sh "$DIR/install.sh"

if [ -s "$TMP/blocked" ]; then
  echo "install-offline: install.sh tried to reach the network; the vendored script needs re-checking" >&2
  exit 1
fi

bin="${HERDR_INSTALL_DIR:-$HOME/.local/bin}/herdr"
[ -x "$bin" ] || { echo "install-offline: $bin is not there after install; see the output above" >&2; exit 1; }
echo "done — herdr $VERSION installed offline to $bin, nothing was downloaded"
