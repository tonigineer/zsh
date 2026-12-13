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
# from the real history. EDITOR and VISUAL are unset, as in the user's shells,
# because zsh starts in vi mode when either names vi, which would hide a
# binding made in the wrong keymap.
shell_run() {
    timeout 10 env -u EDITOR -u VISUAL XDG_CONFIG_HOME=${shell_tree:h} \
        ZDOTDIR=$shell_tree XDG_DATA_HOME=$tmp/data $shell_env "$@"
}

# Runs $1 in an interactive shell, after its first prompt, and prints what it
# wrote, or a line saying the shell failed or hung, with a failing status.
# zsh-vi-mode starts in a precmd hook at that first prompt, so `zsh -i -c`
# would run the command too early; it is typed ahead instead.
#
# The command and the output's path go in through the environment, and the
# typed line is fixed: it is typed in vi insert mode, where jk leaves insert
# mode (ZVM_VI_INSERT_ESCAPE_BINDKEY), and a newline runs what came before it.
# script(1) without -e exits 0 whatever the shell does, so a failing status
# comes from script itself or from the timeout.
in_shell() {
    local out=$tmp/out code=0
    : >| $out
    print -r -- 'eval $TEST_COMMAND >| $TEST_OUT 2>&1; exit' |
        shell_run TEST_COMMAND=$1 TEST_OUT=$out script -qc 'zsh -i' /dev/null \
        >/dev/null || code=$?
    if (( code )); then
        print -r -- "nothing: the shell failed or hung (status $code)"
        return $code
    fi
    print -rn -- "$(<$out)"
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
