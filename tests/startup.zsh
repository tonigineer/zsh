#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# Start-up: what .zshrc sources, and what it does without a plugin.
#
# Usage: zsh tests/startup.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# SOURCE_TRACE prints the path of every file sourced.
sourced_twice() {
    start_output -o sourcetrace | grep -o '/plugins/[^ :]*' | sort | uniq -d
}

check "each plugin is sourced once" '' sourced_twice

# Prints what the start-up prints besides git's and load_plugin's own words
# about the failed clone.
other_start_output() {
    start_output | grep -v -e '^Cloning into ' -e '^fatal: ' -e '^load_plugin: failed to clone '
}

for plugin in $tree/plugins/*(/:t); do
    copy_tree_without $plugin
    check "without $plugin the rest of .zshrc runs" \
        "y function, history in $tmp/data/zsh/history, prompt" \
        in_shell 'w=$(whence -w y); print -rn -- "y ${w#y: }, history in $HISTFILE, "; [[ $PS1 == *%D\{%H:%M\}* ]] && print prompt || print no prompt'
    check "without $plugin the start-up names only the failed clone" \
        '' other_start_output
done
shell_tree=$tree
shell_env=()

(( failures == 0 ))
