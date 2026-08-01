# Colour: one palette that themes, completion and ls all agree on.

autoload -Uz colors && colors

# The palette. Values are anything %F{...} accepts: a name, or a 256-colour
# number. Change these and every omx theme follows.
typeset -gA OMX_COLOR=(
  user      '39'      # blue
  host      '75'
  path      '81'      # cyan
  path_alt  '244'
  git       '114'     # green
  git_dirty '215'     # amber
  git_ahead '141'     # purple
  ok        '76'
  error     '203'     # red
  muted     '244'
  accent    '212'     # pink
  warn      '221'
)

# On a terminal without 256 colours, %F{81} would emit a nonsense escape, so
# fall back to the eight names every terminal understands.
if (( ${terminfo[colors]:-8} < 256 )); then
  OMX_COLOR=(
    user blue  host cyan  path cyan  path_alt white
    git green  git_dirty yellow  git_ahead magenta
    ok green   error red  muted white  accent magenta  warn yellow
  )
fi

# Glyphs. Set OMX_ASCII=1 in your zshrc for a plain-text version.
if [[ $TERM == (dumb|linux) ]] || ! [[ ${LANG}${LC_ALL}${LC_CTYPE} == *(UTF-8|utf8)* ]]; then
  OMX_ASCII=1
fi
if (( ${OMX_ASCII:-0} )); then
  typeset -gA OMX_GLYPH=(
    branch '' prompt '>' ok 'v' error 'x' ahead '^' behind 'v'
    staged '+' unstaged '!' untracked '?' conflict '=' stash '$' clock ''
  )
else
  typeset -gA OMX_GLYPH=(
    branch '' prompt '❯' ok '✔' error '✘' ahead '⇡' behind '⇣'
    staged '●' unstaged '✚' untracked '…' conflict '✖' stash '⚑' clock ''
  )
  # The branch icon needs a patched (Nerd) font, so it is opt-in — without one
  # it renders as an empty box. Set OMX_NERD_FONT=1 if your font has it.
  (( ${OMX_NERD_FONT:-0} )) && OMX_GLYPH[branch]=' '
fi

# ---------------------------------------------------------------- ls / grep

if [[ $OSTYPE == darwin* ]]; then
  export CLICOLOR=1
  export LSCOLORS='exfxcxdxbxGxDxabagacad'
fi

# GNU-style LS_COLORS, also consumed by the completion menu.
export LS_COLORS='di=1;34:ln=1;36:so=1;35:pi=33:ex=1;32:bd=1;33:cd=1;33:su=1;31:sg=1;31:tw=1;34:ow=1;34:*.tar=31:*.zip=31:*.gz=31:*.md=33:*.json=33:*.yml=33:*.yaml=33:*.ts=36:*.tsx=36:*.js=36:*.py=36:*.go=36:*.rs=36'

export GREP_COLORS='mt=1;33:ln=32:fn=35'

# `less` with colour and no clearing of the screen on exit.
export LESS='-R -F -X -i -M'
export PAGER=${PAGER:-less}

# Colourised man pages, using only termcap variables less already understands.
export LESS_TERMCAP_md=$'\e[1;36m'    # bold  -> cyan
export LESS_TERMCAP_me=$'\e[0m'
export LESS_TERMCAP_us=$'\e[4;33m'    # underline -> yellow
export LESS_TERMCAP_ue=$'\e[0m'
export LESS_TERMCAP_so=$'\e[1;44;37m' # search highlight
export LESS_TERMCAP_se=$'\e[0m'
