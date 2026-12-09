
# ---- binaries/ macOS tools (install-macos-cli.sh) ----
# Each line checks that its tool is installed, so this works with a partial
# tag (zsh-plugins, macos-cli) as well as with the full set.
export PATH="$HOME/.local/bin:$PATH"

ZSH_PLUGINS="$HOME/.local/share/zsh-plugins"

# Completion definitions have to be on fpath before compinit runs.
[ -d "$ZSH_PLUGINS/zsh-completions/src" ] && fpath=("$ZSH_PLUGINS/zsh-completions/src" $fpath)
autoload -Uz compinit && compinit

# fzf-tab needs fzf, and goes after compinit and before anything that wraps
# widgets (autosuggestions, syntax-highlighting).
if (( $+commands[fzf] )) && [ -f "$ZSH_PLUGINS/fzf-tab/fzf-tab.plugin.zsh" ]; then
  source "$ZSH_PLUGINS/fzf-tab/fzf-tab.plugin.zsh"
fi

(( $+commands[fzf] ))    && source <(fzf --zsh)          # Ctrl-R history, Ctrl-T files, Alt-C cd
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"    # z <part of a dir name>
(( $+commands[direnv] )) && eval "$(direnv hook zsh)"    # loads .envrc when you cd into a folder

[ -f "$ZSH_PLUGINS/zsh-autosuggestions/zsh-autosuggestions.zsh" ] &&
  source "$ZSH_PLUGINS/zsh-autosuggestions/zsh-autosuggestions.zsh"
[ -f "$ZSH_PLUGINS/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ] &&
  source "$ZSH_PLUGINS/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
# history-substring-search has to come after syntax-highlighting.
if [ -f "$ZSH_PLUGINS/zsh-history-substring-search/zsh-history-substring-search.zsh" ]; then
  source "$ZSH_PLUGINS/zsh-history-substring-search/zsh-history-substring-search.zsh"
  bindkey '^[[A' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
fi

# iTerm2 ships its shell integration inside the app, so nothing is downloaded.
[ -f "$HOME/Applications/iTerm.app/Contents/Resources/iterm2_shell_integration.zsh" ] &&
  source "$HOME/Applications/iTerm.app/Contents/Resources/iterm2_shell_integration.zsh"

(( $+commands[starship] )) && eval "$(starship init zsh)"
# ---- end binaries/ macOS tools ----
