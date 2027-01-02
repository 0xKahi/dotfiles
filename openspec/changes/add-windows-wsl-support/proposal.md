# Proposal

## Why

The current shell and terminal integrations assume macOS paths and desktop commands. Using Windows as the desktop and Ubuntu LTS on WSL2 as the development environment lets us keep Unix paths, symlinks and a single checkout without maintaining a Windows config fork.

## What Changes

- Keep the existing two-step linking workflow and document manual setup in a root-level `windows-setup.md`.
- Detect the execution platform, share an overridable `CODE_HOME`, and let Zsh start without optional tools.
- Route clipboard, URL, external file and directory actions to Windows from WSL while preserving local terminal editing and macOS behavior.
- Verify the existing tool integrations in priority order and change only configurations that need it. Document external blockers separately.

## Capabilities

### New Capabilities

- `wsl-workflow`: Use the shared dotfiles from a WSL shell and Rex session with Windows desktop integration.

### Modified Capabilities

None.

## Impact

Primarily Zsh, Rex, Neovim and Yazi, with compatibility checks for Pi, pane-mux, Starship, Lazygit, Delta, Atuin and Workmux. Users supply prerequisites. No bootstrap, package management, native Windows shell port, external project edits or Stow layout migration.
