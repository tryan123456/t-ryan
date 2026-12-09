#!/bin/bash
# Install the macOS CLI tools and zsh plugins in binaries/ with no network access.
#
# Every archive is the unmodified upstream release file. This script checks
# each one against macos-tools.sha256, then copies the executables into
# ~/.local/bin and the zsh plugins into ~/.local/share/zsh-plugins.
# Nothing is downloaded and nothing outside your home directory is touched.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BIN="$HOME/.local/bin"
SHARE="$HOME/.local/share"

if [ "$(uname -s)-$(uname -m)" != "Darwin-arm64" ]; then
  echo "these files are for macOS on Apple Silicon (arm64); this machine is $(uname -s) $(uname -m)" >&2
  exit 1
fi

echo "== verifying sha256"
(cd "$HERE" && shasum -a 256 -c macos-tools.sha256)

mkdir -p "$BIN" "$SHARE/zsh-plugins"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# from_tar <archive> <path inside archive> <command name>
# A tool whose archive is not here (a partial tag such as zsh-plugins) is skipped.
from_tar() {
  [ -f "$HERE/$1" ] || return 0
  tar -xf "$HERE/$1" -C "$TMP" "$2"
  install -m 755 "$TMP/$2" "$BIN/$3"
  echo "  $3"
}

echo "== installing to $BIN"
from_tar ripgrep/16.0.0/ripgrep-16.0.0-aarch64-apple-darwin.tar.gz  ripgrep-16.0.0-aarch64-apple-darwin/rg   rg
from_tar fd/10.5.2/fd-v10.5.2-aarch64-apple-darwin.tar.gz           fd-v10.5.2-aarch64-apple-darwin/fd       fd
from_tar fzf/0.75.0/fzf-0.75.0-darwin_arm64.tar.gz                  fzf                                      fzf
from_tar bat/0.26.1/bat-v0.26.1-aarch64-apple-darwin.tar.gz         bat-v0.26.1-aarch64-apple-darwin/bat     bat
from_tar lsd/1.2.0/lsd-v1.2.0-aarch64-apple-darwin.tar.gz           lsd-v1.2.0-aarch64-apple-darwin/lsd      lsd
from_tar zoxide/0.10.0/zoxide-0.10.0-aarch64-apple-darwin.tar.gz    zoxide                                   zoxide
from_tar delta/0.22.0/delta-0.22.0-aarch64-apple-darwin.tar.gz      delta-0.22.0-aarch64-apple-darwin/delta  delta
from_tar yq/4.54.3/yq_darwin_arm64.tar.gz                           ./yq_darwin_arm64                        yq
from_tar xh/0.26.3/xh-v0.26.3-aarch64-apple-darwin.tar.gz           xh-v0.26.3-aarch64-apple-darwin/xh       xh
from_tar difftastic/0.72.0/difft-0.72.0-aarch64-apple-darwin.tar.gz difft                                    difft
from_tar hyperfine/2.0.0/hyperfine-v2.0.0-aarch64-apple-darwin.tar.gz hyperfine-v2.0.0-aarch64-apple-darwin/hyperfine hyperfine
from_tar dust/1.2.8/dust-v1.2.8-aarch64-apple-darwin.tar.gz         dust-v1.2.8-aarch64-apple-darwin/dust    dust
from_tar bottom/0.15.0/bottom_aarch64-apple-darwin.tar.gz           btm                                      btm
from_tar watchexec/2.8.0/watchexec-2.8.0-aarch64-apple-darwin.tar.xz watchexec-2.8.0-aarch64-apple-darwin/watchexec watchexec
from_tar just/1.59.0/just-1.59.0-aarch64-apple-darwin.tar.gz        just                                     just
from_tar starship/1.27.0/starship-aarch64-apple-darwin.tar.gz       starship                                 starship
from_tar glow/3.0.0/glow_3.0.0_Darwin_arm64.tar.gz                  glow_3.0.0_Darwin_arm64/glow             glow
from_tar k9s/0.51.0/k9s_Darwin_arm64.tar.gz                         k9s                                      k9s
from_tar lazydocker/0.25.2/lazydocker_0.25.2_Darwin_arm64.tar.gz    lazydocker                               lazydocker

# jq and direnv are published as bare executables, not archives.
if [ -f "$HERE/jq/1.8.2/jq-macos-arm64" ]; then
  install -m 755 "$HERE/jq/1.8.2/jq-macos-arm64" "$BIN/jq" && echo "  jq"
fi
if [ -f "$HERE/direnv/2.38.2/direnv.darwin-arm64" ]; then
  install -m 755 "$HERE/direnv/2.38.2/direnv.darwin-arm64" "$BIN/direnv" && echo "  direnv"
fi

# yazi ships two executables in a zip.
if [ -f "$HERE/yazi/26.9.1/yazi-aarch64-apple-darwin.zip" ]; then
  unzip -q -o "$HERE/yazi/26.9.1/yazi-aarch64-apple-darwin.zip" -d "$TMP"
  install -m 755 "$TMP/yazi-aarch64-apple-darwin/yazi" "$BIN/yazi" && echo "  yazi"
  install -m 755 "$TMP/yazi-aarch64-apple-darwin/ya" "$BIN/ya" && echo "  ya"
fi

# neovim needs its lib/ and share/ next to bin/, so it keeps its own folder.
if [ -f "$HERE/neovim/0.12.6/nvim-macos-arm64.tar.gz" ]; then
  rm -rf "$SHARE/nvim-macos-arm64"
  tar -xzf "$HERE/neovim/0.12.6/nvim-macos-arm64.tar.gz" -C "$SHARE"
  ln -sf "$SHARE/nvim-macos-arm64/bin/nvim" "$BIN/nvim" && echo "  nvim"
fi

echo "== installing zsh plugins to $SHARE/zsh-plugins"
for archive in \
  zsh-autosuggestions/0.7.1/zsh-autosuggestions-0.7.1.tar.gz \
  zsh-syntax-highlighting/0.8.0/zsh-syntax-highlighting-0.8.0.tar.gz \
  zsh-completions/0.36.0/zsh-completions-0.36.0.tar.gz \
  fzf-tab/1.3.0/fzf-tab-1.3.0.tar.gz \
  zsh-history-substring-search/1.1.0/zsh-history-substring-search-1.1.0.tar.gz
do
  [ -f "$HERE/$archive" ] || continue
  name="${archive%%/*}"
  rm -rf "$SHARE/zsh-plugins/$name"
  mkdir -p "$SHARE/zsh-plugins/$name"
  tar -xzf "$HERE/$archive" -C "$SHARE/zsh-plugins/$name" --strip-components 1
  echo "  $name"
done

echo
echo "done. nothing was downloaded."
echo "next: add the zsh settings once (see binaries/README.md):"
echo "  cat \"$HERE/macos-tools.zshrc\" >> ~/.zshrc && exec zsh"
