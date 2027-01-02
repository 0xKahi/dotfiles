# Spec Delta

## Purpose

Let a Windows user run the same terminal workflow as on macOS from Ubuntu LTS on WSL2, with desktop actions handled by Windows.

## ADDED Requirements

### Requirement: Manual setup from one checkout
The repository SHALL document the WSL setup in `windows-setup.md` and support the existing two linking commands without installing packages or requiring a separate Windows checkout.

#### Scenario: Fresh Linux home
- **WHEN** a user with manual prerequisites, an existing ~/.config directory and no conflicting files runs `stow .` then `./scripts/symlinks.sh --create` from the checkout
- **THEN** tool configs resolve under ~/.config and .zshenv, .zprofile, .zshrc and .inputrc resolve from the home directory to the checkout

### Requirement: Platform-aware shell
Zsh SHALL distinguish WSL from native Linux and macOS, export CODE_HOME to child processes and honor a nonempty override.

#### Scenario: WSL defaults
- **WHEN** Zsh starts in WSL without an override
- **THEN** CODE_HOME is ~/code and startup does not invoke macOS commands

#### Scenario: Existing Mac workflow
- **WHEN** Zsh starts on macOS without an override
- **THEN** CODE_HOME is ~/Desktop/code and existing macOS integrations remain available

#### Scenario: Custom workspace
- **WHEN** the user sets CODE_HOME to a directory containing spaces
- **THEN** shell and Rex workspace actions use that directory as a single path

#### Scenario: Native Linux
- **WHEN** a native Linux user opens a shell
- **THEN** existing Linux integrations remain active without Windows-only commands

### Requirement: Optional dependencies
Shell startup SHALL remain usable without optional integrations and SHALL NOT attempt to install them.

#### Scenario: Minimal installation
- **WHEN** Starship, fzf, Atuin, zoxide, JoJo and pane-mux are absent
- **THEN** an interactive login shell reaches a working prompt without missing-command errors from those integrations

### Requirement: Terminal tools share the WSL environment
With documented prerequisites installed, the configured Rex session SHALL run development commands against the Linux checkout and configuration, not Windows copies.

#### Scenario: Rex server starts without REX_BIN_DIR
- **WHEN** the WSL server can find rex on the login shell PATH but has no REX_BIN_DIR
- **THEN** floating panes and navigator actions work without a Mac app bundle or macOS defaults

#### Scenario: Edit and run an agent
- **WHEN** the user opens a WSL project in Rex and launches Neovim and Pi from Zsh
- **THEN** both use the Linux working directory and their linked configurations

#### Scenario: Session and worktree actions
- **WHEN** the user invokes configured pane-mux and Workmux actions with compatible backends and JoJo installed
- **THEN** those actions target the WSL session and Linux worktrees

#### Scenario: Shell and Git integrations
- **WHEN** the user opens a configured shell and inspects a diff in Lazygit
- **THEN** Starship and Atuin use the shared prompt and history settings and Lazygit renders the diff with Delta

### Requirement: Windows desktop interoperability
WSL users SHALL be able to exchange clipboard text with Windows, open URLs and external files in default Windows applications, and reveal directories in Explorer without moving terminal editing out of WSL.

#### Scenario: Clipboard round trip
- **WHEN** a user copies multiline Unicode text from Zsh or Neovim and pastes Windows text back into the terminal
- **THEN** both directions preserve text, literal backslashes and line boundaries without adding a trailing newline

#### Scenario: Neovim opens a URL through Rex
- **WHEN** the user invokes <leader>ou on an HTTPS URL containing query parameters in WSL
- **THEN** the Windows default browser receives the full URL without invoking macOS open

#### Scenario: Mac URL handler
- **WHEN** a macOS Rex URL action specifies an application
- **THEN** the URL opens in that application

#### Scenario: External versus terminal actions
- **WHEN** a user opens a URL, opens a file externally or reveals a directory from Yazi in WSL
- **THEN** the corresponding Windows application receives the intended target, including paths with spaces, while Yazi's edit action stays in Linux Neovim

#### Scenario: Interop unavailable
- **WHEN** Windows interop is disabled and no supported fallback exists
- **THEN** the requested desktop action reports unavailability without disrupting shell startup or terminal editing
