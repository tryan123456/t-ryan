#!/bin/bash
# Run on a machine WITH network: pulls the latest herdr release into a folder
# named after its version (e.g. 0.9.5/), next to the older ones.
#
#   ./fetch.sh                  every target install.sh supports
#   ./fetch.sh linux-x86_64     only the targets named
#
# Each version folder holds upstream's install.sh and latest.json verbatim plus
# one binary per target, each checked against the sha256 in that latest.json.
# Binaries already present that still match are skipped, so rerunning is cheap.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

targets="${*:-$TARGETS}"
for target in $targets; do
  case " $TARGETS " in *" $target "*) ;; *) echo "unknown target: $target (one of: $TARGETS)" >&2; exit 2 ;; esac
done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL --retry 3 "$INSTALL_URL" -o "$TMP/install.sh"
curl -fsSL --retry 3 "$MANIFEST_URL" -o "$TMP/latest.json"

version="$(version_of "$TMP/latest.json")"
case "$version" in
  [0-9]*) ;;
  *) echo "cannot read a version from $MANIFEST_URL" >&2; exit 1 ;;
esac
case "$version" in *[!0-9A-Za-z.+-]*) echo "unexpected version string: $version" >&2; exit 1 ;; esac

# install-offline.sh serves the manifest and the binaries by URL, so both
# URLs install.sh uses must still be the ones it knows how to answer.
grep -qF "MANIFEST_URL=\"$MANIFEST_URL\"" "$TMP/install.sh" ||
  { echo "install.sh no longer reads $MANIFEST_URL — install-offline.sh needs updating" >&2; exit 1; }

dir="$HERE/$version"
mkdir -p "$dir"
mv "$TMP/install.sh" "$TMP/latest.json" "$dir/"
echo "herdr $version -> $dir"

for target in $targets; do
  url="$(field "$dir/latest.json" assets "$target")"
  want="$(field "$dir/latest.json" sha256 "$target" | tr 'A-F' 'a-f')"
  [ -n "$url" ] && [ ${#want} -eq 64 ] || { echo "no $target build in latest.json" >&2; exit 1; }
  name="${url#"$ASSET_BASE/v$version/"}"
  case "$name" in
    "$url"|*/*) echo "unexpected asset url (not under $ASSET_BASE/v$version/): $url" >&2; exit 1 ;;
  esac
  path="$dir/$name"
  if [ -f "$path" ] && [ "$(sha256_of "$path")" = "$want" ]; then
    echo "have     $name"
    continue
  fi
  echo "fetching $name"
  curl -fL --retry 3 --progress-bar "$url" -o "$path.part"
  got="$(sha256_of "$path.part")"
  if [ "$got" != "$want" ]; then
    rm -f "$path.part"
    echo "checksum mismatch for $url" >&2
    echo "  expected $want" >&2
    echo "  got      $got" >&2
    exit 1
  fi
  chmod +x "$path.part"
  mv "$path.part" "$path"
done
echo "$version/ is complete for: $targets"
