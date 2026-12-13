#!/usr/bin/env zsh
# Key bindings, as an interactive shell of this tree has them once its first
# prompt is up. zsh-vi-mode sets up its keymaps in a precmd hook at that first
# prompt, so `zsh -i -c` would see the bindings before it has run; the shell is
# driven through script(1) instead, with its command typed ahead.
#
# The tests read the bindings rather than press the keys: zsh-autosuggestions
# fetches no suggestion while typed-ahead keys are pending, so a key that
# accepts one could only be tested with a timed pause.
#
# Usage: zsh tests/keys.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset

filter=${1-}

tree=${0:A:h:h}
# .zshrc builds every path from $XDG_CONFIG_HOME/zsh, so the tree under test
# must be the zsh folder of the XDG_CONFIG_HOME it is started with.
if [[ ${tree:t} != zsh ]]; then
    print -ru2 -- "tests/keys.zsh: the tree must be in a folder named zsh, not ${tree:t}"
    exit 2
fi
# Without plugins/, the shell under test would clone every plugin, and the
# timeout below could leave one half cloned, which load_plugin then takes for
# installed.
if [[ ! -d $tree/plugins ]]; then
    print -ru2 -- "tests/keys.zsh: no plugins in $tree/plugins; link the real ones into a copy"
    exit 2
fi

tmp=$(mktemp -d)
trap 'rm -rf -- $tmp' EXIT

# Runs $1 in an interactive shell of the tree, after its first prompt, and
# prints what it wrote. XDG_DATA_HOME keeps the shell away from the real
# history. EDITOR and VISUAL are unset, as in the user's shells, because zsh
# starts in vi mode when either names vi, which would hide a binding made in
# the wrong keymap.
#
# The command and the output's path go in through the environment, and the
# typed line is fixed: it is typed in vi insert mode, where jk leaves insert
# mode (ZVM_VI_INSERT_ESCAPE_BINDKEY), and a newline runs what came before it.
in_shell() {
    local out=$tmp/out
    : >| $out
    print -r -- 'eval $KEYS_TEST_COMMAND >| $KEYS_TEST_OUT 2>&1; exit' |
        env -u EDITOR -u VISUAL XDG_CONFIG_HOME=${tree:h} ZDOTDIR=$tree \
        XDG_DATA_HOME=$tmp KEYS_TEST_COMMAND=$1 KEYS_TEST_OUT=$out \
        timeout 10 script -qc 'zsh -i' /dev/null >/dev/null || return
    print -rn -- "$(<$out)"
}

failures=0

# check <name> <output wanted> <command>
check() {
    local name=$1 want=$2 got
    [[ -z $filter || $name == *$filter* ]] || return 0
    got=$(in_shell $3) || got="nothing: the shell failed or hung (status $?)"
    if [[ $got == $want ]]; then
        print -r -- "ok    $name"
    else
        print -r -- "FAIL  $name"
        print -r -- "      want: $want"
        print -r -- "      got:  $got"
        (( ++failures ))
    fi
}

check "ctrl-space accepts the suggestion in vi insert mode" \
    '"^@" autosuggest-accept' "bindkey -M viins '^ '"

# The widget is looked up in ZSH_AUTOSUGGEST_ACCEPT_WIDGETS rather than named,
# so that a zsh-vi-mode which binds Ctrl+F to another accepting widget passes.
check "ctrl-f accepts the suggestion in vi insert mode" accepts '
    w=$(bindkey -M viins "^F")
    w=${w##* }
    if (( ${ZSH_AUTOSUGGEST_ACCEPT_WIDGETS[(Ie)$w]} )); then
        print accepts
    else
        print "runs $w, which accepts no suggestion"
    fi'

(( failures == 0 ))
