#!/bin/bash
# Build the subset tags (herdr, zsh-plugins, iterm2, macos-cli, macos-apps,
# macos-tools) from a main commit.
#
# Each tag points at a parentless commit whose tree holds only that subset's
# files, at the same binaries/... paths as main, plus a macos-tools.sha256
# trimmed to those files. Rerunning moves the tags locally; pushing a moved
# tag needs `git push --force origin <tag>`, so ask the user first.
#
# usage: binaries/_maintain/make-subset-tags.sh [main commit, default HEAD]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
SRC="$(git rev-parse "${1:-HEAD}")"

CLI="ripgrep fd fzf bat lsd zoxide delta jq yq xh difftastic hyperfine dust bottom watchexec just direnv starship glow yazi neovim k9s lazydocker"
ZSH="zsh-autosuggestions zsh-syntax-highlighting zsh-completions fzf-tab zsh-history-substring-search"
APPS="iterm2 rectangle alt-tab stats linearmouse maccy"
NOT_MACOS="herdr 7zip winCodeSign _maintain"
CLI_FILES="README.md install-macos-cli.sh macos-tools.zshrc"
APP_FILES="README.md install-macos-apps.sh"

# Every tool folder in binaries/ has to belong to a list above, or a new tool
# would silently miss every subset tag.
for d in $(git ls-tree --name-only "$SRC" binaries/ | sed 's|^binaries/||'); do
  case " $CLI $ZSH $APPS $NOT_MACOS " in
    *" $d "*) ;;
    *) [ -n "$(git ls-tree -d "$SRC" "binaries/$d")" ] && { echo "binaries/$d is in no subset list; add it to CLI, ZSH, APPS or NOT_MACOS" >&2; exit 1; } ;;
  esac
done

# make <tag> <description> <entries under binaries/>
make() {
  local tag="$1" desc="$2"; shift 2
  local idx; idx="$(mktemp)"; rm -f "$idx"
  export GIT_INDEX_FILE="$idx"
  git read-tree --empty
  local e
  for e in "$@"; do
    git ls-tree -r "$SRC" -- "binaries/$e" | git update-index --index-info
  done
  if [[ " $* " == *" install-macos-cli.sh "* || " $* " == *" install-macos-apps.sh "* ]]; then
    local pat blob
    pat="$(printf '%s\n' "$@" | grep -v -E '\.(md|sh|zshrc)$' | paste -sd'|' -)"
    blob="$(git show "$SRC:binaries/macos-tools.sha256" | grep -E "  ($pat)/" | git hash-object -w --stdin)"
    git update-index --add --cacheinfo "100644,$blob,binaries/macos-tools.sha256"
  fi
  local tree commit
  tree="$(git write-tree)"
  unset GIT_INDEX_FILE; rm -f "$idx"
  commit="$(printf '%s: %s\n\n只含這一包的檔案，從 main 的 %s 切出來。\n分包說明在 binaries/README.md 的「只拿一部分：分包 tag」。\n\nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>\n' \
    "$tag" "$desc" "$(git rev-parse --short "$SRC")" | git commit-tree "$tree")"
  git tag -f "$tag" "$commit" >/dev/null
  printf '%-12s %s  %4s files\n' "$tag" "$(git rev-parse --short "$commit")" "$(git ls-tree -r "$commit" | wc -l | tr -d ' ')"
}

make herdr       "只有 herdr CLI"                                herdr
make zsh-plugins "只有 zsh 外掛（含 fzf-tab 需要的 fzf）"          $ZSH fzf $CLI_FILES
make iterm2      "只有 iTerm2"                                   iterm2 $APP_FILES
make macos-cli   "只有 macOS CLI 工具與 zsh 外掛"                 $CLI $ZSH $CLI_FILES
make macos-apps  "只有 macOS GUI app"                            $APPS $APP_FILES
make macos-tools "整組 macOS 工具（CLI、zsh 外掛、GUI app）"       $CLI $ZSH $APPS $CLI_FILES install-macos-apps.sh
