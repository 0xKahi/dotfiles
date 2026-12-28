# Radio — local dictation for Rex

Radio starts recording from the Mac’s default input when you open it. Press **Space** to pause and transcribe with Cohere Transcribe 2 Nano (8-bit MLX). Resume to append another segment.

## Install on another Mac

Use an Apple Silicon Mac with [Rex](https://www.superlogical.com/rex/docs) (tested with `1.1.0-preview.4`), Git and [uv](https://docs.astral.sh/uv/). Run these commands on the Mac running Rex Server, not a remote client. The first install needs internet access and roughly 1 GB for the environment and model, plus package caches.

1. If using these dotfiles, make sure `~/.config/rex` points at the repo’s `rex/` directory. Otherwise, copy this entire `radio/` directory, **excluding `.venv` and `__pycache__`**, to `~/.config/rex/plugins/radio/`. Keep `uv.lock`.
2. Install the locked dependencies and cache the exact model revision. The engine runs offline and will not fetch missing weights on launch.

   ```sh
   cd ~/.config/rex/plugins/radio
   uv sync --locked --python 3.12
   .venv/bin/python -c 'from huggingface_hub import snapshot_download; from engine import MODEL, REVISION; snapshot_download(MODEL, revision=REVISION)'
   .venv/bin/python -c 'from engine import load_transcriber; load_transcriber(); print("Radio model ready")'
   ```

3. These dotfiles already register Radio. For a standalone install, add this line once to `~/.config/rex/init.lua`:

   ```lua
   rex.plugin({
     name = 'kahi.radio',
     module = 'plugins.radio',
     settings = { copy_on_quit = true },
   })
   ```

4. Run `rex config check` and `rex config reload`. From a Rex terminal, run `rex block new dev.kahi.radio` to open a split. With the full dotfiles, **Ctrl+B → o → r** opens a centered float targeting 64 columns × 17 rows. Radio adapts to the available space. The Navigator shortcut lives in `rex/extensions/navigator/init.lua`, not in the standalone plugin.
5. Allow microphone access when macOS asks. If the waveform stays flat, check **System Settings → Privacy & Security → Microphone** for the app running Rex Server and verify **Sound → Input**. Stop and reopen Radio after changing permissions.

## Controls

Click **↩** to exit, **Ⅱ / ▶** to pause or resume, or **⧉** to copy. In panes smaller than 17 columns or 3 rows, use the keyboard.

| Key | Action |
| --- | --- |
| Space | Pause and transcribe, or resume recording |
| y | Copy the completed transcript to the clipboard |
| c | Clear the transcript and discard pending results. Does not stop an active recording or erase the clipboard. |
| ↑ or k / ↓ or j | Scroll up / down through a long transcript |
| q | Quit Radio and stop recording. Copy the completed transcript if `copy_on_quit` is enabled. |

Set `language = 'en'` in Radio’s `settings` in `~/.config/rex/init.lua` for English, or use another supported language code. Omit `language` or set it to `'auto'` for automatic detection.

Set `copy_on_quit = false` in Radio’s `settings` in `~/.config/rex/init.lua` or omit the option to disable automatic copying for **q** and **↩**. Neither action changes the clipboard if the transcript is empty, blank, or cleared. Quit doesn't wait for pending audio, so press **Space** and wait for the text to appear before quitting if you want the latest segment.

Minimizing the pane is **not** a pause. Audio stays in memory; the worker exchanges levels and text with Rex through a private temporary directory, removed on normal exit. Close Radio before a config reload to avoid losing an uncopied transcript.

## Test without a microphone

From this directory, run `.venv/bin/python -m unittest -v`. The tests use simulated audio and a stub transcriber. The model check above verifies the real offline load separately.
