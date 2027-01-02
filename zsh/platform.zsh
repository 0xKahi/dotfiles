case "$OSTYPE" in
  darwin*) DOTFILES_PLATFORM=macos ;;
  linux*)
    DOTFILES_PLATFORM=linux
    if [[ -n "$WSL_DISTRO_NAME$WSL_INTEROP" ]] ||
       [[ -r /proc/sys/kernel/osrelease && ${(L)"$(</proc/sys/kernel/osrelease)"} == *microsoft* ]]; then
      DOTFILES_PLATFORM=wsl
    fi
    ;;
  *) DOTFILES_PLATFORM=other ;;
esac
export DOTFILES_PLATFORM
