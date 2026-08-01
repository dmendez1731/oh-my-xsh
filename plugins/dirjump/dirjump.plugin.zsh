# dirjump — `j <pattern>` jumps to a directory you have been in before.
#
# A frecency database (frequency + recency, the same idea autojump and z use)
# kept in a plain text file, maintained by a chpwd hook. All zsh, no daemon.
#
#   j proj        jump to the best match for "proj"
#   j -l proj     list matches and their scores
#   j -           jump back (cd -)
#   jrm <path>    forget a directory
#   jclean        drop entries that no longer exist

: ${OMX_JUMP_FILE:=$OMX_CACHE_DIR/dirjump}
: ${OMX_JUMP_MAX:=2000}
typeset -ga OMX_JUMP_IGNORE=( "$HOME" '/tmp' '/private/tmp' )

# Record: path|weight|last-visit-epoch
_omx_jump_add() {
  local dir=$PWD
  (( ${OMX_JUMP_IGNORE[(Ie)$dir]} )) && return
  [[ $dir == $OMX_CACHE_DIR* ]] && return

  local tmp=$OMX_JUMP_FILE.$$
  local -i now=$EPOCHSECONDS
  local -i found=0 count=0
  local line p w t

  {
    if [[ -r $OMX_JUMP_FILE ]]; then
      while IFS='|' read -r p w t; do
        [[ -n $p ]] || continue
        if [[ $p == $dir ]]; then
          print -r -- "$p|$(( w + 1 ))|$now"
          found=1
        else
          print -r -- "$p|$w|$t"
        fi
        (( count++ ))
      done < $OMX_JUMP_FILE
    fi
    (( found )) || print -r -- "$dir|1|$now"
  } > $tmp 2>/dev/null

  # Keep the file bounded: when it grows too big, drop the coldest entries.
  if (( count > OMX_JUMP_MAX )); then
    sort -t'|' -k2 -rn $tmp | head -n $(( OMX_JUMP_MAX / 2 )) > $tmp.trim &&
      command mv -f $tmp.trim $tmp
  fi
  command mv -f $tmp $OMX_JUMP_FILE 2>/dev/null
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _omx_jump_add

# score = weight * recency-multiplier
_omx_jump_rank() {
  local pattern=$1
  local -i now=$EPOCHSECONDS
  local p w t
  local -F score age
  [[ -r $OMX_JUMP_FILE ]] || return 1
  while IFS='|' read -r p w t; do
    [[ -n $p && -d $p ]] || continue
    if [[ -n $pattern ]]; then
      # An unquoted variable on the right of == is a pattern, so `j pro*ct` works.
      [[ ${p:l} == *${pattern:l}* ]] || continue
    fi
    age=$(( now - t ))
    if   (( age < 3600 ));   then score=$(( w * 4.0 ))
    elif (( age < 86400 ));  then score=$(( w * 2.0 ))
    elif (( age < 604800 )); then score=$(( w * 0.5 ))
    else                          score=$(( w * 0.25 ))
    fi
    printf '%012.2f|%s\n' $score $p
  done < $OMX_JUMP_FILE | sort -rn
}

j() {
  emulate -L zsh
  setopt local_options no_nomatch

  if [[ $1 == '-' ]]; then cd -; return; fi

  local list=0
  if [[ $1 == '-l' ]]; then list=1; shift; fi

  local pattern="${(j:*:)@}"
  local -a hits
  hits=( ${(f)"$(_omx_jump_rank $pattern)"} )

  if (( ! $#hits )); then
    # Fall back to a real subdirectory of $PWD before giving up.
    [[ -n $1 && -d $1 ]] && { cd -- $1; return }
    print -u2 "j: no match for '$pattern'"
    return 1
  fi

  if (( list )); then
    local h
    for h in $hits; do printf '%10.2f  %s\n' ${h%%|*} ${h#*|}; done
    return
  fi

  cd -- ${hits[1]#*|}
}

jrm() {
  local target=${1:-$PWD}
  [[ -r $OMX_JUMP_FILE ]] || return
  command grep -v "^${target}|" $OMX_JUMP_FILE > $OMX_JUMP_FILE.tmp &&
    command mv -f $OMX_JUMP_FILE.tmp $OMX_JUMP_FILE
  print "forgot $target"
}

jclean() {
  [[ -r $OMX_JUMP_FILE ]] || return
  local p w t kept=0 dropped=0
  {
    while IFS='|' read -r p w t; do
      if [[ -d $p ]]; then print -r -- "$p|$w|$t"; (( kept++ )); else (( dropped++ )); fi
    done < $OMX_JUMP_FILE
  } > $OMX_JUMP_FILE.tmp
  command mv -f $OMX_JUMP_FILE.tmp $OMX_JUMP_FILE
  print "kept $kept, dropped $dropped"
}

# Tab-completion for j: complete against the database itself.
_omx_jump_complete() {
  local -a dirs
  dirs=( ${(f)"$(_omx_jump_rank '' 2>/dev/null)"} )
  dirs=( ${dirs#*|} )
  _describe -t dirjump 'visited directory' dirs
}
compdef _omx_jump_complete j 2>/dev/null
