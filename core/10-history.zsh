# History: big, shared, and deduplicated.

HISTFILE=${OMX_CACHE_DIR}/history
HISTSIZE=100000                 # events kept in memory
SAVEHIST=100000                 # events written to disk

setopt append_history
setopt inc_append_history       # write as you go, not only at exit
setopt share_history            # and pick up what other shells wrote
setopt extended_history         # record timestamp + duration
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_ignore_all_dups     # a repeated command keeps only its newest entry
setopt hist_find_no_dups
setopt hist_save_no_dups
setopt hist_ignore_space        # a leading space keeps a command out of history
setopt hist_reduce_blanks
setopt hist_verify              # expand !! and let me look before running
setopt hist_no_store            # don't record `history` itself

# Migrate the pre-omx history file once, so nothing is lost.
if [[ ! -s $HISTFILE && -s $HOME/.zsh_history ]]; then
  command cp -- $HOME/.zsh_history $HISTFILE 2>/dev/null
fi

# Commands never worth remembering.
typeset -ga OMX_HIST_IGNORE=(
  'ls' 'll' 'la' 'cd' 'cd -' 'cd ..' 'pwd' 'exit' 'clear'
  'history' 'h' 'z' '..' '...'
)

# zshaddhistory runs before an entry is saved; returning 1 drops it.
_omx_hist_filter() {
  local line=${1%%$'\n'}
  (( ${OMX_HIST_IGNORE[(Ie)$line]} )) && return 1
  return 0
}
autoload -Uz add-zsh-hook
add-zsh-hook zshaddhistory _omx_hist_filter

# `h` — recent history; `h foo` — history containing foo.
h() {
  if (( $# )); then
    fc -li 1 | command grep -i -- "$*"
  else
    fc -li -50
  fi
}
