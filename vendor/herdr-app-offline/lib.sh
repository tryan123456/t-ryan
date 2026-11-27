# Sourced by fetch.sh and install-offline.sh so both agree on where an
# artifact lives. Not meant to be run on its own.

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
RELEASES="$HERE/releases"
ARTIFACTS="$HERE/artifacts"
UPSTREAM=https://releases.herdr.dev

# The targets the sh installer can install. The core also ships macos-x86_64,
# but the app installer refuses Intel Macs before it gets that far.
TARGETS="linux-x86_64 linux-aarch64 macos-aarch64"

# entry <app|core> <target> <url|sha256> -> that field of the target's row in
# releases/<product>/latest.json. Parsed the way upstream parses it (no jq), so
# anything upstream can read, this can read.
entry() {
  tr -d '\n ' < "$RELEASES/$1/latest.json" |
    sed -n "s/.*\"$2\":{\([^}]*\)}.*/\1/p" |
    sed -n "s/.*\"$3\":\"\([^\"]*\)\".*/\1/p"
}

version_of() {
  tr -d '\n ' < "$RELEASES/$1/latest.json" | sed -n 's/^{"version":"\([^"]*\)".*/\1/p'
}

# https://releases.herdr.dev/app/0.1.18/x.tar.gz -> $ARTIFACTS/app/0.1.18/x.tar.gz
local_path() {
  case "$1" in
    "$UPSTREAM"/*) printf '%s/%s' "$ARTIFACTS" "${1#"$UPSTREAM"/}" ;;
    *) echo "unexpected artifact url (not on $UPSTREAM): $1" >&2; return 1 ;;
  esac
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

# Mirrors the detection in releases/app/install.sh, Rosetta case included.
detect_target() {
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) echo macos-aarch64 ;;
    Darwin-x86_64)
      if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ] ||
         [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then
        echo macos-aarch64
      else
        return 1
      fi
      ;;
    Linux-x86_64|Linux-amd64) echo linux-x86_64 ;;
    Linux-aarch64|Linux-arm64) echo linux-aarch64 ;;
    *) return 1 ;;
  esac
}
