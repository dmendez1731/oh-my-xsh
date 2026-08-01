# omx — the default theme.
#
#   ~/code/project  main ✚2 ⇡1                              3.4s  14:22
#   ❯ _
#
# Two lines, so a long path never squeezes what you are typing. The right
# side is dropped from previous prompts (transient_rprompt), keeping scrollback
# clean.

source $OMX_DIR/lib/git-info.zsh

: ${OMX_PROMPT_DURATION_MIN:=2}   # seconds before the duration is shown
: ${OMX_PROMPT_NEWLINE:=1}        # blank line between commands
: ${OMX_PROMPT_CLOCK:=1}

setopt prompt_subst
setopt transient_rprompt

typeset -gF _omx_cmd_start=0
typeset -gF _omx_cmd_elapsed=0

_omx_timer_preexec() { _omx_cmd_start=$EPOCHREALTIME }
_omx_timer_precmd() {
  if (( _omx_cmd_start > 0 )); then
    _omx_cmd_elapsed=$(( EPOCHREALTIME - _omx_cmd_start ))
    _omx_cmd_start=0
  else
    _omx_cmd_elapsed=0
  fi
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec _omx_timer_preexec
add-zsh-hook precmd  _omx_timer_precmd

# 4230.7 -> 1h10m30s, 3.42 -> 3.4s
_omx_fmt_duration() {
  local -F secs=$1
  local -i s=$secs        # assigning a float to an integer truncates it
  if   (( s >= 3600 )); then printf '%dh%dm%ds' $(( s / 3600 )) $(( (s % 3600) / 60 )) $(( s % 60 ))
  elif (( s >= 60 ));   then printf '%dm%ds' $(( s / 60 )) $(( s % 60 ))
  else                       printf '%.1fs' $secs
  fi
}

_omx_duration_segment() {
  (( _omx_cmd_elapsed >= OMX_PROMPT_DURATION_MIN )) || return
  print -rn -- "%F{${OMX_COLOR[warn]}}$(_omx_fmt_duration $_omx_cmd_elapsed)%f"
}

_omx_venv_segment() {
  [[ -n $VIRTUAL_ENV ]] && print -rn -- "%F{${OMX_COLOR[muted]}}(${VIRTUAL_ENV:t})%f "
  [[ -n $CONDA_DEFAULT_ENV ]] && print -rn -- "%F{${OMX_COLOR[muted]}}(${CONDA_DEFAULT_ENV})%f "
}

# Only announce the user/host when it is not the usual local session.
_omx_context_segment() {
  if [[ -n $SSH_CONNECTION || -n $SSH_CLIENT ]]; then
    print -rn -- "%F{${OMX_COLOR[user]}}%n%f%F{${OMX_COLOR[muted]}}@%f%F{${OMX_COLOR[host]}}%m%f "
  elif (( EUID == 0 )); then
    print -rn -- "%F{${OMX_COLOR[error]}}%B%n%b%f "
  fi
}

# %~ but abbreviated: first component, an ellipsis, then the last three.
_omx_path_segment() {
  print -rn -- "%B%F{${OMX_COLOR[path]}}%(5~|%-1~/…/%3~|%~)%f%b"
}

_omx_build_prompt() {
  local nl=''
  (( OMX_PROMPT_NEWLINE )) && nl=$'\n'
  PROMPT="${nl}"'$(_omx_context_segment)$(_omx_venv_segment)$(_omx_path_segment) $(omx_git_prompt)'$'\n'
  # Everything below stays single-quoted on purpose. prompt_subst expands
  # ${OMX_COLOR[...]} on every render, so `omx color` takes effect immediately
  # instead of needing the prompt rebuilt. %(?..) is kept literal rather than
  # moved into a $(...) helper — a command substitution here would clobber $?
  # and break the exit-status colouring.
  PROMPT+='%(1j.%F{${OMX_COLOR[warn]}}⚙%j%f .)'
  PROMPT+='%(?.%F{${OMX_COLOR[ok]}}.%F{${OMX_COLOR[error]}})${OMX_GLYPH[prompt]}%f '

  RPROMPT='$(_omx_duration_segment)'
  (( OMX_PROMPT_CLOCK )) &&
    RPROMPT+=' %F{${OMX_COLOR[muted]}}%*%f'

  # Continuation and select prompts, so they match.
  PROMPT2='%F{${OMX_COLOR[muted]}}%_ ${OMX_GLYPH[prompt]}%f '
  PROMPT3='%F{${OMX_COLOR[muted]}}?# %f'
  PROMPT4='%F{${OMX_COLOR[muted]}}+%N:%i>%f '
  SPROMPT='zsh: correct %F{${OMX_COLOR[error]}}%R%f to %F{${OMX_COLOR[ok]}}%r%f? [nyae] '
}

_omx_build_prompt
