# Sourced by fetch.sh and install-offline.sh so both agree on what the bundle
# holds and where. Not meant to be run on its own.

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
UPSTREAM="$HERE/upstream"
ARTIFACTS="$HERE/artifacts"
MANIFEST="$HERE/manifest.txt"
REPO_URL=https://github.com/munza/herdr-mods

# The eight mods Estro installs, in the order estro/RECIPE.md lists them.
MODS="better-files better-changes better-sidebar better-tabs better-config better-search branch-pr branch-issue"
# Mods the layout uses that ship with Herdr itself.
SHIPPED="workspace-chrome workspace-status"
# The targets herdr-app-offline can install Herdr on.
TARGETS="linux-x86_64 linux-aarch64 macos-aarch64"

# helper_of <mod> -> the Go helper the mod runs from mods/<mod>/bin/, or nothing.
helper_of() {
  case "$1" in
    branch-pr) echo herdr-pr ;;
    branch-issue) echo herdr-linear ;;
  esac
}

# go_env <target> -> GOOS=… GOARCH=…
go_env() {
  case "$1" in
    linux-x86_64) echo GOOS=linux GOARCH=amd64 ;;
    linux-aarch64) echo GOOS=linux GOARCH=arm64 ;;
    macos-aarch64) echo GOOS=darwin GOARCH=arm64 ;;
  esac
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

# Same detection as herdr-app-offline, Rosetta case included.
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

# json_top <file> <key> -> the raw JSON text of a top-level key's value, or
# nothing. Only for the small mod.json files here; it assumes valid JSON. awk,
# because the target machine may have no jq, python or node.
json_top() {
  awk -v want="$2" '
    function strend(i,   j, c) {
      for (j = i + 1; j <= n; j++) {
        c = substr(s, j, 1)
        if (c == "\\") j++
        else if (c == "\"") return j
      }
      return n
    }
    function skipws(i) {
      while (i <= n && substr(s, i, 1) ~ /[ \t\r\n]/) i++
      return i
    }
    function valend(i,   d, c) {
      for (d = 0; i <= n; i++) {
        c = substr(s, i, 1)
        if (c == "\"") { i = strend(i); if (d == 0) return i; continue }
        if (c == "{" || c == "[") d++
        else if (c == "}" || c == "]") { if (d == 0) return i - 1; if (--d == 0) return i }
        else if (c == "," && d == 0) return i - 1
      }
      return n
    }
    { s = s $0 "\n" }
    END {
      n = length(s)
      i = index(s, "{") + 1
      while (i <= n) {
        i = skipws(i)
        if (substr(s, i, 1) != "\"") { i++; continue }
        j = strend(i)
        key = substr(s, i + 1, j - i - 1)
        v = skipws(skipws(j + 1) + 1)
        e = valend(v)
        if (key == want) {
          out = substr(s, v, e - v + 1)
          sub(/[ \t\r\n]+$/, "", out)
          print out
          exit
        }
        i = e + 1
      }
    }' "$1"
}
