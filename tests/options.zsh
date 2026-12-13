#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# The shell's options and settings outside the plugins and the prompt.
#
# Usage: zsh tests/options.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# The nested shell starts with the PATH its parent built, which holds every
# folder .zshrc adds, and adds them again.
check "PATH holds each folder once in a nested shell" \
    '' in_shell 'zsh -i -c "print -rl -- \$path" | sort | uniq -d'

check "suggestions are drawn in the theme's color 7" \
    fg=7 in_shell 'print -r -- $ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE'

# Typed rather than run through in_shell, since eval takes # for a comment
# even without INTERACTIVE_COMMENTS. The redirection comes first, where the
# comment can't take it along, and catches only the command's output, not the
# cursor shapes zsh-vi-mode writes to standard output at each prompt.
check "a comment typed at the prompt is ignored" \
    a typed_in_shell '>| $TEST_OUT print a # b' 'exit'

(( failures == 0 ))
