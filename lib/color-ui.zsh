# Interactive colour picker, behind `omx color`.
#
# Sourced on demand rather than at startup, so it costs nothing until you use
# it. Two kinds of value live here and they are not interchangeable:
#
#   OMX_COLOR       a bare colour   — 81, red        — consumed by %F{...}
#   OMX_HL_STYLES   a zle style     — fg=203,bold    — consumed by zle
#   OMX_SUGGEST_STYLE                a zle style
#
# Choices are written to $OMX_DIR/custom/colors.zsh, which omx_init sources
# last — after core/ and after the plugins that define these arrays — so the
# overrides always win.

typeset -g OMX_COLOR_FILE=${OMX_COLOR_FILE:-$OMX_DIR/custom/colors.zsh}

# Roles in menu order. Palette first, then the highlighter.
typeset -ga OMX_COLOR_ROLES=(
  user host path path_alt git git_dirty git_ahead ok error muted accent warn
)
typeset -ga OMX_HL_ROLES=(
  command builtin function alias reserved precommand unknown
  operator redirection option quoted variable path glob comment assignment default
)

# ------------------------------------------------------------------ helpers

# Which array does this menu index belong to?
_omx_role_at() {
  local -i n=$1
  if (( n >= 1 && n <= $#OMX_COLOR_ROLES )); then
    print -r -- "palette ${OMX_COLOR_ROLES[n]}"
  elif (( n > $#OMX_COLOR_ROLES && n <= $#OMX_COLOR_ROLES + $#OMX_HL_ROLES )); then
    print -r -- "highlight ${OMX_HL_ROLES[n - $#OMX_COLOR_ROLES]}"
  elif (( n == $#OMX_COLOR_ROLES + $#OMX_HL_ROLES + 1 )); then
    print -r -- "suggest suggestion"
  fi
}

# Colour names zle accepts, and their SGR offsets.
typeset -gA OMX_COLOR_NAMES=(
  black 0 red 1 green 2 yellow 3 blue 4 magenta 5 cyan 6 white 7
)

# zle style strings are not prompt escapes, so render a preview by hand.
# Handles numbers (fg=203), names (fg=red) and fg=default, which is not a
# 256-colour index at all — emitting \e[38;5;defaultm would corrupt the line.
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
      bg=*)
        val=${part#bg=}
        if [[ -n ${OMX_COLOR_NAMES[$val]} ]]; then
          out+=$'\e['$(( 40 + OMX_COLOR_NAMES[$val] ))'m'
        else
          out+=$'\e[48;5;'$val'm'
        fi ;;
      bold)      out+=$'\e[1m' ;;
      underline) out+=$'\e[4m' ;;
      standout)  out+=$'\e[7m' ;;
    esac
  done
  print -rn -- $out
}

# `default` is a legitimate value but paints nothing, which reads as a broken
# row rather than an intentional one. Label it instead.
_omx_swatch() {
  if [[ -z $1 || $1 == default ]]; then
    print -Pn "%F{${OMX_COLOR[muted]}} ── %f"
  else
    print -Pn "%K{$1}    %k"
  fi
}

# ------------------------------------------------------------------- listing

_omx_color_list() {
  local role val
  local -i i=1

  # Widths sized for the longest real entries — 'redirection' (11) and
  # 'fg=default,underline' (20) — so no row shunts the swatch column sideways.
  local fmt='  %2d  %-12s %-21s '

  print -P "\n%B%F{${OMX_COLOR[accent]}}prompt palette%f%b"
  for role in $OMX_COLOR_ROLES; do
    val=${OMX_COLOR[$role]}
    printf $fmt $i $role $val
    _omx_swatch $val
    print -P "  %F{$val}the quick brown fox%f"
    (( i++ ))
  done

  print -P "\n%B%F{${OMX_COLOR[accent]}}syntax highlighting%f%b"
  for role in $OMX_HL_ROLES; do
    val=${OMX_HL_STYLES[$role]}
    printf $fmt $i $role $val
    _omx_swatch ${${val#*fg=}%%,*}
    printf '  %sthe quick brown fox\e[0m\n' "$(_omx_style_to_ansi $val)"
    (( i++ ))
  done

  print -P "\n%B%F{${OMX_COLOR[accent]}}suggestion%f%b"
  printf $fmt $i suggestion $OMX_SUGGEST_STYLE
  _omx_swatch ${${OMX_SUGGEST_STYLE#*fg=}%%,*}
  printf '  %sthe quick brown fox\e[0m\n' "$(_omx_style_to_ansi $OMX_SUGGEST_STYLE)"
}

# A fake prompt and command line, so you judge the whole thing rather than
# isolated squares.
_omx_color_preview() {
  print -P "\n%B%F{${OMX_COLOR[accent]}}preview%f%b"
  print -P "  %B%F{${OMX_COLOR[path]}}~/code/project%f%b %F{${OMX_COLOR[git]}}main%f %F{${OMX_COLOR[git_dirty]}}✚2%f %F{${OMX_COLOR[git_ahead]}}⇡1%f  %F{${OMX_COLOR[muted]}}1.4s%f"
  printf '  %s%s%s ' "$(print -Pn "%F{${OMX_COLOR[ok]}}")" "${OMX_GLYPH[prompt]}" "$(print -Pn '%f')"
  printf '%sgit%s ' "$(_omx_style_to_ansi ${OMX_HL_STYLES[command]})" $'\e[0m'
  printf '%scommit%s ' "$(_omx_style_to_ansi ${OMX_HL_STYLES[default]})" $'\e[0m'
  printf '%s-m%s ' "$(_omx_style_to_ansi ${OMX_HL_STYLES[option]})" $'\e[0m'
  printf "%s'a message'%s" "$(_omx_style_to_ansi ${OMX_HL_STYLES[quoted]})" $'\e[0m'
  printf '%s  --suggested%s\n' "$(_omx_style_to_ansi $OMX_SUGGEST_STYLE)" $'\e[0m'
}

_omx_color_grid() {
  local -i i fg
  print
  for (( i = 0; i < 256; i++ )); do
    # dark cells need light text and vice versa
    if (( i == 0 || (i >= 16 && i <= 33) || (i >= 232 && i <= 243) )); then fg=255; else fg=16; fi
    print -Pn "%K{$i}%F{$fg}$(printf '%4d' $i)%f%k"
    (( (i + 1) % 16 == 0 )) && print
  done
  print
}

# -------------------------------------------------------------------- setting

# _omx_color_set <group> <role> — prompts for the value.
_omx_color_set() {
  local group=$1 role=$2 val attr current

  case $group in
    palette)   current=${OMX_COLOR[$role]} ;;
    highlight) current=${OMX_HL_STYLES[$role]} ;;
    suggest)   current=$OMX_SUGGEST_STYLE ;;
  esac

  print -P "\n  %Bcolour for%b %F{${OMX_COLOR[accent]}}$role%f  (currently: $current)"
  read -r "val?  0-255, a name, or blank to cancel > " || return 1
  [[ -z $val ]] && { print "  cancelled"; return 1 }

  if [[ $val == <-> ]] && (( val > 255 )); then
    print -u2 "  $val is out of range (0-255)"
    return 1
  fi

  if [[ $group == palette ]]; then
    OMX_COLOR[$role]=$val
  else
    print "  attributes: 1 none   2 bold   3 underline   4 bold+underline"
    read -r "attr?  > "
    case $attr in
      2) val="fg=$val,bold" ;;
      3) val="fg=$val,underline" ;;
      4) val="fg=$val,bold,underline" ;;
      *) val="fg=$val" ;;
    esac
    if [[ $group == highlight ]]; then
      OMX_HL_STYLES[$role]=$val
    else
      OMX_SUGGEST_STYLE=$val
    fi
  fi
  return 0
}

# -------------------------------------------------------------------- presets

_omx_color_presets() {
  print -P "\n%B%F{${OMX_COLOR[accent]}}presets%f%b"
  print '  default   cyan / green / amber'
  print '  warm      orange / rose / sand'
  print '  cool      steel / teal / slate'
  print '  mono      greys with a single accent'
}

_omx_color_preset() {
  case $1 in
    default)
      OMX_COLOR+=( user 39 host 75 path 81 path_alt 244 git 114 git_dirty 215
                   git_ahead 141 ok 76 error 203 muted 244 accent 212 warn 221 ) ;;
    warm)
      OMX_COLOR+=( user 209 host 216 path 215 path_alt 245 git 179 git_dirty 209
                   git_ahead 175 ok 143 error 167 muted 245 accent 217 warn 222 ) ;;
    cool)
      OMX_COLOR+=( user 75 host 110 path 116 path_alt 245 git 108 git_dirty 109
                   git_ahead 111 ok 72 error 168 muted 245 accent 117 warn 179 ) ;;
    mono)
      OMX_COLOR+=( user 250 host 245 path 253 path_alt 240 git 250 git_dirty 248
                   git_ahead 245 ok 255 error 210 muted 240 accent 250 warn 250 ) ;;
    *)
      print -u2 "omx: unknown preset: $1"
      _omx_color_presets
      return 1 ;;
  esac
  print -P "%F{${OMX_COLOR[ok]}}applied%f preset: $1"
}

# ---------------------------------------------------------------- persistence

_omx_color_save() {
  local dir=${OMX_COLOR_FILE:h} role
  [[ -d $dir ]] || command mkdir -p -- $dir

  # Write to a temporary file and move it into place, so an interrupt can
  # never leave a half-written file that breaks every future shell.
  local tmp=$OMX_COLOR_FILE.$$
  {
    print -r -- '# Written by `omx color`. Safe to delete — `omx color reset`'
    print -r -- '# removes it and restores the defaults.'
    print -r -- ''
    print -r -- 'OMX_COLOR+=('
    for role in $OMX_COLOR_ROLES; do
      printf '  %-10s %s\n' $role ${OMX_COLOR[$role]}
    done
    print -r -- ')'
    print -r -- ''
    print -r -- 'OMX_HL_STYLES+=('
    for role in $OMX_HL_ROLES; do
      printf '  %-12s %s\n' $role "'${OMX_HL_STYLES[$role]}'"
    done
    print -r -- ')'
    print -r -- ''
    printf "OMX_SUGGEST_STYLE='%s'\n" $OMX_SUGGEST_STYLE
  } > $tmp && command mv -f $tmp $OMX_COLOR_FILE

  print -P "%F{${OMX_COLOR[ok]}}saved%f to ${OMX_COLOR_FILE/#$HOME/~}"
}

_omx_color_reset() {
  command rm -f -- $OMX_COLOR_FILE
  source $OMX_DIR/core/15-colors.zsh
  [[ -r $OMX_DIR/plugins/highlight/highlight.plugin.zsh ]] &&
    source $OMX_DIR/plugins/highlight/highlight.plugin.zsh
  OMX_SUGGEST_STYLE='fg=242'
  print -P "%F{${OMX_COLOR[ok]}}reset%f to the defaults"
}

# ----------------------------------------------------------------- the loop

omx_color_ui() {
  emulate -L zsh
  local input group role dirty=0
  local -i n

  # Every change applies live, so "discard" has to actually put the old values
  # back — not merely decline to save them.
  local -A snap_color=( "${(@kv)OMX_COLOR}" )
  local -A snap_hl=( "${(@kv)OMX_HL_STYLES}" )
  local snap_suggest=$OMX_SUGGEST_STYLE

  while true; do
    _omx_color_list
    _omx_color_preview
    print -P "\n  %Bnumber%b role   %Bg%b grid   %Bp%b presets   %Bs%b save   %Br%b reset   %Bq%b quit"
    (( dirty )) && print -P "  %F{${OMX_COLOR[warn]}}unsaved changes%f"

    if ! read -r "input?> "; then print; return 0; fi

    case $input in
      q|'')
        if (( dirty )); then
          local yn
          read -r "yn?  discard unsaved changes? [y/N] "
          [[ $yn == [Yy]* ]] || continue
          OMX_COLOR=( "${(@kv)snap_color}" )
          OMX_HL_STYLES=( "${(@kv)snap_hl}" )
          OMX_SUGGEST_STYLE=$snap_suggest
          print "  reverted"
        fi
        return 0 ;;
      s)
        _omx_color_save
        # The saved state is the new baseline for a later discard.
        snap_color=( "${(@kv)OMX_COLOR}" )
        snap_hl=( "${(@kv)OMX_HL_STYLES}" )
        snap_suggest=$OMX_SUGGEST_STYLE
        dirty=0 ;;
      r)
        _omx_color_reset
        snap_color=( "${(@kv)OMX_COLOR}" )
        snap_hl=( "${(@kv)OMX_HL_STYLES}" )
        snap_suggest=$OMX_SUGGEST_STYLE
        dirty=0 ;;
      g) _omx_color_grid ;;
      p)
        _omx_color_presets
        read -r "input?  preset name (blank to cancel) > "
        [[ -n $input ]] && _omx_color_preset $input && dirty=1
        ;;
      <->)
        n=$input
        local spec=$(_omx_role_at $n)
        if [[ -z $spec ]]; then
          print -u2 "  no role numbered $n"
          continue
        fi
        group=${spec%% *}; role=${spec#* }
        _omx_color_grid
        _omx_color_set $group $role && dirty=1
        ;;
      *) print -u2 "  don't know '$input' — pick a number, or g/p/s/r/q" ;;
    esac
  done
}
