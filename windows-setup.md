# Windows desktop, Ubuntu development environment

Keep a single checkout on the WSL filesystem. Windows runs the desktop apps; Zsh, Git, Neovim, Pi and the Rex server/CLI must use Ubuntu paths. A PowerShell tab is not a Linux session.

## Prepare Ubuntu

1. On Windows, enable virtualization and install WSL 2 and an Ubuntu LTS distribution. For example, in elevated PowerShell run `wsl --install -d Ubuntu-24.04`, reboot if requested, then create your Linux user. Check `wsl -l -v` for version **2**. Use your actual distro name throughout. Install Rex for Windows and select a Nerd Font for prompt icons.
2. In Ubuntu, supply Git, GNU Stow, Zsh and locales (e.g. `sudo apt install git stow zsh locales`). Check `locale -a | grep -iE '^en_US\.utf-?8$'`. If missing, run `sudo locale-gen en_US.UTF-8` and check again. Set your login shell with `chsh -s "$(command -v zsh)"` and sign out and back in.
3. Clone your trusted repository with `git clone <repository-url> ~/dotfiles` inside Ubuntu, **not** under `/mnt/c`. Keep the checkout in place. Review the config and scripts before using them. Supply optional tools yourself; startup doesn't install them.

### Link from the permanent checkout only

Start in a fresh Linux account if possible. Inspect `~/.config` and `~/{.zshenv,.zprofile,.zshrc,.inputrc}` including symlink targets. Back up conflicting files or links and move them aside deliberately. Don't force adoption or run these steps from a temporary worktree. Stop on any conflict.

```sh
cd ~/dotfiles
mkdir -p ~/.config
stow .
./scripts/symlinks.sh --create
```

The first command after `mkdir` targets `~/.config`; the second links four home files using the current directory. Check `readlink -f` on each home file and on `~/.config/{zsh/desktop,rex/init.lua,nvim/init.lua,pi/agent/settings.json}`. Each should resolve inside this checkout; `~/.config/windows-setup.md` should not exist. To undo, inspect each link and remove only links created here, then restore your backups.

## Check the shell

Start `exec zsh -l`. Compare `zsh -lic 'print -r -- "$DOTFILES_PLATFORM $CODE_HOME $PNPM_HOME"'` with `zsh -ic` using the same command. Expect `wsl`, `~/code` and `${XDG_DATA_HOME:-$HOME/.local/share}/pnpm` (expanded). Mac defaults are `~/Desktop/code` and `~/Library/pnpm`. Set nonempty `CODE_HOME` and `PNPM_HOME` in the parent environment **before** starting Zsh or the Rex server, e.g. `CODE_HOME="$HOME/my projects" zsh -l`. Restart existing processes after changing the environment.

Create the directories you want to use. Run `pwd` after `code_file`, `SHUFFLE` and `J2`: expect the root, `orgs/shuffle` and `J2` below it respectively. Optional JoJo scripts load from `$CODE_HOME/jojo/jojo-scripts/entrypoint.zsh`. Optional extras: zoxide, recent fzf with `--zsh`, zsh-autosuggestions and zsh-syntax-highlighting (Ubuntu or Arch package layout).

## Desktop bridge

Keep Windows interop enabled. In **the session doing the work**, check `command -v win32yank.exe wslview wslpath explorer.exe`. Supply win32yank.exe on PATH and `wslview` from wslu; WSL provides wslpath and Windows provides Explorer. A service may have a different PATH or lack interop even if a normal WSL tab works. Check `~/.config/zsh/desktop` is executable.

```sh
bridge="$HOME/.config/zsh/desktop"
printf '%s' $'café\\folder\n東京' | "$bridge" copy
"$bridge" paste | od -An -tx1
"$bridge" open 'https://example.org/?a=1&b=two'
"$bridge" reveal "$HOME"
```

Check the clipboard in Windows, then copy back from Windows. Expect a literal backslash (`5c`), one LF (`0a`), no extra final LF. Try vi-mode `y` too. With interop off, test for a diagnostic and nonzero status; terminal editing should still work. Native Linux uses wl-clipboard and xdg-utils; Mac uses pbcopy/pbpaste and open.

## Rex and tools

In Windows Rex select the **WSL** shell for a new session targeting the Ubuntu distro above (set it as the default WSL distro with `wsl --set-default Ubuntu-24.04` if desired). Use a compatible Linux Rex server and CLI. Verify a cold start and an existing session separately, after changing into a project:

```sh
uname -sr; print -r -- "$SHELL $HOME $XDG_CONFIG_HOME $CODE_HOME"; pwd
command -v rex nvim pi
zsh -lic 'command -v rex'
```

Expect Linux, Zsh, `/home/...`, the linked `.config`, Linux binaries and the Linux project cwd. A WSL shell alone doesn't prove where Lua runs. Check the loaded Rex config and execution host: `rex.exec` runs on the home server, not necessarily the selected remote pane. Verify `lazy_url_open` reaches the Linux helper and the navigator finds the Linux CLI. If Lua or commands run on a Windows host instead, record that build/host as blocked; these scripts require a Unix home server. A valid `REX_BIN_DIR/rex` takes priority over login PATH. Test both with and without the variable. Use Ctrl+B then Shift+R to reload, `h/j/k/l` after the prefix to focus, `[` for copy mode, `t` for float toggle and `o` for navigator. Check custom workspace paths without running any updater. Remote actions requiring a client label are unsupported without macOS label discovery; on Mac set Settings → General → Client Info and enable Remote Control. Local actions don't require a remote label.

Check integrations in order, installing only the ones you need:

1. **Neovim**: supply a compatible recent Neovim, plugins and language servers. Check `:pwd`, edit a file and inspect `:checkhealth vim.lsp`. Use `<leader>ou` on the query URL above. Test `"+y` and `"+p` with multiline Unicode. Without the bridge, OSC 52 copy needs terminal support; use terminal paste for the Windows clipboard, not a register read. Oil `gp` is Finder-only, not Explorer file-list paste.
2. **Pi**: supply the CLI/runtime, configured packages, provider credentials and external skills (`~/.jojo/skills/global`). Check `$PI_CODING_AGENT_DIR` is `~/.config/pi/agent`, the project cwd, loaded extensions and skills. Check `mcp.json` HTTP services (Notion, Datadog EU, Radius, Rex community and Intercom) individually; network access and service authentication are separate prerequisites.
3. **pane-mux**: supply a binary compatible with your Rex backend. With two disposable sessions use Pick session (`switch-session`) and `move-pane`; verify the selected session and original pane ID at the destination. Record version/backend errors rather than assuming tmux is required.
4. **Starship**: install the binary. Check `$STARSHIP_CONFIG` resolves to `starship/starship.toml` and the cyberpunk prompt shows the directory and success arrow.
5. **Yazi**: open and reveal files with spaces under both `~/code` and `/mnt/c`. Edit should stay in Linux Neovim. Reveal opens the parent in Explorer. Some Windows apps reject `\\wsl.localhost\...` network paths; compare a mounted-drive file before diagnosing the bridge.
6. **Lazygit and Delta**: install both, confirm `$LG_CONFIG_FILE` resolves to `lazygit/lazygit-config.yml`, inspect a disposable diff with Delta, then switch repos in `lg` and check `pwd` after exit.
7. **Atuin**: install the CLI. After the first prompt in a new Zsh session, Ctrl+R should find a previous command.
8. **Workmux**: supply Workmux with a compatible backend, Git, JoJo, Bun, jq and fzf. In a disposable repo with `main`, check `wm` creates a worktree under `../.<project>__worktrees/`, runs `jojo wt link` and focuses the pane running `jojo wt merge && jojo wt pull --only-install`. Confirm `wt` lists the worktree and changes directory. Missing JoJo scripts or backend support must be resolved separately.

For acceptance repeat from a fresh WSL user and compare with macOS. Record pass, fail or blocked per tool, including distro, Rex build, execution host and missing prerequisites. Don't count a mocked check as live validation.
