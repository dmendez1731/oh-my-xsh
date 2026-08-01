# Key bindings. Emacs-style by default; set OMX_VI=1 for vi mode.

source $OMX_DIR/lib/zle-hooks.zsh

if (( ${OMX_VI:-0} )); then
  bindkey -v
  export KEYTIMEOUT=15
else
  bindkey -e
fi

# --- history search on the arrow keys ---------------------------------------
# Type a prefix, press Up: you only walk history entries that start with it.
# Both widgets ship with zsh.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^P'   up-line-or-beginning-search
bindkey '^N'   down-line-or-beginning-search
# terminfo names, for terminals that send something else
[[ -n ${terminfo[kcuu1]} ]] && bindkey ${terminfo[kcuu1]} up-line-or-beginning-search
[[ -n ${terminfo[kcud1]} ]] && bindkey ${terminfo[kcud1]} down-line-or-beginning-search

# --- movement ----------------------------------------------------------------
bindkey '^[[1;5C' forward-word          # ctrl-right
bindkey '^[[1;5D' backward-word         # ctrl-left
bindkey '^[[1;3C' forward-word          # alt-right
bindkey '^[[1;3D' backward-word         # alt-left
bindkey '^[f'     forward-word
bindkey '^[b'     backward-word
bindkey '^[[H'    beginning-of-line
bindkey '^[[F'    end-of-line
bindkey '^[[1~'   beginning-of-line
bindkey '^[[4~'   end-of-line
bindkey '^A'      beginning-of-line
bindkey '^E'      end-of-line

# --- editing -----------------------------------------------------------------
bindkey '^[[3~'   delete-char           # forward delete
bindkey '^[[3;5~' kill-word             # ctrl-delete
bindkey '^H'      backward-kill-word    # ctrl-backspace (some terminals)
bindkey '^[^?'    backward-kill-word    # alt-backspace
bindkey '^U'      backward-kill-line    # kill to start, not the whole line
bindkey '^K'      kill-line
bindkey '^Y'      yank
bindkey '^_'      undo
bindkey '^[_'     redo

# Ctrl-X Ctrl-E: edit the current command in $EDITOR (ships with zsh).
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

# --- interactive incremental search -----------------------------------------
bindkey '^R' history-incremental-pattern-search-backward
bindkey '^S' history-incremental-pattern-search-forward
# ...and keep the arrow keys working while inside the search
bindkey -M isearch '^[[A' history-incremental-pattern-search-backward
bindkey -M isearch '^[[B' history-incremental-pattern-search-forward

# --- completion menu ---------------------------------------------------------
bindkey '^I'      complete-word
bindkey '^[[Z'    reverse-menu-complete  # shift-tab
bindkey -M menuselect '^[[Z' reverse-menu-complete
bindkey -M menuselect 'h' vi-backward-char
bindkey -M menuselect 'j' vi-down-line-or-history
bindkey -M menuselect 'k' vi-up-line-or-history
bindkey -M menuselect 'l' vi-forward-char
bindkey -M menuselect '^[' send-break     # esc leaves the menu

# --- quality of life widgets -------------------------------------------------

# Alt-. / Alt-m — insert the last word of the previous command.
autoload -Uz copy-earlier-word
zle -N copy-earlier-word
bindkey '^[.' insert-last-word
bindkey '^[m' copy-earlier-word

# Ctrl-Z — suspend, and press it again on the empty line to bring the job back.
_omx_fg() {
  if [[ $#BUFFER -eq 0 ]]; then
    if (( ${#jobstates} )); then
      BUFFER='fg'
      zle accept-line
    fi
  else
    zle push-input
    zle clear-screen
  fi
}
zle -N _omx_fg
bindkey '^Z' _omx_fg

# Alt-c — cd into a subdirectory picked from the completion menu.
_omx_cd_widget() {
  BUFFER='cd '
  CURSOR=3
  zle list-choices
}
zle -N _omx_cd_widget
bindkey '^[c' _omx_cd_widget

# Ctrl-G — clear the line entirely, no matter where the cursor is.
_omx_kill_buffer() { BUFFER=''; CURSOR=0 }
zle -N _omx_kill_buffer
bindkey '^G' _omx_kill_buffer

# Make paste fast and literal: zsh 5.1+ ships bracketed-paste-magic, but the
# quoting variant below is quicker and does not mangle multi-line pastes.
autoload -Uz bracketed-paste-magic
zle -N bracketed-paste bracketed-paste-magic
zstyle ':bracketed-paste-magic' active-widgets '.self-*'
