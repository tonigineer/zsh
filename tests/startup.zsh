#!/usr/bin/env zsh
# Start-up: what .zshrc sources, and what it does without a plugin.
#
# Usage: zsh tests/startup.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# The plugin files sourced more than once at start-up, from SOURCE_TRACE,
# which prints the path of every file sourced.
sourced_twice() {
    start_output -o sourcetrace | grep -o '/plugins/[^ :]*' | sort | uniq -d
}

check "each plugin is sourced once" '' sourced_twice

# Starts the shells from a copy of the tree without plugins/$1, and keeps git
# from fetching it again, as on a first start without network.
copy_tree_without() {
    local copy=$tmp/without-$1/zsh p
    mkdir -p $copy/plugins
    cp $tree/.zshrc $tree/*.zsh $copy/
    for p in $tree/plugins/*(/); do
        [[ ${p:t} == $1 ]] || ln -s ${p:A} $copy/plugins/${p:t}
    done
    shell_tree=$copy
    shell_env=(GIT_ALLOW_PROTOCOL=file GIT_TERMINAL_PROMPT=0)
}

# What the start-up prints besides git's and load_plugin's own words about
# the failed clone.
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
