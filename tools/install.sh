#!/bin/sh
#
# Oh My Xsh installer.
#
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/dmendez1731/oh-my-xsh/main/tools/install.sh)"
#
# Deliberately POSIX sh: it has to run before we know anything about the
# machine, including whether zsh is even installed.
#
# Environment overrides:
#   OMX_DIR    where to install          (default ~/.oh-my-xsh)
#   REPO       owner/name on GitHub      (default dmendez1731/oh-my-xsh)
#   REMOTE     full clone URL            (default https://github.com/$REPO.git)
#   BRANCH     branch to track           (default main)
#
# Flags:
#   --unattended   no prompts, never touch the login shell
#   --no-chsh      install, but leave the login shell alone
#   --keep-zshrc   do not modify ~/.zshrc at all

set -e

OMX_DIR=${OMX_DIR:-$HOME/.oh-my-xsh}
REPO=${REPO:-dmendez1731/oh-my-xsh}
REMOTE=${REMOTE:-https://github.com/${REPO}.git}
BRANCH=${BRANCH:-main}

UNATTENDED=0
NO_CHSH=0
KEEP_ZSHRC=0

for arg in "$@"; do
  case $arg in
    --unattended) UNATTENDED=1; NO_CHSH=1 ;;
    --no-chsh)    NO_CHSH=1 ;;
    --keep-zshrc) KEEP_ZSHRC=1 ;;
    -h|--help)
      sed -n '3,22p' "$0" 2>/dev/null || echo "see the README"
      exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 1 ;;
  esac
done

# ----------------------------------------------------------------- output

setup_color() {
  if [ -t 1 ] && [ -z "${NO_COLOR-}" ] && [ "${TERM-}" != dumb ]; then
    BOLD=$(printf '\033[1m');  DIM=$(printf '\033[2m')
    RED=$(printf '\033[31m');  GREEN=$(printf '\033[32m')
    BLUE=$(printf '\033[34m'); YELLOW=$(printf '\033[33m')
    RESET=$(printf '\033[0m')
  else
    BOLD=; DIM=; RED=; GREEN=; BLUE=; YELLOW=; RESET=
  fi
}

info()  { printf '%s==>%s %s\n' "$BLUE$BOLD" "$RESET" "$1"; }
ok()    { printf '%s  ok%s %s\n' "$GREEN" "$RESET" "$1"; }
warn()  { printf '%swarn%s %s\n' "$YELLOW" "$RESET" "$1"; }
fail()  { printf '%s fail%s %s\n' "$RED$BOLD" "$RESET" "$1" >&2; exit 1; }

has() { command -v "$1" >/dev/null 2>&1; }

# ------------------------------------------------------------ requirements

check_requirements() {
  has git || fail "git is required but not installed."

  has zsh || fail "zsh is required but not installed.
       macOS:  it ships with the system, check your PATH
       Debian: sudo apt install zsh
       Fedora: sudo dnf install zsh"

  version=$(zsh -c 'printf %s "$ZSH_VERSION"' 2>/dev/null || printf '0.0')
  major=${version%%.*}
  rest=${version#*.}
  minor=${rest%%.*}
  case $major in ''|*[!0-9]*) major=0 ;; esac
  case $minor in ''|*[!0-9]*) minor=0 ;; esac

  if [ "$major" -lt 5 ] || { [ "$major" -eq 5 ] && [ "$minor" -lt 8 ]; }; then
    fail "zsh $version is too old — Oh My Xsh needs 5.8 or newer."
  fi
  [ "$major" -eq 5 ] && [ "$minor" -eq 8 ] &&
    warn "zsh 5.8 works, but 5.9+ is recommended (per-consumer highlight tagging)."

  ok "git and zsh $version"
}

# ----------------------------------------------------------------- clone

install_omx() {
  if [ -d "$OMX_DIR/.git" ]; then
    info "Updating the existing install at $OMX_DIR"
    git -C "$OMX_DIR" pull --ff-only origin "$BRANCH" >/dev/null 2>&1 ||
      warn "could not fast-forward — you may have local changes. Skipping update."
    ok "up to date"
    return
  fi

  if [ -e "$OMX_DIR" ] && [ -n "$(ls -A "$OMX_DIR" 2>/dev/null)" ]; then
    fail "$OMX_DIR already exists and is not empty.
       Move it aside, or install elsewhere with:  OMX_DIR=~/somewhere sh install.sh"
  fi

  info "Cloning $REPO into $OMX_DIR"
  git clone --depth=1 --branch "$BRANCH" "$REMOTE" "$OMX_DIR" >/dev/null 2>&1 ||
    fail "clone failed. Check the repository name and your network."
  ok "cloned"
}

# ----------------------------------------------------------------- zshrc

MARK_BEGIN='# >>> Oh My Xsh >>>'
MARK_END='# <<< Oh My Xsh <<<'

setup_zshrc() {
  if [ "$KEEP_ZSHRC" -eq 1 ]; then
    warn "--keep-zshrc: add this to ~/.zshrc yourself:"
    printf '\n  export OMX_DIR="%s"\n  source "$OMX_DIR/omx.zsh"\n  source "$OMX_DIR/zshrc"\n\n' "$OMX_DIR"
    return
  fi

  zshrc="$HOME/.zshrc"

  if [ -f "$zshrc" ] && grep -q "$MARK_BEGIN" "$zshrc" 2>/dev/null; then
    ok "~/.zshrc already sources Oh My Xsh"
    return
  fi

  if [ -f "$zshrc" ]; then
    backup="$zshrc.pre-oh-my-xsh"
    [ -e "$backup" ] && backup="$backup.$(date +%Y%m%d-%H%M%S)"
    cp "$zshrc" "$backup"
    ok "backed up your ~/.zshrc to ${backup##*/}"
  fi

  # Append rather than replace: whatever is already in there (PATH, tokens,
  # other tools' init) keeps working.
  {
    printf '\n%s\n' "$MARK_BEGIN"
    printf 'export OMX_DIR="%s"\n' "$OMX_DIR"
    printf 'source "$OMX_DIR/omx.zsh"\n'
    printf 'source "$OMX_DIR/zshrc"\n'
    printf '%s\n' "$MARK_END"
  } >> "$zshrc"

  ok "wired into ~/.zshrc"
}

# ------------------------------------------------------------ login shell

setup_shell() {
  [ "$NO_CHSH" -eq 1 ] && return

  case "$SHELL" in *zsh) ok "zsh is already your login shell"; return ;; esac

  zsh_path=$(command -v zsh)
  if [ -f /etc/shells ] && ! grep -qx "$zsh_path" /etc/shells; then
    warn "$zsh_path is not listed in /etc/shells — skipping the shell change.
       Add it and run:  chsh -s $zsh_path"
    return
  fi

  printf '\n%sMake zsh your login shell?%s [y/N] ' "$BOLD" "$RESET"
  read -r answer </dev/tty || answer=n
  case $answer in
    [Yy]*)
      # chsh will ask for your password; that is between you and your machine.
      chsh -s "$zsh_path" && ok "login shell set to $zsh_path" ||
        warn "chsh failed — run it yourself:  chsh -s $zsh_path"
      ;;
    *) warn "left your login shell alone. Change it later with: chsh -s $zsh_path" ;;
  esac
}

# ------------------------------------------------------------------ done

banner() {
  printf '\n%s' "$BLUE$BOLD"
  # A quoted heredoc, so none of the backslashes need escaping.
  cat <<'EOF'
   ___  _      __  __      __  __     _
  / _ \| |__  |  \/  |_  _ \ \/ /___ | |__
 | | | | '_ \ | |\/| | | | | \  // __|| '_ \
 | |_| | | | || |  | | |_| | /  \\__ \| | | |
  \___/|_| |_||_|  |_|\__, |/_/\_\___/|_| |_|
                      |___/
EOF
  printf '%s' "$RESET"
  printf '\n  %sA zsh framework with no third-party code in it.%s\n\n' "$DIM" "$RESET"
}

main() {
  setup_color
  banner
  check_requirements
  install_omx
  setup_zshrc
  setup_shell

  printf '\n%sInstalled.%s Start a new shell, or run:  %sexec zsh%s\n' "$GREEN$BOLD" "$RESET" "$BOLD" "$RESET"
  printf '\n  %somx help%s     what you can do\n' "$BOLD" "$RESET"
  printf '  %somx doctor%s   check the install\n' "$BOLD" "$RESET"
  printf '  %somx themes%s   pick a prompt\n' "$BOLD" "$RESET"
  printf '  %somx edit%s     your config (%s/zshrc)\n\n' "$BOLD" "$RESET" "$OMX_DIR"
}

main "$@"
