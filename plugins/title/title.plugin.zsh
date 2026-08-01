# title — keep the terminal/tab title useful: the directory when idle, the
# running command while something is running.

[[ $TERM == (dumb|linux) ]] && return 0

: ${OMX_TITLE_IDLE:='%1~'}          # prompt escapes are expanded
: ${OMX_TITLE_RUNNING:='%1~: %s'}   # %s is replaced by the command

_omx_set_title() {
  local text
  text=${(%)1}
  case $TERM in
    (screen*|tmux*) print -n "\ek${text}\e\\" ;;
    (xterm*|rxvt*|alacritty*|ghostty*|wezterm*|foot*|vte*|kitty*|contour*|*256color)
                    print -n "\e]0;${text}\a" ;;
    (*)             print -n "\e]0;${text}\a" ;;
  esac
}

_omx_title_precmd() { _omx_set_title $OMX_TITLE_IDLE }

_omx_title_preexec() {
  local cmd=${2}
  # Trim to something that fits in a tab.
  (( ${#cmd} > 40 )) && cmd="${cmd[1,40]}…"
  _omx_set_title "${OMX_TITLE_RUNNING//\%s/${cmd//\%/%%}}"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd  _omx_title_precmd
add-zsh-hook preexec _omx_title_preexec
