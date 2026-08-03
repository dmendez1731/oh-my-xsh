# classic — a single-line prompt in the arrow-and-branch style, for when you
# want everything on one row.
#
#   ➜  project git:(main) ✗ _

source $OMX_DIR/lib/git-info.zsh

setopt prompt_subst

_omx_classic_git() {
  [[ -n $_OMX_GIT_RAW ]] || return
  local -a f; f=( "${(@s:|:)_OMX_GIT_RAW}" )
  local branch=$f[1]
  local -i dirty=$(( f[4] + f[5] + f[6] + f[7] ))
  # The 'git:(' and ')' literals use the git role rather than muted: every
  # palette keeps muted in the 240-245 grey range on purpose, so anything
  # painted with it looks the same no matter which palette you choose.
  print -rn -- "%F{${OMX_COLOR[git]}}git:(%f%F{${OMX_COLOR[error]}}${branch}%f%F{${OMX_COLOR[git]}})%f"
  (( dirty )) && print -rn -- " %F{${OMX_COLOR[git_dirty]}}✗%f"
}

PROMPT='%(?.%F{${OMX_COLOR[ok]}}.%F{${OMX_COLOR[error]}})➜%f  %B%F{${OMX_COLOR[path]}}%1~%f%b $(_omx_classic_git) '
RPROMPT=''
