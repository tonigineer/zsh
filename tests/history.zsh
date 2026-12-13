#!/usr/bin/env zsh
# The history settings.
#
# Usage: zsh tests/history.zsh [part of a test's name]

emulate -L zsh
setopt err_return no_unset
source ${0:A:h}/lib/shell.zsh

# man zshoptions, HIST_EXPIRE_DUPS_FIRST: without HISTSIZE above SAVEHIST, the
# option behaves like HIST_IGNORE_ALL_DUPS once the history is full.
check "the history has room to expire duplicates first" \
    room in_shell '(( HISTSIZE > SAVEHIST )) && print room || print "HISTSIZE $HISTSIZE, SAVEHIST $SAVEHIST"'

(( failures == 0 ))
