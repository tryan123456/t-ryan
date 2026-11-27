#!/bin/bash
# Install the Herdr app (and herdr-core) with no network access — the offline
# equivalent of
#
#   curl -fsSL https://releases.herdr.dev/app/install.sh | sh
#
# Both upstream installers in releases/ run verbatim. They read their release
# server from HERDR_RELEASES_URL, so this points that at a file:// mirror built
# in a temp dir. The mirror's latest.json files differ from upstream's in one
# way only: each "url" is rewritten to the local tarball. Every sha256 is left
# as upstream published it, so a damaged or substituted tarball is rejected by
# upstream's own check exactly as it would be online.
#
# A curl shim on PATH refuses any URL that is not file://, so if a future
# upstream script reaches for the network, the install fails instead of
# quietly going online.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
  cat <<'USAGE'
usage: install-offline.sh [--core | --list]

Installs Herdr from the tarballs in artifacts/. Nothing is downloaded.

  (no option)  install the app; install herdr-core too if there is none yet.
               Same behavior as the online installer.
  --core       install or update only herdr-core (offline form of
               curl -fsSL https://releases.herdr.dev/core/install.sh | sh).
               Online, the app keeps the core current; offline, use this.
  --list       check which artifacts are present and match their sha256
  -h, --help   this message
USAGE
}

MODE=app
case "${1:-}" in
  "") ;;
  --core) MODE=core ;;
  --list) MODE=list ;;
  -h|--help) usage; exit 0 ;;
  *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

# Only the resolved path goes to stdout; progress and errors go to stderr.
verify() {
  local product="$1" target="$2" url want path got
  url="$(entry "$product" "$target" url)"
  want="$(entry "$product" "$target" sha256)"
  [ -n "$url" ] && [ -n "$want" ] || { echo "no $product build for $target" >&2; return 1; }
  path="$(local_path "$url")"
  [ -f "$path" ] || { echo "missing artifact: $path (run fetch.sh $target on a machine with network)" >&2; return 1; }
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
  echo "app $(version_of app), core $(version_of core)"
  for target in $TARGETS; do
    for product in app core; do
      printf '  %-14s %-5s ' "$target" "$product"
      if verify "$product" "$target" >/dev/null 2>&1; then echo verified; else echo missing; fi
    done
  done
  exit 0
fi

TARGET="$(detect_target)" || {
  echo "no Herdr build for $(uname -s) $(uname -m)" >&2
  exit 1
}
command -v curl >/dev/null 2>&1 || { echo "needs curl (the upstream installers use it to read file:// URLs)" >&2; exit 1; }

products=core
[ "$MODE" = app ] && products="app core"
for product in $products; do
  printf 'verifying %s %s ... ' "$product" "$TARGET"
  verify "$product" "$TARGET" >/dev/null
  echo ok
done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
case "$TMP" in
  *[!A-Za-z0-9/._-]*) echo "temp dir path is not URL-safe: $TMP (set TMPDIR to a plain path)" >&2; exit 1 ;;
esac

# The core installer checks the Developer ID signature only when it is talking
# to the official server, so pointing it at the mirror turns that check off.
# Run the same check here. The requirement is read out of the vendored script
# rather than copied, so the two cannot drift apart.
if [ "$TARGET" = macos-aarch64 ]; then
  req="$(sed -n "s|.*codesign --verify --strict -R '\([^']*\)'.*|\1|p" "$RELEASES/core/install.sh")"
  [ -n "$req" ] || { echo "cannot find the signature requirement in releases/core/install.sh — re-check the vendored script" >&2; exit 1; }
  mkdir "$TMP/sig"
  tar -xzf "$(verify core "$TARGET")" -C "$TMP/sig"
  printf 'verifying herdr-core signature ... '
  /usr/bin/codesign --verify --strict -R "$req" "$TMP/sig/Herdr Core.app"
  echo ok
fi

# A file:// mirror laid out like releases.herdr.dev. The tarballs are reached
# through a symlink so their URLs are URL-safe whatever this bundle's path is,
# and sit outside the mirror root so upstream does not tack its ?src= download
# counter onto them.
ln -s "$ARTIFACTS" "$TMP/artifacts"
for product in app core; do
  mkdir -p "$TMP/mirror/$product"
  cp "$RELEASES/$product/install.sh" "$TMP/mirror/$product/install.sh"
  sed "s|\"$UPSTREAM/|\"file://$TMP/artifacts/|g" "$RELEASES/$product/latest.json" > "$TMP/mirror/$product/latest.json"
  if grep -qE 'https?://' "$TMP/mirror/$product/latest.json"; then
    echo "a remote URL survived in the $product manifest:" >&2
    grep -nE 'https?://' "$TMP/mirror/$product/latest.json" >&2
    exit 1
  fi
done

mkdir "$TMP/bin"
cat > "$TMP/bin/curl" <<SHIM
#!/bin/sh
for arg in "\$@"; do
  case "\$arg" in
    file://*) ;;
    *://*) echo "install-offline: blocked a network fetch: \$arg" >&2
           echo "\$arg" >> "$TMP/blocked"
           exit 7 ;;
  esac
done
exec "$(command -v curl)" "\$@"
SHIM
chmod +x "$TMP/bin/curl"

bin="$HOME/.local/bin"
had_core=no
if [ -e "$bin/herdr-core" ] || command -v herdr-core >/dev/null 2>&1; then had_core=yes; fi

if [ "$MODE" = app ]; then
  PATH="$TMP/bin:$PATH" HERDR_RELEASES_URL="file://$TMP/mirror" sh "$TMP/mirror/app/install.sh"
else
  PATH="$TMP/bin:$PATH" HERDR_RELEASES_URL="file://$TMP/mirror" HC_INSTALL_DIR="$bin" sh "$TMP/mirror/core/install.sh"
fi

if [ -s "$TMP/blocked" ]; then
  echo "install-offline: the upstream installer tried to reach the network; the vendored scripts need re-checking" >&2
  exit 1
fi

# The app installer swallows a failed core install ("Herdr will offer it when
# it opens"). Offline nothing can be offered later, so treat it as a failure.
if [ "$MODE" = app ] && [ "$had_core" = no ] && [ ! -x "$bin/herdr-core" ]; then
  echo "install-offline: herdr-core did not install; see the output above" >&2
  exit 1
fi

echo
echo "done — installed offline, nothing was downloaded"
if [ "$MODE" = app ] && [ "$had_core" = yes ]; then
  echo "an existing herdr-core was left alone; ./install-offline.sh --core updates it to $(version_of core)"
fi
