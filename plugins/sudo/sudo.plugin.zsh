# sudo — press Esc twice to toggle `sudo ` in front of the current line.
# On an empty line it pulls the previous command back and prefixes that.

omx-sudo-toggle() {
  emulate -L zsh
  [[ -z $BUFFER ]] && { LBUFFER=$(fc -ln -1); CURSOR=${#LBUFFER} }
  if [[ $BUFFER == sudo\ * ]]; then
    (( CURSOR -= 5 ))
    BUFFER=${BUFFER#sudo }
  elif [[ $BUFFER == sudoedit\ * ]]; then
    BUFFER=${BUFFER/sudoedit /sudo }
  else
    BUFFER="sudo $BUFFER"
    (( CURSOR += 5 ))
  fi
  (( CURSOR < 0 )) && CURSOR=0
}
zle -N omx-sudo-toggle
bindkey '\e\e' omx-sudo-toggle
