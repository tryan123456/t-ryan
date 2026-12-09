# Sourced by fetch.sh and install-offline.sh so both agree on where things
# live. Not meant to be run on its own.

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
INSTALL_URL=https://herdr.dev/install.sh
MANIFEST_URL=https://herdr.dev/latest.json
ASSET_BASE=https://github.com/herdrdev/herdr/releases/download

# The targets install.sh can install. Upstream also ships windows-x86_64, but
# that is a zip for the PowerShell installer, not for this one.
TARGETS="linux-x86_64 linux-aarch64 macos-x86_64 macos-aarch64"

# field <manifest> <assets|sha256> <target> -> that target's value, parsed with
# the same awk install.sh uses, so anything upstream can read, this can read.
field() {
  awk -v section="\"$2\"" -v target="\"$3\"" '
    $0 ~ "^[[:space:]]*" section "[[:space:]]*:" { inside = 1; next }
    inside && /^[[:space:]]*}/ { exit }
    inside && index($0, target) {
      sub(/^.*:[[:space:]]*"/, ""); sub(/".*$/, ""); print; exit
    }
  ' "$1"
}

version_of() {
  awk -F '"' '/^[[:space:]]*"version"[[:space:]]*:/ { print $4; exit }' "$1"
}

# Newest version folder in this bundle, e.g. /…/herdr-offline/0.9.5
latest_dir() {
  ls -d "$HERE"/[0-9]*/ 2>/dev/null | sed 's|/$||' | sort -V | tail -1
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}
