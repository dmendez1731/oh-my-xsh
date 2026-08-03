# Colour palettes, behind `omx color`.
#
# Five fixed palettes, no per-role editing. Each defines the twelve prompt
# colours; the seventeen syntax-highlighting styles are derived from those same
# hues, so the prompt and the command line can never disagree with each other.
#
# The preview renders your *actual* prompt — whichever theme you have selected —
# by expanding $PROMPT with the candidate palette in place. Nothing is mocked.
#
# Sourced on demand, so it costs nothing at startup.

typeset -g OMX_COLOR_FILE=${OMX_COLOR_FILE:-$OMX_DIR/custom/colors.zsh}

typeset -ga OMX_PALETTE_NAMES=(default warm cool mono vivid)

typeset -gA OMX_PALETTE_DESC=(
  default 'cyan, green and amber — the original'
  warm    'orange, rose and sand'
  cool    'steel, teal and slate'
  mono    'greys, with one warm accent'
  vivid   'high contrast, saturated'
)

typeset -gA OMX_PALETTES=(
  default 'user 39  host 75  path 81  path_alt 244 git 114 git_dirty 215 git_ahead 141 ok 76  error 203 muted 244 accent 212 warn 221'
  warm    'user 209 host 216 path 215 path_alt 245 git 179 git_dirty 209 git_ahead 175 ok 143 error 167 muted 245 accent 217 warn 222'
  cool    'user 75  host 110 path 116 path_alt 245 git 108 git_dirty 109 git_ahead 111 ok 72  error 168 muted 245 accent 117 warn 179'
  mono    'user 250 host 245 path 253 path_alt 240 git 250 git_dirty 248 git_ahead 245 ok 255 error 210 muted 240 accent 250 warn 250'
  vivid   'user 45  host 51  path 87  path_alt 244 git 118 git_dirty 214 git_ahead 177 ok 82  error 196 muted 243 accent 201 warn 226'
)

typeset -g OMX_PALETTE_ACTIVE=${OMX_PALETTE_ACTIVE:-default}

# Colour names zle accepts, for the preview converter below.
typeset -gA OMX_COLOR_NAMES=(
  black 0 red 1 green 2 yellow 3 blue 4 magenta 5 cyan 6 white 7
)

# --------------------------------------------------------------- applying

omx_apply_palette() {
  local name=$1
  if [[ -z ${OMX_PALETTES[$name]} ]]; then
    print -u2 "omx: unknown palette: $name"
    print -u2 "     try one of: ${(j:, :)OMX_PALETTE_NAMES}"
    return 1
  fi

  OMX_COLOR+=( ${=OMX_PALETTES[$name]} )

  # Derive the highlighting from the palette rather than listing it five times.
  local -A p=( "${(@kv)OMX_COLOR}" )
  OMX_HL_STYLES+=(
    command     "fg=${p[ok]}"
    builtin     "fg=${p[ok]},bold"
    function    "fg=${p[ok]},bold"
    alias       "fg=${p[git]}"
    reserved    "fg=${p[git_ahead]}"
    precommand  "fg=${p[git_dirty]}"
    unknown     "fg=${p[error]},bold"
    operator    "fg=${p[accent]}"
    redirection "fg=${p[accent]}"
    option      "fg=${p[host]}"
    quoted      "fg=${p[warn]}"
    variable    "fg=${p[path]}"
    glob        "fg=${p[accent]}"
    comment     "fg=${p[muted]}"
    assignment  "fg=${p[path]}"
    path        'fg=default,underline'
    default     'fg=default'
  )
  OMX_SUGGEST_STYLE="fg=${p[muted]}"
  OMX_PALETTE_ACTIVE=$name
}

# ---------------------------------------------------------------- preview

# zle style strings are not prompt escapes, so the fake command line needs its
# own converter. Handles numbers, names, and fg=default (not a colour index).
_omx_style_to_ansi() {
  local style=$1 out='' part val
  for part in ${(s:,:)style}; do
    case $part in
      fg=default) out+=$'\e[39m' ;;
      bg=default) out+=$'\e[49m' ;;
      fg=*)
        val=${part#fg=}
        if [[ -n ${OMX_COLOR_NAMES[$val]} ]]; then
          out+=$'\e['$(( 30 + OMX_COLOR_NAMES[$val] ))'m'
        else
          out+=$'\e[38;5;'$val'm'
        fi ;;
      bold)      out+=$'\e[1m' ;;
      underline) out+=$'\e[4m' ;;
      standout)  out+=$'\e[7m' ;;
    esac
  done
  print -rn -- $out
}

# Render one palette using the live theme. ${(e)PROMPT} performs the same
# expansion prompt_subst does, so this is the real prompt — segments, git
# status, current directory and all — not an approximation of it.
_omx_palette_preview() {
  local name=$1 indent=${2:-'     '}

  local -A save_c=( "${(@kv)OMX_COLOR}" ) save_h=( "${(@kv)OMX_HL_STYLES}" )
  local save_s=$OMX_SUGGEST_STYLE save_a=$OMX_PALETTE_ACTIVE

  omx_apply_palette $name >/dev/null

  local rendered=${(e)PROMPT}
  rendered=${rendered#$'\n'}              # themes may lead with a blank line
  local -a plines=( ${(f)rendered} )
  local -i n=$#plines i

  # Print every line but the last normally; the sample command goes on the last
  # one, right after the prompt character, where a real command would be.
  for (( i = 1; i < n; i++ )); do
    print -nr -- $indent
    print -Pr -- $plines[i]
  done
  print -nr -- $indent
  print -Pnr -- $plines[n]

  printf '%sgit%s '        "$(_omx_style_to_ansi ${OMX_HL_STYLES[command]})" $'\e[0m'
  printf '%scommit%s '     "$(_omx_style_to_ansi ${OMX_HL_STYLES[default]})" $'\e[0m'
  printf '%s-m%s '         "$(_omx_style_to_ansi ${OMX_HL_STYLES[option]})"  $'\e[0m'
  printf "%s'a message'%s" "$(_omx_style_to_ansi ${OMX_HL_STYLES[quoted]})"  $'\e[0m'
  printf '%s  --suggested%s\n' "$(_omx_style_to_ansi $OMX_SUGGEST_STYLE)"    $'\e[0m'

  OMX_COLOR=( "${(@kv)save_c}" )
  OMX_HL_STYLES=( "${(@kv)save_h}" )
  OMX_SUGGEST_STYLE=$save_s
  OMX_PALETTE_ACTIVE=$save_a
}

omx_palette_list() {
  local name suffix
  local -i i=1
  for name in $OMX_PALETTE_NAMES; do
    suffix=''
    [[ $name == $OMX_PALETTE_ACTIVE ]] && suffix='  (current)'
    print -P "\n  %B$i  $name%b  %F{${OMX_COLOR[muted]}}${OMX_PALETTE_DESC[$name]}${suffix}%f"
    _omx_palette_preview $name
    (( i++ ))
  done
}

# ------------------------------------------------------------ persistence

_omx_color_save() {
  local dir=${OMX_COLOR_FILE:h}
  [[ -d $dir ]] || command mkdir -p -- $dir

  # Written via a temporary file: an interrupt mid-write would otherwise leave a
  # broken file that every future shell would try to source.
  local tmp=$OMX_COLOR_FILE.$$
  {
    print -r -- '# Written by `omx color`. Delete this file, or run'
    print -r -- '# `omx color reset`, to go back to the default palette.'
    print -r -- ''
    print -r -- 'source "$OMX_DIR/lib/color-ui.zsh"'
    printf 'omx_apply_palette %s\n' $OMX_PALETTE_ACTIVE
  } > $tmp && command mv -f $tmp $OMX_COLOR_FILE

  print -P "%F{${OMX_COLOR[ok]}}saved%f — ${OMX_PALETTE_ACTIVE}. New shells will use it too."
}

_omx_color_reset() {
  command rm -f -- $OMX_COLOR_FILE
  source $OMX_DIR/core/15-colors.zsh
  [[ -r $OMX_DIR/plugins/highlight/highlight.plugin.zsh ]] &&
    source $OMX_DIR/plugins/highlight/highlight.plugin.zsh
  OMX_SUGGEST_STYLE='fg=242'
  OMX_PALETTE_ACTIVE=default
  print -P "%F{${OMX_COLOR[ok]}}reset%f to the default palette"
}

# ------------------------------------------------------------- the picker

omx_color_ui() {
  emulate -L zsh

  if [[ ! -t 0 || ! -t 1 ]]; then
    omx_palette_list
    print -u2 "\n(not a terminal — use 'omx color <name>' to pick one)"
    return 1
  fi

  print -P "\n%BOh My Xsh — colour palettes%b"
  omx_palette_list
  print -P "\n  %Bpress 1-${#OMX_PALETTE_NAMES}%b to use one, anything else to keep what you have"
  print -n '  > '

  local key
  read -k 1 -s key
  print

  case $key in
    [1-9])
      local name=${OMX_PALETTE_NAMES[key]}
      [[ -z $name ]] && { print "  there is no palette $key"; return 1 }
      omx_apply_palette $name && _omx_color_save
      ;;
    *) print '  unchanged' ;;
  esac
}
