#!/bin/bash
# Install the Estro layout and its eight mods with no network access.
#
# Upstream installs Estro by having a Herdr agent read
# https://github.com/munza/herdr-mods/tree/main/estro, copy each mod from GitHub,
# and build Branch PR's and Branch Issue's Go helpers with `go build`. This does
# the same from upstream/ (a snapshot of that repo) and artifacts/ (the helpers,
# already built), so it needs neither GitHub nor Go.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

APP_HOME="${HERDR_APP_HOME:-$HOME/.config/herdr-app}"
LIST=no

usage() {
  cat <<'USAGE'
usage: install-offline.sh [options]

Installs the Estro layout and the mods it uses into Herdr's config folder,
then checks each mod and switches to the layout. Nothing is downloaded.

options:
  --app-home <dir>  Herdr's config folder (default: $HERDR_APP_HOME, else ~/.config/herdr-app)
  --list            verify the helpers and show what would be installed; change nothing
  -h, --help        this message
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --app-home) APP_HOME="${2:?--app-home needs a value}"; shift ;;
    --app-home=*) APP_HOME="${1#*=}" ;;
    --list) LIST=yes ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

fail() { echo "error: $*" >&2; exit 1; }

[ -f "$UPSTREAM/REVISION" ] || fail "upstream/ is missing; this bundle is incomplete"

# expected_sha <target> <helper> -> sha256 from manifest.txt
expected_sha() {
  awk -v t="$1" -v b="$2" '!/^#/ && $1 == t && $2 == b { print $3 }' "$MANIFEST"
}

# verify <target> -> 0 if every helper for target is present and matches.
verify() {
  local ok=0 mod bin path want got
  for mod in $MODS; do
    bin="$(helper_of "$mod")"
    [ -n "$bin" ] || continue
    path="$ARTIFACTS/$1/$bin"
    want="$(expected_sha "$1" "$bin")"
    if [ -z "$want" ]; then
      echo "  $1/$bin: not in manifest.txt"; ok=1
    elif [ ! -f "$path" ]; then
      echo "  $1/$bin: missing"; ok=1
    elif got="$(sha256_of "$path")" && [ "$got" != "$want" ]; then
      echo "  $1/$bin: sha256 mismatch (expected $want, got $got)"; ok=1
    else
      echo "  $1/$bin: ok"
    fi
  done
  return $ok
}

# plan <mod> -> new | update | a reason it can't be installed
plan() {
  local target="$APP_HOME/mods/$1" have want
  if [ -L "$target" ]; then
    echo "conflict: $target is a symlink"
  elif [ ! -e "$target" ]; then
    echo new
  elif [ ! -f "$target/mod.json" ]; then
    echo "conflict: $target exists but has no mod.json"
  else
    have="$(json_top "$target/mod.json" title)"
    want="$(json_top "$UPSTREAM/$1/mods/$1/mod.json" title)"
    if [ "$have" = "$want" ]; then
      echo update
    else
      echo "conflict: $target is a different mod ($have, not $want)"
    fi
  fi
}

version_of() { json_top "$1/mod.json" version | tr -d '"'; }

HOST_TARGET="$(detect_target || true)"

if [ "$LIST" = yes ]; then
  echo "snapshot: $REPO_URL @ $(cat "$UPSTREAM/REVISION")"
  echo "helpers:"
  for t in $TARGETS; do verify "$t" || true; done
  echo "host: ${HOST_TARGET:-unsupported ($(uname -s) $(uname -m))}"
  echo "install into: $APP_HOME"
  for mod in $MODS; do
    printf '  %-15s %-7s %s\n' "$mod" "$(version_of "$UPSTREAM/$mod/mods/$mod")" "$(plan "$mod")"
  done
  if [ -e "$APP_HOME/layouts/estro.json" ]; then
    echo "  layout estro: already there, left alone"
  else
    echo "  layout estro: new"
  fi
  exit 0
fi

[ -n "$HOST_TARGET" ] || fail "unsupported host: $(uname -s) $(uname -m) (bundle has: $TARGETS)"
# Herdr writes its config folder (and AGENTS.md in it) the first time it opens.
# Installing into a folder it hasn't made yet would race with that.
[ -d "$APP_HOME" ] || fail "$APP_HOME doesn't exist; open Herdr once first (or pass --app-home)"

echo "checking helpers for $HOST_TARGET"
verify "$HOST_TARGET" || fail "helpers in artifacts/$HOST_TARGET don't match manifest.txt"

# Check every mod before touching any, so a conflict leaves nothing half-done.
# Like upstream, never overwrite a different mod that happens to share a name.
for mod in $MODS; do
  case "$(plan "$mod")" in
    new|update) ;;
    *) fail "$(plan "$mod")" ;;
  esac
done

mkdir -p "$APP_HOME/mods" "$APP_HOME/layouts"
# Outside mods/, so Herdr never tries to load a half-built folder.
stage="$(mktemp -d "$APP_HOME/.estro-install.XXXXXX")"
trap 'rm -rf "$stage"' EXIT

for mod in $MODS; do
  target="$APP_HOME/mods/$mod"
  action="$(plan "$mod")"
  cp -R "$UPSTREAM/$mod/mods/$mod" "$stage/$mod"

  bin="$(helper_of "$mod")"
  if [ -n "$bin" ]; then
    mkdir -p "$stage/$mod/bin"
    cp "$ARTIFACTS/$HOST_TARGET/$bin" "$stage/$mod/bin/$bin"
    chmod 755 "$stage/$mod/bin/$bin"
  fi

  previous=""
  if [ "$action" = update ]; then
    previous=" (was $(version_of "$target"))"
    # A person's settings live in the installed mod.json's "settings" block,
    # which the shipped mod.json doesn't have. Carry it over.
    settings="$(json_top "$target/mod.json" settings)"
    if [ -n "$settings" ]; then
      shipped="$(cat "$stage/$mod/mod.json")"
      shipped="${shipped%\}}"
      shipped="${shipped%"${shipped##*[![:space:]]}"}"
      printf '%s,\n  "settings": %s\n}\n' "$shipped" "$settings" > "$stage/$mod/mod.json"
    fi
    mv "$target" "$stage/$mod.old"
  fi
  mv "$stage/$mod" "$target"
  echo "installed $mod $(version_of "$target")$previous"
done

if [ -e "$APP_HOME/layouts/estro.json" ]; then
  echo "layouts/estro.json already there, left alone"
else
  cp "$UPSTREAM/estro/layouts/estro.json" "$APP_HOME/layouts/estro.json"
  echo "installed layouts/estro.json"
fi

status=0
if command -v herdr-app >/dev/null 2>&1; then
  for mod in $MODS; do
    if herdr-app check "$APP_HOME/mods/$mod" >"$stage/check.log" 2>&1; then
      echo "check ok: $mod"
    else
      echo "check FAILED: $mod" >&2
      sed 's/^/  /' "$stage/check.log" >&2
      status=1
    fi
  done
  if [ "$status" = 0 ]; then
    if herdr-app do layout.switch --name estro >/dev/null 2>&1; then
      echo "switched to the estro layout"
    else
      echo "Herdr isn't running, or didn't switch. Pick Estro with ctrl-shift-l, or run:"
      echo "  herdr-app do layout.switch --name estro"
    fi
  fi
else
  echo "herdr-app isn't on PATH, so nothing was checked. Once it is, run:"
  echo "  for m in $MODS; do herdr-app check \"$APP_HOME/mods/\$m\"; done"
  echo "  herdr-app do layout.switch --name estro"
fi

# Upstream merges a mod's suggested keys only when the person agrees, because
# Herdr stops updating the default shortcuts of a keys.json that's been edited.
echo
echo "Suggested shortcuts (not added; put any you want in the \"global\" section of $APP_HOME/keys.json):"
for mod in $MODS; do
  [ -f "$UPSTREAM/$mod/keys.json" ] || continue
  sed -n 's/^ *"\([^"]*\)": *"\([^"]*\)".*/  \1  ->  \2/p' "$UPSTREAM/$mod/keys.json"
done

exit $status
