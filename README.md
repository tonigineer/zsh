# Zsh configuration

A lightweight, plugin-based Zsh setup without [oh-my-zsh](https://ohmyz.sh/).
Plugins bootstrap automatically on first launch.
Part of my [dotfiles](https://github.com/tonigineer/dotfiles).

## Features

- **Auto-suggestions** — Inline suggestions from history and completions, drawn in the terminal's color 7 and accepted with `Ctrl+Space`, via [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- **Syntax highlighting** — Real-time command validation via [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- **Vi mode** — `jk` to escape insert mode, via [zsh-vi-mode](https://github.com/jeffreytse/zsh-vi-mode)
- **Completion** — `Tab` opens a menu to select from, and matching ignores case; the completion files go into `~/.cache/zsh` (or under `$XDG_CACHE_HOME`)
- **fzf integration** — `Ctrl+R` searches the history, `Ctrl+T` inserts files and folders, `Alt+C` changes into a folder, and `**` followed by `Tab` completes with fzf, all in insert mode; fzf uses the terminal's 16 colors without a bar behind the current line, unless `FZF_DEFAULT_OPTS` sets its own; set up only when fzf is installed
- **Git status** — Branch and dirty-state in prompt via [gitstatus](https://github.com/romkatv/gitstatus)
- **Yazi integration** — `y` runs Yazi and changes to the folder it quit in, and completes as `yazi` does
- **History** — 10,000 entries shared between sessions, in `~/.local/share/zsh/history` (or under `$XDG_DATA_HOME`); a command typed with a leading space is not saved
- **Comments** — A `#` typed at the prompt starts a comment
- **Plugin updates** — Only by hand: `update_plugins` resets each plugin to the newest commit of its repository, dropping local changes, and prints one line per plugin; a new shell loads the new versions

## Prompt

Two-line prompt.
The first line shows a vi-mode indicator (insert vs. command), the time, the user and host, the folder, shortened from the left to fit the line, and the git status.
The `❯` on the second line turns red after a command that failed.
Built with `zle-line-init` and `zle-keymap-select` redraw hooks.
Uses the terminal's colors 0 to 15, so it follows the terminal's color scheme.
gitstatus' own colors are mapped to these before each prompt, without patching its clone.

## Requirements

- Zsh 5.1+
- Git (to clone and update the plugins)
- A [Nerd Font](https://www.nerdfonts.com/) for the prompt's vi-mode and git glyphs
- Optional: [fzf](https://github.com/junegunn/fzf) 0.48+ for its key bindings and completion
- Optional: [Yazi](https://github.com/sxyazi/yazi) for the file-manager wrapper

## File layout

| File | Purpose |
|------|---------|
| `.zshrc` | Entry point: plugins, completion, key bindings, history, utilities |
| `prompt.zsh` | Prompt builder, gitstatus' color map and zle redraw widgets |
| `tests/` | Tests, a file per topic, on the helpers in `tests/lib/shell.zsh`: `zsh tests/<topic>.zsh` |
| `plugins/` | Plugin clones, made on first run and ignored by git |

## Installation

```sh
git clone https://github.com/tonigineer/zsh.git ~/.config/zsh
ln -s ~/.config/zsh/.zshrc ~/.zshrc
```

Start a new shell. The four plugins clone and load on first run, and gitstatus downloads its `gitstatusd` binary into `~/.cache/gitstatus` (or under `$XDG_CACHE_HOME`).
