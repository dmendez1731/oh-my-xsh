# macos — Finder, clipboard and system shortcuts. Loaded only on darwin.

[[ $OSTYPE == darwin* ]] || return 0

alias o='open'
alias oo='open .'
alias f='open -R'                       # reveal in Finder
alias pbc='pbcopy'
alias pbp='pbpaste'
alias flushdns='sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder'
alias showfiles='defaults write com.apple.finder AppleShowAllFiles YES && killall Finder'
alias hidefiles='defaults write com.apple.finder AppleShowAllFiles NO && killall Finder'
alias cleanupds='find . -type f -name "*.DS_Store" -delete'
alias sleepnow='pmset sleepnow'
alias caffeinate-on='caffeinate -dimsu'
alias battery='pmset -g batt | grep -Eo "\d+%.*" '

# `cdf` — cd to the directory of the frontmost Finder window.
cdf() {
  local target
  target=$(osascript -e 'tell application "Finder" to if (count of Finder windows) > 0 then get POSIX path of (target of front Finder window as text)' 2>/dev/null)
  if [[ -n $target ]]; then cd -- "$target"; else print -u2 'no Finder window open'; return 1; fi
}

# `quicklook <file>`
ql() { qlmanage -p "$@" &>/dev/null & }

# Copy the working directory, or a file's contents, to the clipboard.
cpwd() { print -rn -- $PWD | pbcopy && print "copied: $PWD" }
cpfile() { [[ -r $1 ]] || { print -u2 "cannot read $1"; return 1 }; pbcopy < "$1" && print "copied $1" }

# Homebrew shortcuts.
if (( $+commands[brew] )); then
  alias bi='brew install'
  alias bu='brew update && brew upgrade'
  alias bs='brew search'
  alias bin='brew info'
  alias bcl='brew cleanup --prune=all'
  alias bl='brew leaves'
fi
