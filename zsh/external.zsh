# ================ Setup Gcloud SDK ===========================
# The next line updates PATH for the Google Cloud SDK.
if [ -f "$HOME/Downloads/apps/google-cloud-sdk/path.zsh.inc" ]; then . "$HOME/Downloads/apps/google-cloud-sdk/path.zsh.inc"; fi
# The next line enables shell command completion for gcloud.
if [ -f "$HOME/Downloads/apps/google-cloud-sdk/completion.zsh.inc" ]; then . "$HOME/Downloads/apps/google-cloud-sdk/completion.zsh.inc"; fi
# ================ Setup Gcloud SDK end ========================

# ================ Setup JoJo command ===========================
# Load custom JoJo scripts and commands and completions
[ -f "$CODE_HOME/jojo/jojo-scripts/entrypoint.zsh" ] && source "$CODE_HOME/jojo/jojo-scripts/entrypoint.zsh"

## load custom jojo script
wt() {
  local dir
  dir="$(bun run "$(jojo get buildPath)/pick-worktree.js")" || return
  [ -n "$dir" ] && cd "$dir"
}

# ======================= end ====================================

# ================ Setup nvm completion ===========================
[[ "$DOTFILES_PLATFORM" == macos && -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ]] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"  # This loads nvm bash_completion
# ======================= end ====================================

# ================ Setup pnpm completion ===========================
[ -s "$HOME/.config/pnpm/completion-for-pnpm.zsh" ] && \. "$HOME/.config/pnpm/completion-for-pnpm.zsh"  # This loads pnpm bash_completion
# ======================= end ====================================

# ================ Setup pnpm completion g-plane ===========================
[[ "$DOTFILES_PLATFORM" == macos && -s "$CODE_HOME/editor_extras/zsh_plugins/pnpm-shell-completion_aarch64-apple-darwin/pnpm-shell-completion.plugin.zsh" ]] && \. "$CODE_HOME/editor_extras/zsh_plugins/pnpm-shell-completion_aarch64-apple-darwin/pnpm-shell-completion.plugin.zsh"
# ======================= end ====================================
