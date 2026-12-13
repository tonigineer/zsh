#!/usr/bin/env zsh
# shellcheck disable=all # shellcheck checks sh, bash, dash and ksh, not zsh.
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

fzf_tests=(
    "ctrl-r searches history with fzf"
    "ctrl-t inserts a file with fzf"
    "alt-c changes into a folder with fzf"
    "fzf's colors without a bar come before the user's options, once in a nested shell"
)
if (( $+commands[fzf] )); then
    check $fzf_tests[1] '"^R" fzf-history-widget' in_shell "bindkey -M viins '^R'"
    check $fzf_tests[2] '"^T" fzf-file-widget' in_shell "bindkey -M viins '^T'"
    check $fzf_tests[3] '"^[c" fzf-cd-widget' in_shell "bindkey -M viins '\ec'"

    # The nested shell inherits what its parent exported, which already holds
    # the colors.
    shell_env=(FZF_DEFAULT_OPTS=--height=40%)
    check $fzf_tests[4] '--color=16,bg+:-1 --height=40%' \
        in_shell 'zsh -i -c "print -r -- \$FZF_DEFAULT_OPTS"'
    shell_env=()
else
    for t in $fzf_tests; do
        skip $t "fzf isn't installed"
    done
fi

(( failures == 0 ))
