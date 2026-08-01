# autosuggest — inline suggestion from history, drawn in grey after the cursor.
#
# Written against zle directly. Instead of wrapping thirty widgets, it hangs a
# single function off zle-line-pre-redraw (via lib/zle-hooks.zsh), so it stays
# correct no matter which widget changed the buffer.
#
#   right arrow / ctrl-F   accept the whole suggestion
#   alt-right / alt-F      accept one word of it
#   ctrl-E                 accept, or go to end of line if there is none
#
# Toggle at runtime with `autosuggest on|off|toggle`.

: ${OMX_SUGGEST_ENABLE:=1}
: ${OMX_SUGGEST_STYLE:=fg=242}
: ${OMX_SUGGEST_MAXLEN:=300}

typeset -g _omx_sug_key=''      # buffer the current suggestion was computed for
typeset -g _omx_sug_text=''     # the full command we are suggesting

# --- the lookup --------------------------------------------------------------
# $history is a special associative array (event number -> command line) that
# zsh/parameter gives us for free, and its (r) subscript scans newest first.
# (b) escapes pattern metacharacters in whatever the user has typed.
_omx_sug_lookup() {
  local prefix=$1
  local sug=${history[(r)${(b)prefix}*]}
  [[ $sug == $prefix ]] && return 1
  print -rn -- $sug
}

_omx_sug_render() {
  (( OMX_SUGGEST_ENABLE )) || { POSTDISPLAY=''; return }

  # Only ever suggest from the end of the line, and never for a huge buffer.
  if (( CURSOR != ${#BUFFER} || ${#BUFFER} == 0 || ${#BUFFER} > OMX_SUGGEST_MAXLEN )); then
    POSTDISPLAY=''
    return
  fi

  if [[ $BUFFER != $_omx_sug_key ]]; then
    _omx_sug_key=$BUFFER
    _omx_sug_text=$(_omx_sug_lookup $BUFFER)
  fi

  if [[ -n $_omx_sug_text && $_omx_sug_text != $BUFFER ]]; then
    POSTDISPLAY=${_omx_sug_text[${#BUFFER} + 1, -1]}
    (( ${#POSTDISPLAY} )) &&
      omx_highlight ${#BUFFER} $(( ${#BUFFER} + ${#POSTDISPLAY} )) $OMX_SUGGEST_STYLE
  else
    POSTDISPLAY=''
  fi
}

_omx_sug_clear() { POSTDISPLAY=''; _omx_sug_key=''; _omx_sug_text='' }

# Idempotent, so re-sourcing this file cannot register the hooks twice.
(( ${omx_redraw_hooks[(Ie)_omx_sug_render]} ))     || omx_redraw_hooks+=(_omx_sug_render)
(( ${omx_line_finish_hooks[(Ie)_omx_sug_clear]} )) || omx_line_finish_hooks+=(_omx_sug_clear)

# --- accepting ---------------------------------------------------------------

omx-autosuggest-accept() {
  if [[ -n $POSTDISPLAY ]] && (( CURSOR == ${#BUFFER} )); then
    BUFFER=$BUFFER$POSTDISPLAY
    POSTDISPLAY=''
    CURSOR=${#BUFFER}
    _omx_sug_key=$BUFFER
    _omx_sug_text=''
  else
    zle .forward-char
  fi
}
zle -N omx-autosuggest-accept

omx-autosuggest-accept-or-end() {
  if [[ -n $POSTDISPLAY ]]; then
    BUFFER=$BUFFER$POSTDISPLAY
    POSTDISPLAY=''
    _omx_sug_key=$BUFFER
    _omx_sug_text=''
  fi
  CURSOR=${#BUFFER}
}
zle -N omx-autosuggest-accept-or-end

omx-autosuggest-accept-word() {
  if [[ -n $POSTDISPLAY ]] && (( CURSOR == ${#BUFFER} )); then
    local chunk=$POSTDISPLAY
    # leading whitespace plus the next run of non-whitespace
    [[ $POSTDISPLAY == (#b)([[:space:]]#[^[:space:]]##)* ]] && chunk=$match[1]
    BUFFER=$BUFFER$chunk
    POSTDISPLAY=${POSTDISPLAY[${#chunk} + 1, -1]}
    CURSOR=${#BUFFER}
    _omx_sug_key=$BUFFER
    _omx_sug_text=''
  else
    zle .forward-word
  fi
}
zle -N omx-autosuggest-accept-word

# Execute the suggestion straight away.
omx-autosuggest-execute() {
  [[ -n $POSTDISPLAY ]] && { BUFFER=$BUFFER$POSTDISPLAY; POSTDISPLAY='' }
  CURSOR=${#BUFFER}
  zle .accept-line
}
zle -N omx-autosuggest-execute

bindkey '^[[C'    omx-autosuggest-accept        # right arrow
bindkey '^F'      omx-autosuggest-accept
bindkey '^E'      omx-autosuggest-accept-or-end
bindkey '^[[1;3C' omx-autosuggest-accept-word   # alt-right
bindkey '^[[1;5C' omx-autosuggest-accept-word   # ctrl-right
bindkey '^[^M'    omx-autosuggest-execute       # alt-enter
[[ -n ${terminfo[kcuf1]} ]] && bindkey ${terminfo[kcuf1]} omx-autosuggest-accept

# --- control -----------------------------------------------------------------

autosuggest() {
  case ${1:-toggle} in
    on)     OMX_SUGGEST_ENABLE=1 ;;
    off)    OMX_SUGGEST_ENABLE=0 ;;
    toggle) OMX_SUGGEST_ENABLE=$(( ! OMX_SUGGEST_ENABLE )) ;;
    *)      print -u2 'usage: autosuggest [on|off|toggle]'; return 1 ;;
  esac
  print "autosuggest: $(( OMX_SUGGEST_ENABLE )) "
}
