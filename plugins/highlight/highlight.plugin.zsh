# highlight — syntax highlighting for the command line, from scratch.
#
# The buffer is split with ${(z)...} (zsh's own shell-aware tokenizer), each
# token is located back in the buffer to get its offsets, and classified.
# Command words are checked against $commands/$functions/$builtins/$aliases/
# $reswords — associative arrays zsh already maintains, so nothing forks.
#
# Colours live in OMX_HL_STYLES and use zle's highlight syntax
# (fg=red, bold, underline, ...).

: ${OMX_HL_ENABLE:=1}
: ${OMX_HL_MAXLEN:=1000}

typeset -gA OMX_HL_STYLES=(
  unknown       'fg=203,bold'    # command that does not resolve
  command       'fg=76'          # external binary
  builtin       'fg=76,bold'
  function      'fg=76,bold'
  alias         'fg=79'
  reserved      'fg=141'         # if/for/while/...
  precommand    'fg=215'         # sudo, command, env
  operator      'fg=212'         # | && ; ||
  redirection   'fg=212'
  option        'fg=117'         # -x, --long
  quoted        'fg=221'         # '...' "..."
  variable      'fg=81'          # $foo
  path          'fg=default,underline'
  glob          'fg=212'
  comment       'fg=244'
  assignment    'fg=81'
  default       'fg=default'
)

# Words after which the next token is still a command name.
typeset -ga OMX_HL_PRECOMMANDS=(
  sudo doas command builtin exec nohup env time nice xargs then else do
)

_omx_hl_style() { print -rn -- ${OMX_HL_STYLES[$1]:-${OMX_HL_STYLES[default]}} }

_omx_hl_classify_command() {
  local tok=$1
  if   (( ${reswords[(Ie)$tok]} ));        then print -rn reserved
  elif (( $+aliases[$tok] ));              then print -rn alias
  elif (( $+functions[$tok] ));            then print -rn function
  elif (( $+builtins[$tok] ));             then print -rn builtin
  elif (( $+commands[$tok] ));             then print -rn command
  elif [[ $tok == */* && -x ${~tok} ]];    then print -rn command
  elif [[ $tok == *=* ]];                  then print -rn assignment
  else                                          print -rn unknown
  fi
}

_omx_hl_render() {
  (( OMX_HL_ENABLE )) || return
  local buf=$BUFFER
  (( ${#buf} == 0 || ${#buf} > OMX_HL_MAXLEN )) && return

  local -a tokens
  tokens=( ${(z)buf} ) 2>/dev/null || return

  local tok kind bare
  local -i pos=1 start end cmdpos=1

  for tok in $tokens; do
    # Walk past whitespace to find where this token really starts.
    while (( pos <= ${#buf} )) && [[ ${buf[pos]} == [[:space:]] ]]; do (( pos++ )) done
    # If (z) rewrote the input (it normalises newlines), stop rather than
    # colour the wrong columns.
    [[ ${buf[pos, pos + ${#tok} - 1]} == $tok ]] || break

    start=$(( pos - 1 ))
    end=$(( pos - 1 + ${#tok} ))

    case $tok in
      '#'*)                    kind=comment ;;
      '|'|'||'|'&&'|';'|'&'|'|&'|'!'|'('|')'|'{'|'}'|';;')
                               kind=operator ;;
      '<'*|'>'*|*'>'|*'<'|'&>'|'>>'|'2>'|'2>&1')
                               kind=redirection ;;
      *)
        if (( cmdpos )); then
          kind=$(_omx_hl_classify_command $tok)
        else
          case $tok in
            -*)                kind=option ;;
            \'*|\"*|\$\'*)     kind=quoted ;;
            '$'*)              kind=variable ;;
            *[*?]*|'['*']'*)   kind=glob ;;
            *)
              bare=${(Q)tok}
              if [[ -e ${~bare} ]]; then kind=path; else kind=default; fi
              ;;
          esac
        fi
        ;;
    esac

    omx_highlight $start $end "$(_omx_hl_style $kind)"

    # Decide whether the *next* token is a command position.
    case $kind in
      operator|redirection) cmdpos=1 ;;
      assignment)           cmdpos=1 ;;
      reserved)             cmdpos=1 ;;
      *)
        if (( ${OMX_HL_PRECOMMANDS[(Ie)$tok]} )); then
          cmdpos=1
        else
          cmdpos=0
        fi
        ;;
    esac

    (( pos += ${#tok} ))
  done

  # An unclosed quote is worth flagging: (z) swallows the rest of the line
  # into one token, so check the parity of unescaped quotes.
  local stripped=${buf//\\?/}
  local sq=\' dq=\"
  if (( ${#${stripped//[^$sq]/}} % 2 || ${#${stripped//[^$dq]/}} % 2 )); then
    omx_highlight 0 ${#buf} "$(_omx_hl_style unknown)"
  fi
}

# Registered idempotently: this file is re-sourced by `omx color reset`, and a
# duplicate entry would repaint the whole line twice on every keystroke.
(( ${omx_redraw_hooks[(Ie)_omx_hl_render]} )) || omx_redraw_hooks+=(_omx_hl_render)

highlight() {
  case ${1:-toggle} in
    on)     OMX_HL_ENABLE=1 ;;
    off)    OMX_HL_ENABLE=0 ;;
    toggle) OMX_HL_ENABLE=$(( ! OMX_HL_ENABLE )) ;;
    styles) local k; for k in ${(ko)OMX_HL_STYLES}; do printf '  %-14s %s\n' $k ${OMX_HL_STYLES[$k]}; done; return ;;
    *)      print -u2 'usage: highlight [on|off|toggle|styles]'; return 1 ;;
  esac
  print "highlight: $OMX_HL_ENABLE"
}
