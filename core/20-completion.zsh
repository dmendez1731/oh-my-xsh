# Completion. zsh's completion system is the best part of zsh; this configures
# it properly instead of settling for the defaults.

# Homebrew and friends drop completions in share/zsh/site-functions.
if (( $+commands[brew] )); then
  : ${HOMEBREW_PREFIX:=$(brew --prefix)}
  [[ -d $HOMEBREW_PREFIX/share/zsh/site-functions ]] &&
    fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
fi
[[ -d /usr/local/share/zsh/site-functions ]] &&
  fpath=(/usr/local/share/zsh/site-functions $fpath)

fpath=($OMX_DIR/completions $fpath)
# -g matters: this file is sourced from inside a function, and a plain
# `typeset -U fpath` would create an empty *local* fpath and break autoload.
typeset -gU fpath

autoload -Uz compinit

# compinit's security audit and dump rebuild cost real milliseconds. Do the
# full job at most once a day; use the cached dump otherwise.
() {
  local dump=$OMX_CACHE_DIR/zcompdump-$ZSH_VERSION
  local -a stale
  stale=( $dump(N.mh+24) )        # exists and older than 24h?
  if [[ -s $dump && ! -n $stale ]]; then
    compinit -C -d $dump          # -C: trust the dump, skip the audit
  else
    compinit -d $dump
    # Compile the dump so later shells load it as bytecode.
    [[ -s $dump && ( ! -s $dump.zwc || $dump -nt $dump.zwc ) ]] && zcompile -R -- $dump
  fi
}

zmodload -i zsh/complist

# --- behaviour ---------------------------------------------------------------
zstyle ':completion:*' completer _complete _match _approximate _ignored
zstyle ':completion:*' use-cache true
zstyle ':completion:*' cache-path $OMX_CACHE_DIR/zcompcache
zstyle ':completion:*' rehash true              # notice newly installed commands
zstyle ':completion:*' accept-exact '*(N)'
zstyle ':completion:*' squeeze-slashes true
zstyle ':completion:*' list-suffixes true
zstyle ':completion:*' expand prefix suffix

# Case-insensitive, then partial-word (fb -> foo/bar), then substring.
zstyle ':completion:*' matcher-list \
  'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' \
  'r:|[._-]=* r:|=*' \
  'l:|=* r:|=*'

# Typo tolerance that scales with how much you typed.
zstyle -e ':completion:*:approximate:*' max-errors \
  'reply=( $(( ($#PREFIX + $#SUFFIX) / 3 )) numeric )'

# --- presentation ------------------------------------------------------------
zstyle ':completion:*' menu select                       # arrow-key menu
zstyle ':completion:*' group-name ''                     # group by category
zstyle ':completion:*' verbose true
zstyle ':completion:*' list-separator '·'
zstyle ':completion:*:descriptions' format '%B%F{blue}%d%f%b'
zstyle ':completion:*:messages'     format '%F{purple}%d%f'
zstyle ':completion:*:warnings'     format '%F{red}no matches for %d%f'
zstyle ':completion:*:corrections'  format '%F{yellow}%d (errors: %e)%f'
zstyle ':completion:*:default' list-prompt '%S%M matches%s'

# Colour files in the completion menu the same way ls does.
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:*:*:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'

# --- specific commands -------------------------------------------------------
zstyle ':completion:*:*:kill:*:processes' \
  command 'ps -u $USER -o pid,user,comm,args -w -w'
zstyle ':completion:*:*:kill:*' menu yes select
zstyle ':completion:*:*:kill:*' force-list always

zstyle ':completion:*:*:(cd|pushd):*' ignore-parents parent pwd
zstyle ':completion:*:cd:*' tag-order local-directories directory-stack path-directories

zstyle ':completion:*:manuals'   separate-sections true
zstyle ':completion:*:manuals.*' insert-sections true

# Don't offer usernames/hosts nobody wants.
zstyle ':completion:*:*:*:users' ignored-patterns \
  daemon nobody _'*' '_*' 'systemd-*' 'com.apple.*'
zstyle ':completion:*' single-ignored show

# SSH/SCP hosts from your ssh config and known_hosts — no plugin needed.
() {
  local -a hosts
  [[ -r ~/.ssh/config ]] &&
    hosts+=( ${${${(@M)${(f)"$(<~/.ssh/config)"}:#Host *}#Host }:#*[*?]*} )
  [[ -r ~/.ssh/known_hosts ]] &&
    hosts+=( ${${${(f)"$(<~/.ssh/known_hosts)"}%%\ *}//,/ } )
  hosts=( ${hosts:#(|\|)*} )
  (( $#hosts )) && zstyle ':completion:*:(ssh|scp|sftp|rsync):*' hosts ${(u)hosts}
}
