#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# The zsh files, as editors that run ShellCheck on them see them.
#
# Usage: zsh tests/shellcheck.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# Run without --shell, shellcheck reports SC1071 on a zsh shebang and SC2148
# on a file without one, so any file missing the directive is named. With
# --shell=bash, a file without it that bash happens to parse would pass.
reported() {
    local f
    for f in $tree/.zshrc $tree/*.zsh(N) $tree/tests/*.zsh(N) \
        $tree/tests/lib/*.zsh(N); do
        [[ -z $(shellcheck --format=gcc $f 2>&1) ]] || print -r -- ${f#$tree/}
    done
}

if (( $+commands[shellcheck] )); then
    check "shellcheck reports nothing on any zsh file" '' reported
else
    skip "shellcheck reports nothing on any zsh file" \
        "shellcheck isn't installed"
fi

(( failures == 0 ))
