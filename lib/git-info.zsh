# Git information for the prompt, gathered in one `git status` call and
# collected asynchronously so a slow repo never delays your prompt.
#
# How the async works, with no helper binaries:
#   precmd  -> start the worker on the read end of a process substitution
#   zle -F  -> zsh watches that fd while the line editor is running
#   callback-> read the result, close the fd, `zle reset-prompt`
#
# Themes consume it through omx_git_prompt.

: ${OMX_GIT_ENABLE:=1}
: ${OMX_GIT_ASYNC:=1}
: ${OMX_GIT_UNTRACKED:=normal}   # normal | no | all  ("no" is fastest)
: ${OMX_GIT_MAX_STASH:=1}

typeset -g _OMX_GIT_RAW=''
typeset -gi _omx_git_fd=0

# --------------------------------------------------------------- the worker

# Emits one line:  branch|ahead|behind|staged|unstaged|untracked|conflicts|stash|action
_omx_git_worker() {
  local gitdir
  gitdir=$(command git rev-parse --git-dir 2>/dev/null) || return 0

  local out line ab branch='' action=''
  local -i ahead=0 behind=0 staged=0 unstaged=0 untracked=0 conflicts=0 stashed=0

  out=$(command git --no-optional-locks status --porcelain=v2 --branch \
          --show-stash -u${OMX_GIT_UNTRACKED} --ignore-submodules=dirty 2>/dev/null) || return 0

  local xy
  while IFS= read -r line; do
    case $line in
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# branch.ab '*)
        ab=${line#\# branch.ab }
        ahead=${${ab%% *}#+}
        behind=${${ab##* }#-}
        ;;
      '# stash '*) stashed=${line#\# stash } ;;
      ('1 '*|'2 '*)
        xy=${line[3,4]}
        [[ ${xy[1]} != '.' ]] && (( staged++ ))
        [[ ${xy[2]} != '.' ]] && (( unstaged++ ))
        ;;
      'u '*) (( conflicts++ )) ;;
      '? '*) (( untracked++ )) ;;
    esac
  done <<< $out

  if [[ $branch == '(detached)' || -z $branch ]]; then
    branch=$(command git rev-parse --short HEAD 2>/dev/null) || branch='(empty)'
    branch="@$branch"
  fi

  if   [[ -d $gitdir/rebase-merge || -d $gitdir/rebase-apply ]]; then action='rebase'
  elif [[ -f $gitdir/MERGE_HEAD ]];        then action='merge'
  elif [[ -f $gitdir/CHERRY_PICK_HEAD ]];  then action='cherry-pick'
  elif [[ -f $gitdir/REVERT_HEAD ]];       then action='revert'
  elif [[ -f $gitdir/BISECT_LOG ]];        then action='bisect'
  fi

  print -r -- "${branch}|${ahead}|${behind}|${staged}|${unstaged}|${untracked}|${conflicts}|${stashed}|${action}"
}

# ------------------------------------------------------------------- plumbing

_omx_git_close_fd() {
  (( _omx_git_fd )) || return
  zle -F $_omx_git_fd 2>/dev/null
  exec {_omx_git_fd}<&- 2>/dev/null
  _omx_git_fd=0
}

_omx_git_async_cb() {
  local fd=$1 event=$2 raw=''
  IFS= read -r -u $fd raw 2>/dev/null
  zle -F $fd 2>/dev/null
  exec {fd}<&- 2>/dev/null
  _omx_git_fd=0
  if [[ $raw != $_OMX_GIT_RAW ]]; then
    _OMX_GIT_RAW=$raw
    zle && zle reset-prompt
  fi
}

_omx_git_precmd() {
  (( OMX_GIT_ENABLE )) || return
  if (( OMX_GIT_ASYNC )) && [[ -o interactive && $TERM != (dumb|linux) ]]; then
    _omx_git_close_fd
    exec {_omx_git_fd}< <(_omx_git_worker)
    zle -F $_omx_git_fd _omx_git_async_cb
  else
    _OMX_GIT_RAW=$(_omx_git_worker)
  fi
}

# Changing directory invalidates whatever we knew immediately, so the prompt
# never shows the previous repo's branch for one keystroke.
_omx_git_chpwd() { _OMX_GIT_RAW='' }

autoload -Uz add-zsh-hook
add-zsh-hook precmd _omx_git_precmd
add-zsh-hook chpwd  _omx_git_chpwd

# ------------------------------------------------------------------ rendering

# omx_git_prompt — the formatted segment, or nothing outside a repo.
omx_git_prompt() {
  [[ -n $_OMX_GIT_RAW ]] || return 0
  local -a f
  f=( "${(@s:|:)_OMX_GIT_RAW}" )
  local branch=$f[1] action=$f[9]
  local -i ahead=$f[2] behind=$f[3] staged=$f[4] unstaged=$f[5] \
           untracked=$f[6] conflicts=$f[7] stashed=$f[8]

  local -i dirty=$(( staged + unstaged + untracked + conflicts ))
  local c=${OMX_COLOR[git]}
  (( dirty )) && c=${OMX_COLOR[git_dirty]}
  (( conflicts )) && c=${OMX_COLOR[error]}

  local out="%F{$c}${OMX_GLYPH[branch]}${branch}%f"

  [[ -n $action ]] && out+="%F{${OMX_COLOR[error]}} ${action}%f"

  local marks=''
  (( staged ))    && marks+="%F{${OMX_COLOR[ok]}}${OMX_GLYPH[staged]}${staged}%f"
  (( unstaged ))  && marks+="%F{${OMX_COLOR[git_dirty]}}${OMX_GLYPH[unstaged]}${unstaged}%f"
  (( untracked )) && marks+="%F{${OMX_COLOR[muted]}}${OMX_GLYPH[untracked]}${untracked}%f"
  (( conflicts )) && marks+="%F{${OMX_COLOR[error]}}${OMX_GLYPH[conflict]}${conflicts}%f"
  [[ -n $marks ]] && out+=" $marks"

  local track=''
  (( ahead ))  && track+="%F{${OMX_COLOR[git_ahead]}}${OMX_GLYPH[ahead]}${ahead}%f"
  (( behind )) && track+="%F{${OMX_COLOR[git_ahead]}}${OMX_GLYPH[behind]}${behind}%f"
  [[ -n $track ]] && out+=" $track"

  (( stashed >= OMX_GIT_MAX_STASH )) &&
    out+=" %F{${OMX_COLOR[muted]}}${OMX_GLYPH[stash]}${stashed}%f"

  print -rn -- $out
}

# omx_git_branch — just the branch name, for scripting or a minimal theme.
omx_git_branch() {
  [[ -n $_OMX_GIT_RAW ]] || return 0
  print -rn -- "${_OMX_GIT_RAW%%|*}"
}
