# git — aliases and a few functions that are awkward as aliases.

alias g='git'
alias gst='git status -sb'
alias gs='git status'
alias ga='git add'
alias gaa='git add --all'
alias gap='git add --patch'
alias gc='git commit -v'
alias gca='git commit -v --amend'
alias gcan='git commit -v --amend --no-edit'
alias gcm='git commit -m'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gsw='git switch'
alias gswc='git switch -c'
alias gb='git branch'
alias gbd='git branch -d'
alias gbD='git branch -D'
alias gd='git diff'
alias gds='git diff --staged'
alias gdw='git diff --word-diff'
alias gl='git pull'
alias glr='git pull --rebase'
alias gp='git push'
alias gpf='git push --force-with-lease'
alias gpu='git push -u origin HEAD'
alias gf='git fetch --all --prune'
alias gr='git remote -v'
alias grb='git rebase'
alias grbi='git rebase -i'
alias grbc='git rebase --continue'
alias grba='git rebase --abort'
alias gm='git merge'
alias gcp='git cherry-pick'
alias gsta='git stash push'
alias gstp='git stash pop'
alias gstl='git stash list'
alias grs='git restore'
alias grss='git restore --staged'
alias gclean='git clean -fd'
alias gwt='git worktree'

alias glog='git log --oneline --decorate --graph -20'
alias gloga='git log --oneline --decorate --graph --all -30'
alias glp='git log --patch'
alias gwho='git shortlog -sn --no-merges'

# Root of the current repository.
groot() {
  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { print -u2 'not a git repo'; return 1 }
  cd -- $root
}

# The default branch of origin, without guessing.
gmain() {
  local ref
  ref=$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)
  if [[ -n $ref ]]; then
    print -r -- ${ref:t}
  else
    local b
    for b in main master trunk; do
      git show-ref --verify --quiet refs/heads/$b && { print -r -- $b; return }
    done
    print -u2 'could not determine default branch'; return 1
  fi
}

# Switch to the default branch and update it.
gsm() { local b; b=$(gmain) || return; git switch $b && git pull --ff-only }

# Everything you have changed relative to the default branch.
gdm() { local b; b=$(gmain) || return; git diff "origin/$b..." "$@" }

# Commit everything with a message, in one go.
gac() { git add --all && git commit -m "$*" }

# Undo the last commit but keep the changes staged.
gundo() { git reset --soft HEAD~1 }

# Branches sorted by how recently they were touched.
gbr() {
  git for-each-ref --sort=-committerdate refs/heads/ \
    --format='%(color:green)%(committerdate:relative)%(color:reset)|%(color:cyan)%(refname:short)%(color:reset)|%(contents:subject)' \
    | column -ts'|' | head -${1:-20}
}

# Delete local branches whose upstream is gone.
gprune() {
  git fetch --prune
  local -a gone
  gone=( ${(f)"$(git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads/ | awk '$2 == "[gone]" {print $1}')"} )
  (( $#gone )) || { print 'nothing to prune'; return }
  print -l 'would delete:' $gone
  read -q '?delete these? [y/N] ' && { print; git branch -D $gone }
}
