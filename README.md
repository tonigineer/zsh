# Zsh configuration

A lightweight, plugin-based Zsh setup without [oh-my-zsh](https://ohmyz.sh/).
Plugins bootstrap automatically on first launch.
Part of my [dotfiles](https://github.com/tonigineer/dotfiles).

## Features

- **Auto-suggestions** — Inline suggestions from history and completions, accepted with `Ctrl+Space`
- **Syntax highlighting** — Real-time command validation
- **Vi mode** — `jk` to escape insert mode
- **Git status** — Branch and dirty-state in prompt via [gitstatus](https://github.com/romkatv/gitstatus)
- **Yazi integration** — `y` wrapper changes directory on quit
- **History** — 10,000 entries shared between sessions, in `~/.local/share/zsh/history` (or under `$XDG_DATA_HOME`); a command typed with a leading space is not saved

## Prompt

Two-line prompt with an active vi-mode indicator (insert vs. command).
Built with `zle-line-init` and `zle-keymap-select` redraw hooks.
Uses the terminal's colors 0 to 15, so it follows the terminal's color scheme.

## Requirements

- Zsh 5.0+
- Git (for plugin bootstrapping)
- A [Nerd Font](https://www.nerdfonts.com/) for the prompt's vi-mode and git glyphs
- Optional: [Yazi](https://github.com/sxyazi/yazi) for the file-manager wrapper

## File layout

| File | Purpose |
|------|---------|
| `.zshrc` | Entry point: plugins, history, key bindings, utilities |
| `prompt.zsh` | Prompt builder and zle redraw widgets |
| `tests/` | Tests, a file per topic, on the helpers in `tests/lib/shell.zsh`: `zsh tests/<topic>.zsh` |
| `plugins/` | Plugin clones, made on first run and ignored by git |

## Installation

```sh
git clone https://github.com/tonigineer/zsh.git ~/.config/zsh
ln -s ~/.config/zsh/.zshrc ~/.zshrc
```

Start a new shell. The four plugins clone and load on first run.
