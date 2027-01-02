# tree stuff
alias l="eza -l --icons --git -a"
alias lt="eza --tree --level=2 --long --icons --git"

# lazy
# alias lg="lazygit"
alias ldg="lazydocker"

# git
alias gcom="git commit -m"

# frequent access
alias code_file='z "$CODE_HOME"'
alias SHUFFLE='z "$CODE_HOME/orgs/shuffle"'
alias J2='z "$CODE_HOME/J2"'

if [[ "$DOTFILES_PLATFORM" == macos ]]; then
  alias obs_file="z ~/Library/Mobile\ Documents/iCloud~md~obsidian/Documents/jojo-vault/"
  alias claude_config="cd ~/Library/Application\ Support/Claude"
  alias brew86="arch -x86_64 /usr/local/bin/brew"
  alias love="/Applications/love.app/Contents/MacOS/love"
fi

# for configs 
alias MYZSHRC="nvim ~/.config/zsh/.zshrc"
alias MYZSHENV="nvim ~/.zshenv"
alias MYZSHPROFILE="nvim ~/.zprofile"

# for tmux
alias tmux-attach="tmux a -t"

#for randomized opencode port
# alias oc="opencode --port $((RANDOM % 60905 + 4096))"
alias oc="ocp run default"
alias omo="ocp run omo"

alias pve="pvetui"

alias wm="workmux"

# rex wipes scrollback on `clear` (E3 / ESC[3J); clear only the screen there
if [[ "$TERM_PROGRAM" == "rex" ]]; then
  # `clear --all` falls through to the real clear (wipes scrollback too)
  function clear {
    if [[ "$1" == "--all" ]]; then
      shift
      command clear "$@"
    else
      tput clear
    fi
  }
fi

# rex only adds its CLI to PATH inside its own terminals
if [[ "$DOTFILES_PLATFORM" == macos && "$TERM_PROGRAM" != "rex" ]]; then
  _rex_bin="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  [[ -x "$_rex_bin" ]] && alias rex="${(q)_rex_bin}"
  unset _rex_bin
fi
