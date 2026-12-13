#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# update_plugins, on stand-in plugins cloned from scratch repositories. The
# real plugins/ is never touched.
#
# Usage: zsh tests/plugins.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# GIT_ALLOW_PROTOCOL keeps a fetch from going past the stand-ins' file://.
shell_env=(GIT_ALLOW_PROTOCOL=file GIT_CONFIG_GLOBAL=/dev/null)

# one_commit <folder>: makes a repository whose one commit holds file, reading
# one.
one_commit() {
    mkdir -p $1
    scratch_git -C $1 init -q -b main
    print one >| $1/file
    scratch_git -C $1 add file
    scratch_git -C $1 commit -q -m one
}

# stand_ins <folder>: makes a repository with one commit for each of alpha and
# beta in <folder>/remote, clones each as load_plugin clones into
# <folder>/zsh/plugins, then adds a second commit to each repository.
stand_ins() {
    local p
    for p in alpha beta; do
        one_commit $1/remote/$p
        GIT_ALLOW_PROTOCOL=file scratch_git clone -q --depth=1 \
            file://$1/remote/$p $1/zsh/plugins/$p
        print two >| $1/remote/$p/file
        scratch_git -C $1/remote/$p commit -q -am two
    done
}

# short <repository> <revision>
short() {
    scratch_git -C $1 rev-parse --short $2
}

# update_in <folder> <command>: runs update_plugins on the stand-ins in
# <folder>, then the command, in a shell of this tree.
update_in() {
    STAND_INS=$1/zsh in_shell "ZDOTDIR=\$STAND_INS update_plugins ${2-}"
}

r=$tmp/newest/remote
stand_ins $tmp/newest
check "update_plugins brings each plugin to its remote's newest commit" \
    "alpha $(short $r/alpha HEAD~) -> $(short $r/alpha HEAD)
beta $(short $r/beta HEAD~) -> $(short $r/beta HEAD)
Start a new shell to load the new versions." \
    update_in $tmp/newest

stand_ins $tmp/local
print mine >| $tmp/local/zsh/plugins/alpha/file
check "update_plugins drops a local change to a plugin's files" \
    two update_in $tmp/local '>/dev/null; print -r -- "$(<$STAND_INS/plugins/alpha/file)"'

# alpha comes first, so that beta shows the loop going on past a failure.
# Standard error also holds git's own words on why the fetch failed.
r=$tmp/gone/remote
stand_ins $tmp/gone
rm -rf $r/alpha
check "update_plugins names a plugin it can't fetch" \
    "status 1
update_plugins: alpha failed
beta $(short $r/beta HEAD)" \
    update_in $tmp/gone '>/dev/null 2>| $STAND_INS/err; print "status $?"; grep "^update_plugins:" $STAND_INS/err; print -r -- "beta $(git -C $STAND_INS/plugins/beta rev-parse --short HEAD)"'

# The config is a clone itself, as this tree is, with a change of its own, and
# plugins/ holds a folder that isn't a clone, in which git would find the
# config's repository.
c=$tmp/walk-up
one_commit $c/remote
GIT_ALLOW_PROTOCOL=file scratch_git clone -q file://$c/remote $c/zsh
print mine >| $c/zsh/file
mkdir -p $c/zsh/plugins/plain
check "update_plugins leaves the config's own repository alone" \
    "update_plugins: plain failed
mine" \
    update_in $c '>/dev/null 2>| $STAND_INS:h/err; grep "^update_plugins:" $STAND_INS:h/err; print -r -- "$(<$STAND_INS/file)"'

(( failures == 0 ))
