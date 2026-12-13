# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.

ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"

# ── Sourcing ──────────────────────────────────────────────────────────────────

# ~/.cargo/env and the line for ~/.cargo/bin below both add that folder, and a
# nested shell adds every folder again. -U goes on both names, since it acts
# only on assignments to the name it is set on (man zshbuiltins).
typeset -U PATH path

[[ -f ~/.cargo/env ]] && source ~/.cargo/env
[[ -f ~/.bash_aliases ]] && source ~/.bash_aliases

[[ -d "$HOME/.local/bin" ]] && PATH="$HOME/.local/bin:$PATH"
[[ -d "$HOME/.cargo/bin" ]] && PATH="$HOME/.cargo/bin:$PATH"

# ── Utilities ─────────────────────────────────────────────────────────────────

# Its status is 1 when the plugin is missing and can't be cloned, or has no
# file to source, so that the settings block after it can be skipped.
function load_plugin() {
    local repo="$1" autoload="$2"
    local plugin="${repo##*/}"
    local dir="$ZDOTDIR/plugins/$plugin"

    if [[ ! -d "$dir" ]]; then
        git clone --depth=1 "https://github.com/$repo.git" "$dir"

        if (($? != 0)); then
            echo "load_plugin: failed to clone $repo" >&2
            return 1
        fi
    fi

    if [[ "$autoload" == "." ]]; then
        local file
        # The first file found is the plugin's entry point. A plugin with both
        # sources its .zsh from its .plugin.zsh, so sourcing both would load it
        # twice.
        for file in "$plugin.plugin.zsh" "$plugin.zsh"; do
            [[ -f "$dir/$file" ]] && {
                source "$dir/$file"
                break
            }
        done
    fi
}

# The clones are this config's own copies, so each is reset to what was
# fetched rather than pulled: a local change, such as the color patch an older
# load_plugin wrote into gitstatus, is dropped instead of merged or blocking.
function update_plugins() {
    local dir plugin old new failed=0
    # In a folder that isn't a clone, git would find this config's own
    # repository above it, and reset that.
    local -x GIT_CEILING_DIRECTORIES="$ZDOTDIR/plugins"

    for dir in "$ZDOTDIR"/plugins/*(N/); do
        plugin="${dir:t}"
        old="$(git -C "$dir" rev-parse --short HEAD)"

        if git -C "$dir" fetch --quiet --depth=1 origin &&
            git -C "$dir" reset --quiet --hard FETCH_HEAD; then
            new="$(git -C "$dir" rev-parse --short HEAD)"
            if [[ "$new" == "$old" ]]; then
                echo "$plugin $old (up to date)"
            else
                echo "$plugin $old -> $new"
            fi
        else
            echo "update_plugins: $plugin failed" >&2
            failed=1
        fi
    done

    echo "Start a new shell to load the new versions."
    return $failed
}

# ── Completion ────────────────────────────────────────────────────────────────

# Before the plugins, since zsh-syntax-highlighting must be sourced after
# compinit on Zsh 5.2 and older (its README.md).
() {
    local cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
    [[ -d "$cache" ]] || mkdir -p "$cache"

    # compinit redefines menu-select only if zsh/complist is loaded before it
    # (man zshcompsys).
    zmodload zsh/complist
    autoload -Uz compinit
    # Without -d the dump would go into $ZDOTDIR, which is this repo. The
    # version in its name keeps a dump made by another zsh from being read.
    compinit -d "$cache/zcompdump-$ZSH_VERSION"

    zstyle ':completion:*' menu select
    zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
    zstyle ':completion:*' use-cache on
    zstyle ':completion:*' cache-path "$cache/zcompcache"
}

# ── Plugins ───────────────────────────────────────────────────────────────────

load_plugin zsh-users/zsh-autosuggestions . &&
    {
        ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=7"
        ZSH_AUTOSUGGEST_STRATEGY=(history completion)
        # A binding without -M lands in the main keymap, which is emacs unless
        # $EDITOR or $VISUAL names vi, until zsh-vi-mode makes viins the main
        # keymap at the first prompt. zsh-vi-mode copies such bindings into
        # viins only since 3eef8da (2026-12-10), and the clone here may
        # predate it.
        bindkey -M viins '^ ' autosuggest-accept
    }

load_plugin jeffreytse/zsh-vi-mode . &&
    {
        ZVM_VI_INSERT_ESCAPE_BINDKEY='jk'
    }

# gitstatus.prompt.zsh sources gitstatus.plugin.zsh itself, so a "." here would
# source it twice.
load_plugin romkatv/gitstatus &&
    {
        source "$ZDOTDIR/plugins/gitstatus/gitstatus.prompt.zsh"
    }

# This stays the last plugin sourced, as its INSTALL.md requires: its hook must
# run after every other hook that changes the command line, and hooks run in the
# order they were added (its README.md).
load_plugin zsh-users/zsh-syntax-highlighting . &&
    {
        ZSH_HIGHLIGHT_STYLES[path]=none
        ZSH_HIGHLIGHT_STYLES[path_prefix]=none
    }

# ── fzf integration ───────────────────────────────────────────────────────────

if (($+commands[fzf])); then
    # fzf's 16-color scheme draws the current line in color 15 on a color-8
    # bar, unreadable in a light theme, so bg+:-1 leaves the bar out. It goes
    # first, so that the user's own options override it, and only once, since
    # a nested shell inherits it. fzf is a child process, hence the export.
    [[ "$FZF_DEFAULT_OPTS" == *"--color=16,bg+:-1"* ]] ||
        export FZF_DEFAULT_OPTS="--color=16,bg+:-1${FZF_DEFAULT_OPTS:+ $FZF_DEFAULT_OPTS}"

    # zsh-vi-mode builds its keymaps at the first prompt and replaces the keys
    # bound before it, so fzf's wait for it (zsh-vi-mode's README.md, "Execute
    # Extra Commands").
    if (($+functions[zvm_init])); then
        zvm_after_init_commands+=('source <(fzf --zsh)')
    else
        source <(fzf --zsh)
    fi
fi

# ── Yazi file manager integration ─────────────────────────────────────────────

function y() {
    local tmp cwd
    tmp="$(mktemp -t "yazi-cwd.XXXXXX")"

    # The file goes right after it is read, not in a trap: a function's EXIT
    # trap runs once its locals are gone, so its $tmp would be the caller's,
    # and INT and TERM traps would stay in the shell. Ctrl+C reaches yazi
    # alone, which runs in a process group of its own.
    yazi "$@" --cwd-file="$tmp"
    cwd="$(< "$tmp")"
    rm -f -- "$tmp"

    # An if rather than &&: a failed test as the last command would be y's
    # status, and turn the prompt red when Yazi quits where it started.
    if [[ -n "$cwd" && "$cwd" != "$PWD" ]]; then
        builtin cd -- "$cwd"
    fi
}

# compdef prints an error at every start for a command without a completion,
# as yazi is when it isn't installed.
(($+_comps[yazi])) && compdef y=yazi

# ── Options ───────────────────────────────────────────────────────────────────

setopt INTERACTIVE_COMMENTS

# ── History ───────────────────────────────────────────────────────────────────

HISTFILE="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/history"
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}"

# HISTSIZE above SAVEHIST leaves room for HIST_EXPIRE_DUPS_FIRST, which
# otherwise acts like HIST_IGNORE_ALL_DUPS once the history is full
# (man zshoptions).
HISTSIZE=12000
SAVEHIST=10000

setopt SHARE_HISTORY
setopt HIST_EXPIRE_DUPS_FIRST
setopt EXTENDED_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE

# ── Prompt ────────────────────────────────────────────────────────────────────

source "$ZDOTDIR/prompt.zsh"
