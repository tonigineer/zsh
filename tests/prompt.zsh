#!/usr/bin/env zsh
# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# The prompt, in a scratch repository.
#
# Usage: zsh tests/prompt.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# The copy's gitstatus gets upstream's gitstatus.prompt.zsh, since the real
# clone may still hold the color patch an older load_plugin wrote into that
# file, with which the colors would pass whatever the prompt does. The real
# clone isn't touched.
copy_tree upstream-gitstatus
gitstatus=$shell_tree/plugins/gitstatus
rm $gitstatus
mkdir $gitstatus
for f in $tree/plugins/gitstatus/*; do
    [[ ${f:t} == gitstatus.prompt.zsh ]] || ln -s ${f:A} $gitstatus/${f:t}
done
git -C $tree/plugins/gitstatus show HEAD:gitstatus.prompt.zsh >| $gitstatus/gitstatus.prompt.zsh
shell_env=(GIT_CONFIG_GLOBAL=/dev/null)

# A repository on main, in a merge with a conflict, and with a modified and an
# untracked file, so that its git segment holds all four of gitstatus' colors:
# clean, conflicted, modified and untracked.
repo=$tmp/repo
deep=$repo/aaaaaaaaaa/bbbbbbbbbb/cccccccccc/dddddddddd/eeeeeeeeee
mkdir -p $deep
scratch_git -C $repo init -q -b main
print one >| $repo/conflicted
print one >| $repo/modified
scratch_git -C $repo add conflicted modified
scratch_git -C $repo commit -q -m one
scratch_git -C $repo checkout -q -b other
print other >| $repo/conflicted
scratch_git -C $repo commit -q -am other
scratch_git -C $repo checkout -q main
print main >| $repo/conflicted
scratch_git -C $repo commit -q -am main
scratch_git -C $repo merge -q other >/dev/null || true
print two >| $repo/modified
print new >| $repo/untracked

# in_shell_at <folder> <command>: the shell starts in the folder, so that the
# precmd hooks of its first prompt fill the git segment there.
in_shell_at() {
    cd $1 && in_shell $2
}

check "the git segment uses the theme's colors" '9 11 12 13' \
    in_shell_at $repo 'print -r -- $GITSTATUS_PROMPT | grep -oE "%[0-9]+F" | tr -d %F | sort -nu | paste -sd " "'

# On a line of 60 columns, $deep is long enough to be cut.
first_line_width='COLUMNS=60; l=$(print -rP -- $PS1 | head -n1 | sed "s/\x1b\[[0-9;]*m//g"); print -r -- ${(m)#l}'

check "the folder is cut only as far as the line needs" 60 \
    in_shell_at $deep $first_line_width

# Without gitstatus, its segment is empty and the cut keeps the folder's
# trailing space, but only if the prompt still expands its segments.
copy_tree_without gitstatus
check "without gitstatus the folder is cut only as far as the line needs" 60 \
    in_shell_at $deep $first_line_width

(( failures == 0 ))
