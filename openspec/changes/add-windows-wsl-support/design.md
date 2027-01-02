# Design

## Context

Stow targets ~/.config; symlinks_config.conf covers four home files. Zsh already exports XDG paths, including PI_CODING_AGENT_DIR. Rex discovers PATH via a login shell but has Homebrew and Mac app-bundle fallbacks, a hardcoded JoJo workspace and macOS-only client label discovery. Its lazy_url_open action invokes macOS open directly. Neovim supports OSC 52 copy but Oil invokes Finder. Yazi chooses Linux openers under WSL.

## Goals / Non-Goals

**Goals:** Keep one source for shared behavior, separate execution host from desktop client and allow incremental checks without installing every tool first.

**Non-Goals:** No installer, package updates, external tool patches, Windows-native development stack, credential synchronization or new multiplexer requirement.

## Decisions

1. **Keep the checkout in the Linux home.** Use the existing links rather than NTFS links or a second config tree. Keep the guide out of the Stow payload using the existing ignore conventions. Document conflicts before linking; never force adoption.
2. **Resolve platform at shell startup.** Use Darwin or Linux plus WSL environment markers and a Microsoft kernel-release fallback for service sessions. WSL inherits Linux defaults. Export CODE_HOME early (~/Desktop/code on Darwin, ~/code on WSL, preserve native Linux overrides). Guard optional commands and version-sensitive initialization such as fzf --zsh rather than silently swallowing all startup errors.
3. **Separate Rex client input from process execution.** Verify server-side paths, shell, cwd and CLI reachability in a Windows Rex WSL session before changing bindings. Use the existing login-shell discovery pattern to resolve CODE_HOME and PATH when not inherited. Resolve the executable for deferred calls and navigator watchers from a valid REX_BIN_DIR, then the discovered PATH. Reserve the app-bundle fallback and defaults read for macOS. If client identity cannot be resolved elsewhere, report the unsupported remote action rather than guessing a client. Do not infer client shortcuts from server uname. Prefer existing portable bindings over duplicating the Lua tree. Test pane-mux with the actual Rex backend rather than assuming tmux is required.
4. **Share desktop actions across tools.** Put executable helpers under the Stow-linked Zsh tree, addressable by config path even outside interactive shells. Prefer these over aliases invisible to Yazi and Neovim. Route Rex lazy_url_open through the shared opener after URL validation. Preserve macOS open (including -a for a named app) and native Linux xdg-open. On WSL use a Unicode-capable clipboard bridge (e.g. manually supplied win32yank.exe with LF/CRLF conversion), wslview for files and URLs and Explorer with wslpath conversion for directories. Pass targets as arguments, not evaluated shell strings. Keep URLs out of path conversion. Preserve OSC 52 copy fallback and distinguish terminal paste from register reads. Guard Finder-only Oil actions; do not promise Windows file-list paste.
5. **Validate before editing otherwise portable configs.** Exercise the priority list with user-provisioned tools. Record missing binaries, unsupported backend versions and external JoJo failures separately from dotfile defects; blocked checks are not passes.

## Risks / Trade-offs

- Rex may not inherit interactive shell state → verify a cold server start and an existing session separately.
- Optional bridges or interop may be absent → check availability at invocation, retain terminal functionality and report the missing prerequisite.
- Windows apps may reject Linux network paths → test both Linux-home and mounted-drive paths and document app-specific limitations.
- Configuration regressions on Mac → compare login, workspace, clipboard and editor actions on both hosts before rollout.

## Migration Plan

Test linking in a disposable home first. Roll out shell changes before Rex and downstream integrations. Verify the guide from a fresh WSL account. To roll back, restore the previous configuration revision and refresh links if needed; remove only links created by this setup after checking their targets. Leave user files and installed packages alone.
