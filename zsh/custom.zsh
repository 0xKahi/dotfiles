## auto completion
fpath=(${HOME}/.docker/completions $fpath) # for docker completions
fpath=(${HOME}/.zsh/completions $fpath) # for openspec
autoload bashcompinit && bashcompinit # for bash in zsh
autoload -Uz compinit

# Only regenerate compdump (.zcompdump) once per hour (speeds up shell startup)
# if the file exists and is < 1hr old run (fast mode) etc compinit -C, else run full compinit
if [[ -n ~/.zcompdump(#qN.mh-1) ]]; then
  compinit -C # skips compdump and compaudit
  # compinit -i # skips compdump only 
  # compinit # skips none use this when you want to regenerate .zcompdump
else
  # Workbrew-managed Homebrew (work Macs) is owned by `workbrew`, which compaudit flags and prompts about; -u trusts it
  if [[ "$DOTFILES_PLATFORM" != macos || ! -e /opt/homebrew || -O /opt/homebrew ]]; then compinit; else compinit -u; fi
  # printf "\e[105;30mDEBUG\e[0m .zcompdump regenerated \e[33m[%s]\e[0m\n" "$(date '+%H:%M:%S')"
fi

# Load hook management utility (used by lazy loading functions below)
# Use hook-based lazy loading (with add-zsh-hook) for tools that:
#   - Need to be ready before user interaction (like Ctrl+R keybindings)
#   - Don't have explicit commands users type (background integrations)
# Use shell wrapper lazy loading (function placeholders) for tools that:
#   - Are triggered by explicit commands (like 'z', 'zi', 'zoxide')
#   - Only needed when user specifically invokes them
autoload -Uz add-zsh-hook

#source $ZSH/oh-my-zsh.sh

# ================ Setup ghosstty shell interagtion ===========================
if [[ -r "$GHOSTTY_RESOURCES_DIR/shell-integration/zsh/ghostty-integration" ]]; then
    builtin source "${GHOSTTY_RESOURCES_DIR}/shell-integration/zsh/ghostty-integration"
fi
# =============================== end =========================================

# load starship prompt
(( $+commands[starship] )) && eval "$(starship init zsh)"

# load fzf
if [[ -t 0 && -o zle ]] && (( $+commands[fzf] )) && _fzf_init=$(fzf --zsh 2>/dev/null); then
  eval "$_fzf_init"
  source "$XDG_CONFIG_HOME/zsh/configs/fzf-config.zsh"
fi
unset _fzf_init

# =========== Open buffer line in editor ===================
autoload -Uz edit-command-line 
zle -N edit-command-line
bindkey '^xe' edit-command-line  # Ctrl+x then e to open command line
# ====================== end ===============================

# ================ Lazy load atuin ========================
# - defers initialization until before first prompt
# - This improves shell startup time by ~30-80ms
# - Atuin provides enhanced shell history with Ctrl+R integration
_lazy_atuin() {
  unfunction _lazy_atuin 2>/dev/null  # Remove this helper function after first run
  eval "$(atuin init zsh)"            # Initialize atuin (history, keybindings, etc.)
}

# Register the lazy loader to run before the first prompt appears
(( $+commands[atuin] )) && add-zsh-hook precmd _lazy_atuin
# ====================== end ===============================

# ================ Lazy load zoxide ========================
# - defers initialization until first use of z/zi/zoxide commands
# - This improves shell startup time by ~10-30ms
if (( $+commands[zoxide] )); then
  function z zi zoxide {
    local cmd="$0"
    unfunction z zi zoxide
    eval "$(command zoxide init zsh)"
    "$cmd" "$@"
  }
else
  z() { builtin cd -- "$@"; }
fi
# ====================== end ===============================


# ================ Lazy git ========================
lg() {
  local -x LAZYGIT_NEW_DIR_FILE
  LAZYGIT_NEW_DIR_FILE=$(mktemp) || return
  lazygit "$@"
  [[ -s "$LAZYGIT_NEW_DIR_FILE" ]] && cd -- "$(<"$LAZYGIT_NEW_DIR_FILE")"
  rm -f -- "$LAZYGIT_NEW_DIR_FILE"
}
# ====================== end ===============================

# ================ yazi shell wrapper ======================
# yz: shell wrapper for yazi that allows changing directory if needed
# - `q`: to quit yazi and change directory
# - `Q`: to quit yazi without changing directory
function yz() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}
# ====================== end ===============================

# ================ spf shell wrapper ======================
spf() {
    os=$(uname -s)
    # Linux
    if [[ "$os" == "Linux" ]]; then
        export SPF_LAST_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/superfile/lastdir"
    fi

    # macOS
    if [[ "$os" == "Darwin" ]]; then
        export SPF_LAST_DIR="$HOME/Library/Application Support/superfile/lastdir"
    fi

    command spf "$@"

    [ ! -f "$SPF_LAST_DIR" ] || {
        . "$SPF_LAST_DIR"
        rm -f -- "$SPF_LAST_DIR" > /dev/null
    }
}
# ====================== end ===============================

# for aerospace
if [[ "$DOTFILES_PLATFORM" == macos ]]; then
  function ff() {
    local window_id=$(aerospace list-windows --all | fzf | awk '{print $1}')
    [[ -n "$window_id" ]] && aerospace focus --window-id "$window_id"
  }
fi

# create a branch off main: gcheckMain feat/abc -> git checkout -b feat/abc main
function gcheckMain() {
  if [[ -z "$1" ]]; then
    echo "usage: gcheckMain <branch-name>"
    return 1
  fi
  git checkout -b "$1" main
}

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Enable experimental models for opencode CLI
export OPENCODE_ENABLE_EXPERIMENTAL_MODELS=true
export OPENCODE_EXPERIMENTAL_LSP_TOOL=true
export OPENCODE_ENABLE_EXA=true

# Set JOJO worktree directory
export JOJO_WORKTREE_DIR=".worktree"

# zsh menu style
[ -f "$HOME/.config/zsh/configs/zsh-menu-style.zsh" ] && source "$HOME/.config/zsh/configs/zsh-menu-style.zsh"

if [[ "$DOTFILES_PLATFORM" == macos ]]; then
  _plugin_roots=(/opt/homebrew/share)
else
  _plugin_roots=(/usr/share /usr/share/zsh/plugins)
fi
for _plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  for _root in "${_plugin_roots[@]}"; do
    if [[ -r "$_root/$_plugin/$_plugin.zsh" ]]; then
      source "$_root/$_plugin/$_plugin.zsh"
      break
    fi
  done
done
unset _plugin_roots _plugin _root

# enable vi mode
[ -f "$HOME/.config/zsh/configs/vi-mode.zsh" ] && source "$HOME/.config/zsh/configs/vi-mode.zsh"
