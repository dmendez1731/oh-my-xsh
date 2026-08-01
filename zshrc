# ==============================================================================
#  Your Oh My Xsh configuration. This is the file you edit day to day.
#  `omx edit` opens it, `omx reload` applies it.
# ==============================================================================

# --- settings, read before anything loads ------------------------------------
# OMX_ASCII=1                 # plain-text glyphs instead of ✔ ✘ ⇡
# OMX_VI=1                    # vi keybindings instead of emacs
# OMX_GIT_ASYNC=0             # compute git info synchronously
OMX_GIT_UNTRACKED=normal      # 'no' is noticeably faster in huge repos
OMX_PROMPT_DURATION_MIN=2     # show how long a command took, past N seconds
OMX_PROMPT_NEWLINE=1          # blank line between prompts

# --- plugins, loaded in this order -------------------------------------------
omx_plugins=(
  aliases        # ls/cd/grep shortcuts, global and suffix aliases
  git            # git aliases plus groot/gsm/gbr/gprune
  macos          # Finder, clipboard, brew (no-op elsewhere)
  dirjump        # `j <pattern>` — frecency-ranked directory jumping
  sudo           # esc esc to prefix sudo
  title          # terminal title follows your directory and running command
  highlight      # syntax highlighting as you type
  autosuggest    # grey inline suggestion from history
)

# --- theme: omx | minimal | classic ---------------------------------------
OMX_THEME=omx

# --- environment -------------------------------------------------------------
export EDITOR=${EDITOR:-vi}
export VISUAL=$EDITOR
export LANG=${LANG:-en_US.UTF-8}

# --- go ----------------------------------------------------------------------
omx_init

# ==============================================================================
#  Everything below runs after the framework is up.
# ==============================================================================

# nvm costs the better part of a second to source. Load it the first time you
# actually use node, npm, npx or nvm — the shell starts instantly instead.
export NVM_DIR="$HOME/.nvm"
if [[ -s $NVM_DIR/nvm.sh ]]; then
  _omx_load_nvm() {
    unfunction nvm node npm npx yarn pnpm 2>/dev/null
    source $NVM_DIR/nvm.sh
    [[ -s $NVM_DIR/bash_completion ]] && source $NVM_DIR/bash_completion
  }
  for _cmd in nvm node npm npx yarn pnpm; do
    eval "$_cmd() { _omx_load_nvm; command -v $_cmd >/dev/null && $_cmd \"\$@\"; }"
  done
  unset _cmd

  # If a directory has an .nvmrc, switch to it on cd (once nvm is loaded).
  _omx_nvmrc() {
    [[ -f .nvmrc ]] || return
    (( $+functions[nvm] )) || return
    nvm use --silent 2>/dev/null
  }
  add-zsh-hook chpwd _omx_nvmrc
fi

# Your own aliases and functions go here (or in ~/.oh-my-xsh/custom/*.zsh).
