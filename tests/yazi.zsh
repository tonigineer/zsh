#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# y(), with a stub yazi that quits in a known folder.
#
# Usage: zsh tests/yazi.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

mkdir -p $tmp/bin $tmp/quit-here $tmp/tmpdir
# Like yazi 26.9.1, the stub writes the folder it quit in to the file that
# --cwd-file names.
print -r -- '#!/bin/sh
for a; do case $a in --cwd-file=*) printf %s "$QUIT_IN" > "${a#--cwd-file=}";; esac; done' >| $tmp/bin/yazi
chmod +x $tmp/bin/yazi
shell_env=(STUB_BIN=$tmp/bin QUIT_IN=$tmp/quit-here TMPDIR=$tmp/tmpdir)

# .zshrc puts ~/.local/bin and ~/.cargo/bin before the PATH the shell starts
# with, where a yazi installed by cargo would come before the stub, so the
# stub goes first once .zshrc has run.
in_shell_with_stub() {
    in_shell "path=(\$STUB_BIN \$path); $1"
}

check "y changes to the folder yazi quit in" \
    $tmp/quit-here in_shell_with_stub 'y; print -r -- $PWD'
check "y leaves no signal trap in the shell" \
    '' in_shell_with_stub 'y; trap'
check "y removes its temporary file" \
    '' in_shell_with_stub 'y; print -r -- $TMPDIR/yazi-cwd.*(N)'
check "y leaves the file a global tmp names alone" \
    kept in_shell_with_stub 'tmp=$QUIT_IN/precious; print keep >| $tmp; y; [[ -e $tmp ]] && print kept || print deleted'
check "y succeeds when yazi quits in the folder it started in" \
    0 in_shell_with_stub 'QUIT_IN=$PWD; y; print -r -- $?'
check "y succeeds when yazi names no folder" \
    0 in_shell_with_stub 'QUIT_IN=; y; print -r -- $?'
check "y fails when the folder yazi quit in is gone" \
    1 in_shell_with_stub 'QUIT_IN=$QUIT_IN/gone; y 2>/dev/null; print -r -- $?'

(( failures == 0 ))
