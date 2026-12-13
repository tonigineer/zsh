# shellcheck disable=all # shellcheck checks sh, bash, dash and ksh, not zsh.
# Helpers for the test files in tests/. A test file sources this file, calls
# check once per test, and ends with `(( failures == 0 ))`. Its first argument,
# if any, runs only the tests whose name contains it.
#
# Every shell runs in script(1), whose terminal it needs: without one, zsh
# warns about MONITOR and gitstatus fails to start.

tree=${${(%):-%x}:A:h:h:h}
# .zshrc builds every path from $XDG_CONFIG_HOME/zsh, so the tree under test
# must be the zsh folder of the XDG_CONFIG_HOME it is started with.
if [[ ${tree:t} != zsh ]]; then
    print -ru2 -- "tests: the tree must be in a folder named zsh, not ${tree:t}"
    exit 2
fi
# Without plugins/, the shells under test would clone every plugin, and the
# timeout below could leave one half cloned, which load_plugin then takes for
# installed.
if [[ ! -d $tree/plugins ]]; then
    print -ru2 -- "tests: no plugins in $tree/plugins; link the real ones into a copy"
    exit 2
fi

tmp=$(mktemp -d)
trap 'rm -rf -- $tmp' EXIT

filter=${1-}
failures=0

# The config the shells start, which a test may point at a copy of the tree,
# and extra NAME=value words for their environment.
shell_tree=$tree
shell_env=()

# Runs its arguments, a command after any NAME=value words, with the
# environment of every shell under test. XDG_DATA_HOME keeps the shell away
# from the real history, and XDG_CACHE_HOME keeps its completion dump in the
# test's folder. gitstatus would look for its gitstatusd under that cache too,
# and download one, so GITSTATUS_CACHE_DIR points at the real one. EDITOR and
# VISUAL are unset, as in the user's shells, because zsh starts in vi mode
# when either names vi, which would hide a binding made in the wrong keymap.
# FZF_DEFAULT_OPTS is unset so that the user's own can't change a result.
shell_run() {
    timeout 10 env -u EDITOR -u VISUAL -u FZF_DEFAULT_OPTS \
        XDG_CONFIG_HOME=${shell_tree:h} ZDOTDIR=$shell_tree \
        XDG_DATA_HOME=$tmp/data XDG_CACHE_HOME=$tmp/cache \
        GITSTATUS_CACHE_DIR=${GITSTATUS_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/gitstatus} \
        $shell_env "$@"
}

# Types each argument as a line into an interactive shell, after its first
# prompt, and prints what the shell wrote to the file $TEST_OUT names, or a
# line saying the shell failed or hung, with a failing status. zsh-vi-mode
# starts in a precmd hook at that first prompt, so `zsh -i -c` would run the
# lines too early; they are typed ahead instead.
#
# The lines are typed in vi insert mode, where jk leaves insert mode
# (ZVM_VI_INSERT_ESCAPE_BINDKEY), so they must not contain jk. script(1)
# without -e exits 0 whatever the shell does, so a failing status comes from
# script itself or from the timeout.
typed_in_shell() {
    local out=$tmp/out code=0
    : >| $out
    print -rl -- "$@" |
        shell_run TEST_OUT=$out script -qc 'zsh -i' /dev/null >/dev/null ||
        code=$?
    if (( code )); then
        print -r -- "nothing: the shell failed or hung (status $code)"
        return $code
    fi
    print -rn -- "$(<$out)"
}

# Runs $1 in an interactive shell, after its first prompt, and prints what it
# wrote, as typed_in_shell does. The command goes in through the environment
# and runs through eval from a fixed typed line, so that it may span lines and
# contain jk.
in_shell() {
    TEST_COMMAND=$1 typed_in_shell 'eval $TEST_COMMAND >| $TEST_OUT 2>&1; exit'
}

# Copies the tree's own files to $tmp/$1/zsh, with links to the real plugins,
# and points the shells at the copy, whose plugins/ a test may then change.
copy_tree() {
    local copy=$tmp/$1/zsh p
    mkdir -p $copy/plugins
    cp $tree/.zshrc $tree/*.zsh $copy/
    for p in $tree/plugins/*(/); do
        ln -s ${p:A} $copy/plugins/${p:t}
    done
    shell_tree=$copy
}

# Starts the shells from a copy of the tree without plugins/$1, and keeps git
# from fetching it again, as on a first start without network.
copy_tree_without() {
    copy_tree without-$1
    rm $shell_tree/plugins/$1
    shell_env=(GIT_ALLOW_PROTOCOL=file GIT_TERMINAL_PROMPT=0)
}

# Runs git for a scratch repository of a test, without the user's global
# configuration, which may sign commits or ignore files, and with an identity
# of its own.
scratch_git() {
    GIT_CONFIG_GLOBAL=/dev/null git -c user.name=test -c user.email=test@example.com "$@"
}

# Prints what an interactive shell prints while it starts, with the zsh
# options given as arguments.
start_output() {
    shell_run script -qc "zsh $* -i -c exit" /dev/null | tr -d '\r'
}

# check <name> <expected output> <command…>: runs the command in this script
# and compares what it prints. Its exit status is ignored, since a filter
# such as `grep -v` exits 1 exactly when nothing is left, which passes.
check() {
    local name=$1 want=$2 got
    [[ -z $filter || $name == *$filter* ]] || return 0
    got=$("${@:3}") || true
    if [[ $got == $want ]]; then
        print -r -- "ok    $name"
    else
        print -r -- "FAIL  $name"
        print -r -- "      want: $want"
        print -r -- "      got:  $got"
        (( ++failures ))
    fi
}

# skip <name> <reason>: names a test that can't run on this machine, and why.
skip() {
    [[ -z $filter || $1 == *$filter* ]] || return 0
    print -r -- "skip  $1: $2"
}
