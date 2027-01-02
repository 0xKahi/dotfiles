# Tasks

## 1. Manual setup and Zsh

- [ ] 1.1 Write windows-setup.md covering Windows prerequisites, WSL2 Ubuntu LTS, Linux checkout, Zsh, Stow, conflicts and manual dependencies. Document how to verify en_US.UTF-8 with locale -a and generate it if missing. Exclude the guide from Stow and verify in a disposable home that `stow .` followed by `./scripts/symlinks.sh --create` links ~/.config tools and all four home files without linking the guide.
- [ ] 1.2 Add platform detection and CODE_HOME defaults to Zsh, update JoJo lookup and quote CODE_HOME in code_file, SHUFFLE and J2. Document overrides and verify each alias targets the intended directory. Check login and non-login shells on Mac and WSL, a path with spaces and native Linux without Windows commands.
- [x] 1.3 Guard platform paths, aliases, plugins and optional initializers. Verify PNPM_HOME respects overrides and defaults to ~/Library/pnpm only on Mac and the XDG data directory’s pnpm subdirectory on Linux. Check syntax highlighting and autosuggestions load once from Ubuntu /usr/share/<plugin>/ or Arch /usr/share/zsh/plugins/<plugin>/ when installed. Run zsh syntax checks and a minimal interactive login without optional tools; confirm no startup errors or installs.
- [ ] 1.4 Provide reusable clipboard and open/reveal actions and connect vi-mode yank using printf '%s' "$CUTBUFFER". Verify literal backslashes and no added newline. Document bridge prerequisites and verify Unicode multiline copy/paste, paths with spaces, URLs with query parameters and graceful failure with interop disabled.

## 2. Rex, Neovim and Pi

- [ ] 2.1 Document Windows Rex connection to WSL. Verify cold and existing sessions report the Linux shell, home, config, CLI and project cwd; record which host runs Lua and commands.
- [ ] 2.2 Resolve Rex for deferred calls and navigator watchers via REX_BIN_DIR then login PATH; test both paths, including an unset variable. Restrict Mac bundle, Homebrew and defaults lookup to macOS; verify and document remote client behavior without a label. Adapt JoJo workspace and client shortcuts where needed. Verify reload, float, navigation, copy and workspace targeting with a custom CODE_HOME on WSL and Mac without running updater commands.
- [ ] 2.3 Route rex/extensions/nvim-lazy-url-open.lua through the platform opener, retaining scheme validation. Verify <leader>ou preserves query parameters in the Windows browser, Linux uses xdg-open and Mac retains open -a. Connect Neovim clipboard actions and guard Oil Finder calls. Verify editing, LSP, Windows clipboard round trip, OSC 52 fallback and unchanged Mac behavior; document any Oil limitations.
- [ ] 2.4 Verify Pi loads the linked agent config, extensions, skills and configured HTTP MCP endpoints in the same WSL checkout; correct only repo-owned path issues and list external prerequisites in the guide.

## 3. Remaining integrations in priority order

- [ ] 3.1 Exercise pane-mux switch-session and move-pane from Rex with a manually supplied binary. Verify target session and pane; document backend or version blockers.
- [x] 3.2 Confirm Starship reads the linked theme and renders the expected Zsh prompt; document its manual prerequisite.
- [ ] 3.3 Route Yazi Linux openers through platform-aware actions. Check external open and reveal on Linux-home and mounted-drive files, terminal editing in Neovim and native Linux xdg-open; document Windows app limitations.
- [x] 3.4 Verify Lazygit reads LG_CONFIG_FILE, its shell wrapper restores the chosen directory and Delta renders a test diff. Document both prerequisites.
- [x] 3.5 Verify Atuin history search in a new Zsh session and document the expected keybinding.
- [ ] 3.6 Verify Workmux in a disposable repository with user-provided JoJo and compatible backend, checking worktree location, hooks and pane focus. List jq alongside fzf and Workmux in windows-setup.md, verify the picker lists worktrees and document external blockers without modifying external tools.

## 4. End-to-end acceptance

- [ ] 4.1 Follow windows-setup.md from a fresh WSL account and run the linked Rex-to-Zsh-to-editor/agent workflow. Compare against macOS and record pass, fail or blocked per integration, leaving blocked checks incomplete.

### Verification record (macOS worktree)

| Integration | Result | Evidence or remaining check |
| --- | --- | --- |
| Linking | Blocked | No Stow commands in this worktree. Verify both steps in a disposable WSL home. |
| Zsh | Pass locally; WSL blocked | Login/non-login shells, workspace aliases with spaces, PNPM overrides, minimal startup. Linux and WSL branches and distro plugin layouts used fixtures, not live distros. |
| Desktop and Yazi | Blocked | Helper argv and byte round trips passed with stand-ins. Need real interop, Explorer, mounted drives and Yazi actions. |
| Rex | Blocked | Mocked CLI precedence, forwarding, label rejection and URL validation passed. Need cold/existing Windows sessions, Lua host confirmation and live bindings. |
| Neovim | Blocked | Headless clipboard provider with stub bridge and OSC 52 passed. Need live editor, LSP, browser and clipboard checks. |
| Pi | Blocked | Need the WSL checkout, external skills, credentials and HTTP endpoints. |
| pane-mux / Workmux | Blocked | Need disposable Rex sessions and a compatible WSL backend with JoJo. No live pane moves or hooks run. |
| Starship | Pass on Mac | Zsh loaded the linked cyberpunk theme and rendered the prompt. |
| Lazygit / Delta | Pass on Mac | Disposable Git diff rendered by the configured Delta command; lg returned to the selected directory with spaces. |
| Atuin | Pass on Mac | Fresh interactive Zsh found prior history and bound Ctrl+R to atuin-search-viins. |
| Fresh WSL acceptance | Blocked | Repeat all integrations on Windows/WSL2; local passes do not certify WSL. |
