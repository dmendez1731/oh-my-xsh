#!/usr/bin/env zsh
# ==============================================================================
#  Oh My Xsh — a zero-dependency zsh framework
#
#  Nothing here is downloaded or vendored. It uses only zsh builtins and the
#  modules that ship inside zsh itself (zsh/datetime, zsh/parameter, ...).
#
#  Layout:
#    omx.zsh         this file — the loader and the `omx` command
#    zshrc           your configuration (which plugins, which theme)
#    core/           always-on settings, sourced in filename order
#    lib/            shared machinery plugins/themes can build on
#    plugins/        opt-in features
#    themes/         prompts
#    functions/      autoloaded functions (one function per file)
#    completions/    custom _completions
#    custom/         anything you drop here is sourced last
# ==============================================================================

typeset -g OMX_VERSION='1.0.0'
: ${OMX_DIR:=${${(%):-%x}:A:h}}
: ${OMX_CACHE_DIR:=${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-xsh}
typeset -g OMX_DIR OMX_CACHE_DIR

# Modules that are part of zsh itself.
zmodload zsh/datetime        # $EPOCHREALTIME, strftime
zmodload zsh/parameter       # $commands $functions $builtins $aliases $reswords
zmodload zsh/zutil           # zparseopts, zstyle
zmodload zsh/complist        # menu selection
zmodload zsh/terminfo        # $terminfo — key sequences, colour depth
zmodload -F zsh/stat b:zstat 2>/dev/null

autoload -Uz add-zsh-hook is-at-least

[[ -d $OMX_CACHE_DIR ]] || command mkdir -p -- $OMX_CACHE_DIR

typeset -ga OMX_LOADED=()          # plugin names, in load order
typeset -gA OMX_TIMING=()          # name -> milliseconds
typeset -ga _omx_deferred=()       # snippets to run after the first prompt
typeset -g  OMX_THEME_NAME=''

# region_highlight entries can be tagged since zsh 5.9, which lets several
# consumers share the array without stomping each other.
if is-at-least 5.9; then
  typeset -g OMX_HL_MEMO=', memo=omx'
else
  typeset -g OMX_HL_MEMO=''
fi

# ------------------------------------------------------------------ messaging

omx_warn() { print -ru2 -- "omx: $*"; }

# ------------------------------------------------------------------ sourcing

# omx_source <file> [<label>] — source a file, recording how long it took.
# Locals are prefixed so that a sourced file assigning to a common name like
# `file` or `dir` at top level cannot clobber them.
omx_source() {
  local _zf_file=$1 _zf_label=${2:-${1:t:r}} _zf_start=$EPOCHREALTIME
  [[ -r $_zf_file ]] || { omx_warn "cannot read $_zf_file"; return 1 }
  source -- $_zf_file
  local _zf_ret=$?
  OMX_TIMING[$_zf_label]=$(( (EPOCHREALTIME - _zf_start) * 1000 ))
  return $_zf_ret
}

# omx_source_dir <dir> — source every *.zsh in a directory, in name order.
omx_source_dir() {
  local _zf_dir=$1 _zf_f
  [[ -d $_zf_dir ]] || return 0
  for _zf_f in $_zf_dir/*.zsh(N.on); do
    omx_source $_zf_f "${_zf_dir:t}/${_zf_f:t:r}"
  done
}

# ------------------------------------------------------------------- plugins

# omx_plugin <name>... — load plugins from plugins/.
#
# A plugin is any of:
#   plugins/<name>/<name>.plugin.zsh   (preferred; can carry its own files)
#   plugins/<name>/init.zsh
#   plugins/<name>.zsh
# A plugin directory's functions/ and completions/ subdirs join $fpath.
omx_plugin() {
  local _zf_name _zf_cand _zf_found _zf_pdir
  for _zf_name in "$@"; do
    (( ${OMX_LOADED[(Ie)$_zf_name]} )) && continue
    _zf_found=''
    for _zf_cand in \
      $OMX_DIR/plugins/$_zf_name/$_zf_name.plugin.zsh \
      $OMX_DIR/plugins/$_zf_name/init.zsh \
      $OMX_DIR/plugins/$_zf_name.plugin.zsh \
      $OMX_DIR/plugins/$_zf_name.zsh
    do
      [[ -r $_zf_cand ]] || continue
      _zf_found=$_zf_cand
      break
    done
    if [[ -z $_zf_found ]]; then
      omx_warn "plugin not found: $_zf_name"
      continue
    fi
    _zf_pdir=${_zf_found:h}
    [[ -d $_zf_pdir/functions ]]   && fpath=($_zf_pdir/functions $fpath)
    [[ -d $_zf_pdir/completions ]] && fpath=($_zf_pdir/completions $fpath)
    # A plugin counts as loaded once its file has been read; the exit status of
    # whatever happened to be its last line is not interesting.
    omx_source $_zf_found "plugin:$_zf_name"
    OMX_LOADED+=($_zf_name)
  done
}

# -------------------------------------------------------------------- themes

# omx_theme <name> — load themes/<name>.zsh-theme.
omx_theme() {
  local name=$1 file=$OMX_DIR/themes/$1.zsh-theme
  [[ -r $file ]] || { omx_warn "theme not found: $name"; return 1 }
  setopt prompt_subst
  omx_source $file "theme:$name" && OMX_THEME_NAME=$name
}

# ---------------------------------------------------------- deferred loading

# omx_defer '<code>' — run code once, right after the first prompt is drawn.
# Use it for anything slow you do not need before you can type (nvm, rbenv...).
omx_defer() { _omx_deferred+=("$*") }

_omx_run_deferred() {
  local snippet
  for snippet in "${_omx_deferred[@]}"; do
    eval "$snippet"
  done
  _omx_deferred=()
  add-zsh-hook -d precmd _omx_run_deferred
  unfunction _omx_run_deferred
}

# ----------------------------------------------------------------- lazy stub

# omx_lazy <command> '<init code>' — define a stub that, on first call,
# replaces itself by running the init code and then re-runs your command.
omx_lazy() {
  local cmd=$1 init=$2
  functions[$cmd]="
    unfunction $cmd
    ${init}
    $cmd \"\$@\"
  "
}

# --------------------------------------------------------------------- boot

omx_init() {
  local start_all=$EPOCHREALTIME

  fpath=($OMX_DIR/functions $OMX_DIR/completions $fpath)

  # Autoload every function file we ship.
  local fn
  for fn in $OMX_DIR/functions/*(N.:t); do
    autoload -Uz -- $fn
  done

  omx_source_dir $OMX_DIR/core
  omx_plugin "${omx_plugins[@]}"
  [[ -n ${OMX_THEME:-} ]] && omx_theme $OMX_THEME
  omx_source_dir $OMX_DIR/custom

  (( $#_omx_deferred )) && add-zsh-hook precmd _omx_run_deferred

  OMX_TIMING[TOTAL]=$(( (EPOCHREALTIME - start_all) * 1000 ))
}

# ============================================================== omx command

omx() {
  emulate -L zsh
  local cmd=${1:-help}
  shift 2>/dev/null

  case $cmd in
    list|ls)
      print -P "%B%F{blue}plugins%f%b  (${#OMX_LOADED})"
      local p
      for p in $OMX_LOADED; do
        printf '  %-16s %6.1f ms\n' $p ${OMX_TIMING[plugin:$p]:-0}
      done
      print -P "%B%F{blue}theme%f%b    ${OMX_THEME_NAME:-none}"
      print -P "%B%F{blue}available%f%b"
      local -a avail
      avail=( $OMX_DIR/plugins/*(N/:t) $OMX_DIR/plugins/*.zsh(N:t:r:r) )
      print -- "  ${(j: :)${(o)avail}}"
      ;;

    themes)
      # `omx themes NAME` used to list and silently ignore NAME, which reads
      # exactly like a failed theme switch. Treat it as the switch it looks like.
      if [[ -n $1 ]]; then
        print -u2 "omx: 'themes' only lists — switching with 'omx theme $1'"
        omx_theme $1
        return
      fi
      local t
      for t in $OMX_DIR/themes/*.zsh-theme(N:t:r); do
        [[ $t == $OMX_THEME_NAME ]] && print -P "  %B%F{green}$t%f%b (active)" || print "  $t"
      done
      ;;

    theme)
      [[ -z $1 ]] && { print -u2 "usage: omx theme <name>|reset"; return 1 }

      local theme_file=$OMX_DIR/custom/theme.zsh

      if [[ $1 == reset ]]; then
        command rm -f -- $theme_file
        print "theme reset — new shells will use OMX_THEME from $OMX_DIR/zshrc"
        return
      fi

      omx_theme $1 || return 1

      # Remember the choice. It goes in custom/, which is gitignored and sourced
      # last, so switching themes persists without dirtying the repository —
      # the OMX_THEME in zshrc is a tracked file and cannot be used for this.
      [[ -d ${theme_file:h} ]] || command mkdir -p -- ${theme_file:h}
      {
        print -r -- '# Written by `omx theme`. Delete this file, or run'
        print -r -- '# `omx theme reset`, to go back to the OMX_THEME in zshrc.'
        print -r -- ''
        printf 'OMX_THEME=%s\n' $1
        printf 'omx_theme %s\n' $1
      } > $theme_file.$$ && command mv -f $theme_file.$$ $theme_file

      print -P "%F{${OMX_COLOR[ok]}}saved%f — $1 will be used in new shells too"
      ;;

    color|colour|colors|colours|palette)
      (( $+functions[omx_color_ui] )) || source $OMX_DIR/lib/color-ui.zsh
      case ${1:-} in
        '')      omx_color_ui ;;
        list)    omx_palette_list ;;
        reset)   _omx_color_reset ;;
        *)       omx_apply_palette $1 && _omx_color_save ;;
      esac
      ;;

    time|profile)
      local k
      for k in ${(k)OMX_TIMING}; do
        [[ $k == TOTAL ]] && continue
        printf '%8.2f ms  %s\n' ${OMX_TIMING[$k]} $k
      done | sort -rn
      printf '%8.2f ms  %s\n' ${OMX_TIMING[TOTAL]} 'TOTAL (omx_init)'
      ;;

    bench)
      local n=${1:-5} i start total=0
      for (( i = 1; i <= n; i++ )); do
        start=$EPOCHREALTIME
        command zsh -i -c exit
        total=$(( total + (EPOCHREALTIME - start) * 1000 ))
      done
      printf 'average interactive startup over %d runs: %.1f ms\n' $n $(( total / n ))
      ;;

    reload)
      print -P '%F{blue}omx:%f reloading'
      exec zsh
      ;;

    edit)
      ${EDITOR:-vi} $OMX_DIR/zshrc
      ;;

    new)
      local name=$1
      [[ -z $name ]] && { print -u2 "usage: omx new <plugin-name>"; return 1 }
      local dir=$OMX_DIR/plugins/$name
      [[ -e $dir ]] && { print -u2 "omx: $dir already exists"; return 1 }
      mkdir -p $dir/functions
      print -r -- "# $name plugin\n\n" > $dir/$name.plugin.zsh
      print "created $dir/$name.plugin.zsh — add '$name' to omx_plugins in $OMX_DIR/zshrc"
      ;;

    doctor)
      print -P "%BOh My Xsh%b $OMX_VERSION"
      print    "  zsh          $ZSH_VERSION"
      print    "  OMX_DIR      $OMX_DIR"
      print    "  cache        $OMX_CACHE_DIR"
      printf   '  init         %.1f ms\n' ${OMX_TIMING[TOTAL]:-0}
      print    "  plugins      ${#OMX_LOADED} loaded"
      print -n "  completion   "
      local -a insecure
      autoload -Uz compaudit
      insecure=( ${(f)"$(compaudit 2>/dev/null)"} )
      if (( $#insecure )); then
        print -P "%F{yellow}insecure directories:%f ${(j:, :)insecure}"
        print    "               fix with: compaudit | xargs chmod g-w,o-w"
      else
        print -P "%F{green}ok%f"
      fi
      local -a missing
      local p
      for p in $omx_plugins; do
        (( ${OMX_LOADED[(Ie)$p]} )) || missing+=($p)
      done
      (( $#missing )) && print -P "  %F{red}not loaded%f   ${(j:, :)missing}"
      ;;

    version) print "Oh My Xsh $OMX_VERSION" ;;

    help|*)
      print -P "%BOh My Xsh%b $OMX_VERSION — your zsh framework

  %Fomx list%f        loaded plugins and load times
  %Fomx themes%f      available themes
  %Fomx theme%f NAME  switch theme for this session
  %Fomx color%f       choose a colour palette
  %Fomx time%f        where startup time went
  %Fomx bench%f [N]   measure real interactive startup
  %Fomx reload%f      exec a fresh shell
  %Fomx edit%f        edit your config
  %Fomx new%f NAME    scaffold a plugin
  %Fomx doctor%f      health check"
      ;;
  esac
}
