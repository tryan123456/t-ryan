
# ---- binaries/ macOS tools (install-macos-cli.sh) ----
export PATH="$HOME/.local/bin:$PATH"

ZSH_PLUGINS="$HOME/.local/share/zsh-plugins"

# Completion definitions have to be on fpath before compinit runs.
fpath=("$ZSH_PLUGINS/zsh-completions/src" $fpath)
autoload -Uz compinit && compinit

# fzf-tab goes after compinit and before anything that wraps widgets
# (autosuggestions, syntax-highlighting).
source "$ZSH_PLUGINS/fzf-tab/fzf-tab.plugin.zsh"

source <(fzf --zsh)              # Ctrl-R history, Ctrl-T files, Alt-C cd
eval "$(zoxide init zsh)"        # z <part of a dir name>
eval "$(direnv hook zsh)"        # loads .envrc when you cd into a folder

source "$ZSH_PLUGINS/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$ZSH_PLUGINS/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
# history-substring-search has to come after syntax-highlighting.
source "$ZSH_PLUGINS/zsh-history-substring-search/zsh-history-substring-search.zsh"
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

# iTerm2 ships its shell integration inside the app, so nothing is downloaded.
if [ -f "$HOME/Applications/iTerm.app/Contents/Resources/iterm2_shell_integration.zsh" ]; then
  source "$HOME/Applications/iTerm.app/Contents/Resources/iterm2_shell_integration.zsh"
fi

eval "$(starship init zsh)"
# ---- end binaries/ macOS tools ----
