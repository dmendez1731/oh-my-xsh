# Shell options. `setopt` with no arguments shows everything currently on.

# --- directories -------------------------------------------------------------
setopt auto_cd                  # `~/code` alone cds there
setopt auto_pushd               # every cd pushes onto the dir stack
setopt pushd_ignore_dups
setopt pushd_minus              # so `cd -2` means what you'd expect
setopt cdable_vars

# --- globbing ----------------------------------------------------------------
setopt extended_glob            # ^ # ~ (...) qualifiers — worth learning
setopt glob_dots                # globs match dotfiles too
setopt numeric_glob_sort
setopt no_case_glob             # `ls *.PNG` matches *.png
unsetopt nomatch                # leave unmatched globs alone instead of erroring

# --- completion --------------------------------------------------------------
setopt always_to_end            # cursor to end of word after completing
setopt complete_in_word
setopt auto_menu
setopt auto_param_slash
setopt no_menu_complete         # don't insert the first match unasked
unsetopt flow_control           # free up ctrl-s / ctrl-q

# --- job control -------------------------------------------------------------
setopt auto_resume              # a bare command name resumes a matching job
setopt long_list_jobs
setopt notify                   # report background jobs immediately
unsetopt bg_nice                # don't renice background jobs
unsetopt hup                    # don't kill background jobs on exit

# --- input / misc ------------------------------------------------------------
setopt interactive_comments     # # comments allowed at the prompt
setopt multios                  # `cmd > a > b` writes to both
setopt rc_quotes                # '' inside single quotes is a literal '
setopt prompt_subst
unsetopt beep
unsetopt correct_all            # autocorrect is more annoying than helpful
setopt no_clobber               # `>` won't overwrite; use `>|` when you mean it

# Characters that count as part of a word for ctrl-w / alt-b / alt-f.
# The default includes / and . which makes deleting a path component painful.
WORDCHARS='*?_-[]~&;!#$%^(){}<>'

# Sane defaults for the umask and file limits.
umask 022
