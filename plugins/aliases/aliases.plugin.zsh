# General aliases and small helpers.

# --- listing -----------------------------------------------------------------
if [[ $OSTYPE == darwin* ]]; then
  alias ls='ls -G'
else
  alias ls='ls --color=auto --group-directories-first'
fi
alias l='ls -lh'
alias ll='ls -lAh'
alias la='ls -A'
alias lt='ls -lAht'          # newest first
alias lsize='ls -lAhS'       # biggest first

# --- navigation --------------------------------------------------------------
alias -- -='cd -'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias d='dirs -v | head -10'
# auto_pushd means `1`..`9` jump around the directory stack
for i in {1..9}; do alias "$i"="cd -$i"; done; unset i

# --- safety and defaults -----------------------------------------------------
alias cp='cp -i'
alias mv='mv -i'
alias rm='rm -i'
alias mkdir='mkdir -p'
alias df='df -h'
alias du='du -h'
alias free='vm_stat'
alias grep='grep --color=auto'
alias egrep='grep -E --color=auto'
alias fgrep='grep -F --color=auto'
alias ping='ping -c 5'
alias path='print -l $path'
alias fpath='print -l $fpath'
alias now='date +"%Y-%m-%d %H:%M:%S"'
alias week='date +%V'
alias ports='lsof -nP -iTCP -sTCP:LISTEN'
alias myip='curl -s https://ifconfig.me; echo'
alias localip="ipconfig getifaddr en0"

# --- suffix aliases: `foo.json` opens it in your editor ----------------------
alias -s {json,yml,yaml,md,txt,ts,tsx,js,py,sh,zsh}="${EDITOR:-vi}"

# --- global aliases: expand anywhere in the line -----------------------------
alias -g G='| grep -i'
alias -g L='| less'
alias -g H='| head -20'
alias -g T='| tail -20'
alias -g W='| wc -l'
alias -g J='| python3 -m json.tool'
alias -g NUL='> /dev/null 2>&1'
alias -g ERR='2>&1'

# --- Oh My Xsh ---------------------------------------------------------------
alias zr='omx reload'
alias ze='omx edit'
alias zl='omx list'

# --- reload / edit -----------------------------------------------------------
alias zshrc="${EDITOR:-vi} ~/.oh-my-xsh/zshrc"
alias please='sudo $(fc -ln -1)'
