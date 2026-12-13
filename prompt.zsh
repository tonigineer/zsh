# shellcheck disable=all # ShellCheck checks sh, bash, dash and ksh, not Zsh.
# Colors are indices into the terminal's 256-color palette, as listed in
# https://gist.github.com/JBlond/2fea43a3049b38287e5e9cefc87b2124?permalink_comment_id=3892823#gistcomment-3892823
# The prompt keeps to 0 to 15, which the terminal's theme sets, so that it
# follows the theme.

# The single-quoted segments below are expanded at each prompt. gitstatus turns
# PROMPT_SUBST on as well, but without gitstatus the prompt would show them raw.
setopt PROMPT_SUBST

_p_vi_ins='%7F[%2F%7F]%f '
_p_vi_cmd='%7F[%1F%7F]%f '

typeset -g _p_vimode=$_p_vi_ins
typeset -g _p_time='%8F%D{%H:%M}%f '
typeset -g _p_userhost='%14F%n%8F:%11F%m%f '
# A negative cut leaves that many columns before the right margin (man
# zshmisc): the folder's trailing space and, in a repository, " ⌜", the
# glyph, a space and "⌟" around the segment, whose width without its color
# escapes gitstatus gives as GITSTATUS_PROMPT_LEN.
typeset -g _p_cwd='%15F%$((-(GITSTATUS_PROMPT_LEN ? GITSTATUS_PROMPT_LEN + 6 : 1)))<…<%~%<<%f '
typeset -g _p_git='${GITSTATUS_PROMPT:+ %8F⌜%9F%f $GITSTATUS_PROMPT%8F⌟%f}'
typeset -g _p_prompt='~%(?.%F{15}.%F{9}) ❯ %f'

# gitstatus_prompt_update in gitstatus.prompt.zsh keeps its colors in locals,
# as 256-color codes with no setting to change them, so _p_git_recolor maps
# them to the theme's, for clean, modified, untracked and conflicted in turn.
# A patch of the clone would be undone by update_plugins, which resets it to
# upstream's.
typeset -gA _p_git_colors=(76 12 178 11 39 13 196 9)

_p_git_recolor() {
    local from
    for from in ${(k)_p_git_colors}; do
        GITSTATUS_PROMPT=${GITSTATUS_PROMPT//\%${from}F/%${_p_git_colors[$from]}F}
    done
}

# precmd hooks run in the order they were added, and gitstatus.prompt.zsh adds
# gitstatus_prompt_update when .zshrc sources it, before this file.
autoload -Uz add-zsh-hook
add-zsh-hook precmd _p_git_recolor

build_prompt() {
    PS1="${_p_vimode}${_p_time}${_p_userhost}${_p_cwd}${_p_git}"$'\n'"${_p_prompt}"
}

# The first prompt is drawn from PS1 before zle-line-init runs.
build_prompt

# zsh-vi-mode wraps zle-line-init at the first prompt and calls this one from
# its wrapper, so it has to be defined before then.
function zle-line-init zle-keymap-select {
    case $KEYMAP in
        vicmd) _p_vimode=$_p_vi_cmd ;;
        *)     _p_vimode=$_p_vi_ins  ;;
    esac
    build_prompt
    zle reset-prompt
}

zle -N zle-line-init
zle -N zle-keymap-select
