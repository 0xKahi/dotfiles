# Zsh

**Environment** lives in [.zshenv](.zshenv). **Login tools** load in [.zprofile](.zprofile).
**Interactive behavior** starts in [.zshrc](.zshrc).

## Startup order

Zsh reads the three dotfiles from `~`. They load the other files from `~/.config/zsh/`.

```text
1  .zshenv       Every shell: locale, editor, PATH, workspace and tool config paths
   └── platform.zsh

2  .zprofile     Login only: Homebrew and Miniforge (Mac), NVM, Swiftly

3  .zshrc        Interactive only: history and shell options, then:
   ├── custom.zsh     Prompt, completion, plugins and command wrappers
   │   └── configs/   fzf theme, completion menu and vi keybindings
   ├── aliases.zsh    Shortcuts and Mac-only aliases
   ├── external.zsh   JoJo, Google Cloud SDK and extra completions
   ├── secrets.zsh    Optional private settings
   └── startup.zsh    Last step; currently empty
```

An interactive login shell runs **1 → 2 → 3**. A nested `zsh` runs **1 → 3**.
A script run with `zsh script.zsh` normally gets **1** only. Keep prompt output
and keybindings out of `.zshenv`.

## Platform and workspace

```text
.zshenv
  └── platform.zsh → exports DOTFILES_PLATFORM
        ├── Darwin              → macos
        ├── Linux + WSL markers → wsl
        ├── Linux               → linux
        └── Otherwise           → other
```

[platform.zsh](platform.zsh) checks `WSL_DISTRO_NAME`, `WSL_INTEROP` and the kernel
release. The kernel check covers services that lack the WSL environment variables.

| Default | macOS | Linux / WSL |
| --- | --- | --- |
| `CODE_HOME` | `~/Desktop/code` | `~/code` |
| `PNPM_HOME` | `~/Library/pnpm` | `$XDG_DATA_HOME/pnpm` or `~/.local/share/pnpm` |

Nonempty overrides win. Set them **before** starting Zsh, for example:
`CODE_HOME="$HOME/my projects" zsh -l`. By the time `secrets.zsh` loads,
[external.zsh](external.zsh) has already looked for JoJo.

```text
$CODE_HOME/                         ← code_file
├── orgs/shuffle/                   ← SHUFFLE
├── J2/                             ← J2
└── jojo/jojo-scripts/entrypoint.zsh  ← optional JoJo commands
```

Rex can start without your interactive environment. It reads `PATH` and
`CODE_HOME` together from a login shell and caches them as `login_env`.

## Interactive tools

[custom.zsh](custom.zsh) checks for optional integrations rather than installing them.

| When | What happens |
| --- | --- |
| Shell startup | Starship sets the prompt. Compatible fzf versions add terminal bindings. |
| First prompt | Atuin binds history search to Ctrl+R. |
| First `z`, `zi` or `zoxide` | Loads zoxide, then reruns the command. Without zoxide, `z` uses `cd`. |
| Leaving `lg`, `yz` or `spf` | The wrapper reads the directory selected in Lazygit, Yazi or Superfile and changes the shell's directory. |

## Desktop actions

[desktop](desktop) is an executable, not an alias. It loads `platform.zsh` itself
so callers don't need an interactive shell.

```text
Zsh vi-mode yank ── copy ─────────┐
Neovim clipboard ── copy / paste ─┤
Rex URL action ──── open ─────────┼──→ ~/.config/zsh/desktop
Yazi on Linux ───── open / reveal ┘
```

| Platform | Copy / paste | Open URL or file | Reveal directory |
| --- | --- | --- | --- |
| macOS | `pbcopy` / `pbpaste` | `open` | `open` |
| WSL | `win32yank.exe` | `wslview` | `wslpath` → Explorer |
| Linux | `wl-copy` / `wl-paste` | `xdg-open` | `xdg-open` |

If a vi-mode yank can't reach the desktop, the text stays in Zsh's kill buffer.
See [Windows setup](../windows-setup.md) for bridge prerequisites and tests.

## Quick checks

```zsh
print -r -- "$DOTFILES_PLATFORM | $CODE_HOME | $PNPM_HOME"
whence -v z lg code_file                 # Function, alias or executable?
[[ -o login ]] && print 'login shell'
[[ -o interactive ]] && print 'interactive shell'
```
