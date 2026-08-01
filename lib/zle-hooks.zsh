# A shared dispatcher for zle-line-pre-redraw.
#
# zsh only lets one function be bound to a given special widget, so anything
# that wants to paint the command line (syntax highlighting, autosuggestions)
# has to cooperate. Plugins append their function name to omx_redraw_hooks
# and get called on every redraw, in order.
#
# On zsh 5.9+ we tag our region_highlight entries with `memo=omx` and only
# clear our own, so zsh's own highlighting (isearch, the region) survives.

typeset -ga omx_redraw_hooks=()
typeset -ga omx_line_init_hooks=()
typeset -ga omx_line_finish_hooks=()

_omx_line_pre_redraw() {
  if [[ -n $OMX_HL_MEMO ]]; then
    region_highlight=( ${region_highlight:#*memo=omx*} )
  else
    region_highlight=()
  fi
  local hook
  for hook in $omx_redraw_hooks; do
    (( $+functions[$hook] )) && $hook
  done
  return 0
}

_omx_line_init() {
  local hook
  for hook in $omx_line_init_hooks; do
    (( $+functions[$hook] )) && $hook
  done
  return 0
}

_omx_line_finish() {
  local hook
  for hook in $omx_line_finish_hooks; do
    (( $+functions[$hook] )) && $hook
  done
  return 0
}

zle -N zle-line-pre-redraw _omx_line_pre_redraw
zle -N zle-line-init       _omx_line_init
zle -N zle-line-finish     _omx_line_finish

# omx_highlight <start> <end> <style> — 0-indexed, end exclusive.
omx_highlight() {
  region_highlight+=( "$1 $2 $3${OMX_HL_MEMO}" )
}
