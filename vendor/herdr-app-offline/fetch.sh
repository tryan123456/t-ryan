#!/bin/bash
# Run on a machine WITH network: downloads the tarballs listed in releases/*/latest.json
# into artifacts/ and checks each against the sha256 upstream published there.
#
#   ./fetch.sh                  every target the sh installer supports
#   ./fetch.sh linux-x86_64     only the targets named
#
# Already-downloaded files that still match are skipped, so rerunning is cheap.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

targets="${*:-$TARGETS}"
for target in $targets; do
  case " $TARGETS " in *" $target "*) ;; *) echo "unknown target: $target (one of: $TARGETS)" >&2; exit 2 ;; esac
  for product in app core; do
    url="$(entry "$product" "$target" url)"
    want="$(entry "$product" "$target" sha256)"
    [ -n "$url" ] && [ -n "$want" ] || { echo "no $product build for $target in releases/$product/latest.json" >&2; exit 1; }
    path="$(local_path "$url")"
    if [ -f "$path" ] && [ "$(sha256_of "$path")" = "$want" ]; then
      echo "have     $product $target"
      continue
    fi
    echo "fetching $product $target"
    mkdir -p "$(dirname "$path")"
    curl -fL --retry 3 --progress-bar "$url" -o "$path.part"
    got="$(sha256_of "$path.part")"
    if [ "$got" != "$want" ]; then
      rm -f "$path.part"
      echo "checksum mismatch for $url" >&2
      echo "  expected $want" >&2
      echo "  got      $got" >&2
      exit 1
    fi
    mv "$path.part" "$path"
  done
done
echo "artifacts/ is complete for: $targets"
