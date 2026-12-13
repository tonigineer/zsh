#!/usr/bin/env zsh
# Key bindings, as an interactive shell of this tree has them once its first
# prompt is up.
#
# The tests read the bindings rather than press the keys: zsh-autosuggestions
# fetches no suggestion while typed-ahead keys are pending, so a key that
# accepts one could only be tested with a timed pause.
#
# Usage: zsh tests/keys.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

check "ctrl-space accepts the suggestion in vi insert mode" \
    '"^@" autosuggest-accept' in_shell "bindkey -M viins '^ '"

# The widget is looked up in ZSH_AUTOSUGGEST_ACCEPT_WIDGETS rather than named,
# so that a zsh-vi-mode which binds Ctrl+F to another accepting widget passes.
check "ctrl-f accepts the suggestion in vi insert mode" accepts in_shell '
    w=$(bindkey -M viins "^F")
    w=${w##* }
    if (( ${ZSH_AUTOSUGGEST_ACCEPT_WIDGETS[(Ie)$w]} )); then
        print accepts
    else
        print "runs $w, which accepts no suggestion"
    fi'

(( failures == 0 ))
