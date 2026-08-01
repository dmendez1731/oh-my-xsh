#!/bin/sh
#
# Oh My Xsh uninstaller. Removes the block the installer added to ~/.zshrc,
# then optionally the framework and its cache.
#
#   sh ~/.oh-my-xsh/tools/uninstall.sh
#
# Flags:
#   --unattended   no prompts; removes the framework, keeps the cache
#   --purge        also delete the cache (history, dirjump database)

set -e

OMX_DIR=${OMX_DIR:-$HOME/.oh-my-xsh}
CACHE_DIR=${OMX_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-xsh}

UNATTENDED=0
PURGE=0
for arg in "$@"; do
  case $arg in
    --unattended) UNATTENDED=1 ;;
    --purge)      PURGE=1 ;;
    *) echo "unknown option: $arg" >&2; exit 1 ;;
  esac
done

if [ -t 1 ] && [ -z "${NO_COLOR-}" ]; then
  BOLD=$(printf '\033[1m'); GREEN=$(printf '\033[32m')
  YELLOW=$(printf '\033[33m'); RESET=$(printf '\033[0m')
else
  BOLD=; GREEN=; YELLOW=; RESET=
fi
ok()   { printf '%s  ok%s %s\n' "$GREEN" "$RESET" "$1"; }
warn() { printf '%swarn%s %s\n' "$YELLOW" "$RESET" "$1"; }

confirm() {
  [ "$UNATTENDED" -eq 1 ] && return 0
  printf '%s%s%s [y/N] ' "$BOLD" "$1" "$RESET"
  read -r answer </dev/tty || answer=n
  case $answer in [Yy]*) return 0 ;; *) return 1 ;; esac
}

zshrc="$HOME/.zshrc"

# --- 1. unhook from .zshrc ---------------------------------------------------
if [ -f "$zshrc" ] && grep -q '# >>> Oh My Xsh >>>' "$zshrc"; then
  cp "$zshrc" "$zshrc.pre-uninstall"
  sed '/# >>> Oh My Xsh >>>/,/# <<< Oh My Xsh <<</d' "$zshrc" > "$zshrc.tmp" &&
    mv "$zshrc.tmp" "$zshrc"
  ok "removed the Oh My Xsh block from ~/.zshrc (copy at .zshrc.pre-uninstall)"
else
  warn "no Oh My Xsh block found in ~/.zshrc — edit it by hand if you added it yourself"
fi

# --- 2. offer the original back ----------------------------------------------
if [ -f "$zshrc.pre-oh-my-xsh" ]; then
  if confirm "Restore the ~/.zshrc from before Oh My Xsh was installed?"; then
    mv "$zshrc.pre-oh-my-xsh" "$zshrc"
    ok "restored your original ~/.zshrc"
  fi
fi

# --- 3. the framework itself -------------------------------------------------
if [ -d "$OMX_DIR" ]; then
  if confirm "Delete $OMX_DIR?"; then
    rm -rf "$OMX_DIR"
    ok "removed $OMX_DIR"
  else
    warn "kept $OMX_DIR"
  fi
fi

# --- 4. cache (history lives here — ask separately) --------------------------
if [ -d "$CACHE_DIR" ]; then
  if [ "$PURGE" -eq 1 ]; then
    rm -rf "$CACHE_DIR"
    ok "removed $CACHE_DIR"
  else
    warn "kept $CACHE_DIR — your shell history is in there.
       Delete it with:  rm -rf $CACHE_DIR"
  fi
fi

printf '\n%sDone.%s Start a new shell.\n' "$BOLD" "$RESET"
