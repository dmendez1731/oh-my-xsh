# minimal — one line, path and prompt character only, git branch on the right.
#
#   project ❯ _                                                        main

source $OMX_DIR/lib/git-info.zsh

setopt prompt_subst transient_rprompt

PROMPT='%B%F{${OMX_COLOR[path]}}%1~%f%b %(?.%F{${OMX_COLOR[ok]}}.%F{${OMX_COLOR[error]}})${OMX_GLYPH[prompt]}%f '
RPROMPT='$(omx_git_prompt)'
PROMPT2='%F{${OMX_COLOR[muted]}}… %f'
