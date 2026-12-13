#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# The completion system, as an interactive shell of this tree has it.
#
# Usage: zsh tests/completion.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

check "the completion system is loaded" \
    'compdef: function' in_shell 'whence -w compdef'

check "tab completion knows git's subcommands" \
    _git in_shell 'print -r -- ${_comps[git]-}'

# The shells under test search the fpath zsh is built with, as this one does.
if [[ -n $(print -r -- $^fpath/_yazi(N)) ]]; then
    check "y completes as yazi does" \
        _yazi in_shell 'print -r -- ${_comps[y]-}'
else
    skip "y completes as yazi does" "yazi has no completion in fpath"
fi

check "the completion cache lives under XDG_CACHE_HOME" \
    $tmp/cache/zsh/zcompdump-$ZSH_VERSION \
    in_shell 'print -r -- $XDG_CACHE_HOME/zsh/zcompdump-$ZSH_VERSION(N)'

check "matching ignores case" \
    'm:{a-zA-Z}={A-Za-z}' in_shell 'zstyle -s ":completion:*" matcher-list v; print -r -- $v'

check "the completion menu is selectable" \
    select in_shell 'zstyle -s ":completion:*" menu v; print -r -- $v'

(( failures == 0 ))
