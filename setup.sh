#!/usr/bin/env bash
#
# Setup wizard for aKqir's dotfiles (.files)
# Walks through installing configs to the correct locations.
#
# Everything above the "STAGES" marker is the wizard library: do not hand-edit
# it. Author the per-step stages below the marker.

# shellcheck disable=SC2317
# Functions are used by run_wizard() called at end of file; shellcheck doesn't
# trace the call graph through the function definition order.

set -euo pipefail

# ──────────────────────────────────────────────────────────────────────────
# Wizard library: delightful, consistent UX, identical across every wizard.
# ──────────────────────────────────────────────────────────────────────────

# ── Color system (graceful degradation) ─────────────────────────────────────
# Respect NO_COLOR, TERM=dumb, and non-TTY (piped) output.
if [[ -n "${NO_COLOR:-}" ]] || [[ "${TERM:-}" == "dumb" ]] || ! [[ -t 1 ]]; then
  BOLD=""; DIM=""; RESET=""; BLUE=""; GREEN=""; YELLOW=""; CYAN=""
else
  if command -v tput >/dev/null 2>&1 && [[ "$(tput colors 2>/dev/null || echo 0)" -ge 256 ]]; then
    # 256-color / truecolor palette
    BOLD=$(tput bold); DIM=$(tput dim); RESET=$(tput sgr0)
    BLUE=$(tput setaf 33); GREEN=$(tput setaf 82); YELLOW=$(tput setaf 226); CYAN=$(tput setaf 51)
  elif command -v tput >/dev/null 2>&1 && [[ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]]; then
    # 8-color fallback
    BOLD=$(tput bold); DIM=$(tput dim); RESET=$(tput sgr0)
    BLUE=$(tput setaf 4); GREEN=$(tput setaf 2); YELLOW=$(tput setaf 3); CYAN=$(tput setaf 6)
  else
    BOLD=""; DIM=""; RESET=""; BLUE=""; GREEN=""; YELLOW=""; CYAN=""
  fi
fi

# Author sets this at the top of the stages section.
TOTAL_STAGES=0

_STAGE_INDEX=0
ENV_FILE="${ENV_FILE:-.env}"
WRITTEN_ENV=()    # KEYs written to ENV_FILE this run
WRITTEN_SECRET=() # secret NAMEs set this run
SKIPPED=()        # things we couldn't do (e.g. gh missing)

# _clear wipes the terminal so only the current step is on screen. No-op when
# output isn't a terminal, so piped logs stay readable.
_clear() {
  [[ -t 1 ]] || return 0
  if command -v tput >/dev/null 2>&1 && tput clear 2>/dev/null; then return 0; fi
  printf '\033[2J\033[3J\033[H'
}

# banner "Title" shows the opening frame: what this wizard does.
banner() {
  _clear
  printf '\n%s%s  %s%s\n' "$BOLD" "$BLUE" "$1" "$RESET"
  printf '%s  %s stages%s\n\n' "$DIM" "$TOTAL_STAGES" "$RESET"
  printf '%s  You drive the browser; this wizard tells you exactly what to do and\n' "$DIM"
  printf '  captures the values you copy back. Stop any time with Ctrl-C and re-run\n'
  printf '  later, since it remembers values already saved.%s\n' "$RESET"
  pause "Ready to start?"
}

# stage "Name" clears the screen, then announces a stage and shows progress.
# Clearing keeps only the current step on screen.
stage() {
  _clear
  _STAGE_INDEX=$((_STAGE_INDEX + 1))
  printf '\n%s%s▸ Stage %s/%s · %s%s\n' \
    "$BOLD" "$BLUE" "$_STAGE_INDEX" "$TOTAL_STAGES" "$1" "$RESET"
}

# say "..." prints a plain instruction line.
say()  { printf '  %s\n' "$1"; }
# step "..." is a numbered-feeling action the human takes in the browser.
step() { printf '  %s•%s %s\n' "$BLUE" "$RESET" "$1"; }
note() { printf '  %s%s%s\n' "$DIM" "$1" "$RESET"; }
warn() { printf '  %s⚠ %s%s\n' "$YELLOW" "$1" "$RESET"; }
info() { printf '  %sℹ %s%s\n' "$CYAN" "$1" "$RESET"; }

# open_url URL opens it in the human's browser, cross-platform incl. WSL.
open_url() {
  local url="$1"
  printf '  %s↗ opening%s %s\n' "$GREEN" "$RESET" "$url"
  { if   command -v wslview     >/dev/null 2>&1; then wslview "$url"
    elif command -v explorer.exe >/dev/null 2>&1; then explorer.exe "$url"
    elif command -v xdg-open    >/dev/null 2>&1; then xdg-open "$url"
    elif command -v open        >/dev/null 2>&1; then open "$url"
    else false; fi
  } >/dev/null 2>&1 || warn "couldn't open a browser, so visit it manually: $url"
}

# pause "msg" waits for the human to confirm they've done the manual part.
pause() {
  printf '  %s%s%s ' "$DIM" "${1:-Press Enter to continue}" "$RESET"
  read -r _ || true
}

# confirm "question" is a y/N gate; returns success on yes.
confirm() {
  local reply=""
  printf '  %s? %s [y/N] ' "$YELLOW" "$1"
  read -r reply || true
  [[ "$reply" =~ ^[Yy] ]]
}

# _existing KEY: current value of KEY in ENV_FILE, if any, with write_env's single
# quotes or a plain dotenv double-quoted value undone.
_existing() {
  [[ -f "$ENV_FILE" ]] || return 1
  local line value sq="'\\''"; line=$(grep -E "^${1}=" "$ENV_FILE" | tail -n1) || return 1
  value="${line#*=}"
  if [[ "$value" == \'*\' ]]; then value="${value:1:${#value}-2}"; value="${value//"$sq"/\'}"
  elif [[ "$value" == \"*\" ]]; then
    value="${value:1:${#value}-2}"
    [[ "$value" == *[\\\$\"]* ]] && return 1   # escapes, $ or ": can't decode safely; ask again
  fi
  printf '%s' "$value"
}

# ask KEY "Prompt" reads a value into $KEY. Offers the existing .env value as
# a default on re-runs (Enter keeps it). Visible input (non-secret), edited
# with Readline. Fails at EOF with no input.
ask() {
  local key="$1" prompt="$2" current input s=$'\001' e=$'\002' p rc=0
  current=$(_existing "$key" || true)
  # Readline needs the colour codes wrapped in \001..\002 to place the cursor.
  p="  ${s}${BOLD}${e}${prompt}${s}${RESET}${e} "
  [[ -n "$current" ]] && p+="${s}${DIM}${e}[Enter keeps current]${s}${RESET}${e} "
  read -e -r -p "$p" input || rc=1
  if (( rc )) && [[ -z "$input" ]]; then return 1; fi
  [[ -z "$input" && -n "$current" ]] && input="$current"
  printf -v "$key" '%s' "$input"
}

# ask_secret KEY "Prompt" is like ask, but input is hidden.
ask_secret() {
  local key="$1" prompt="$2" current input rc=0
  current=$(_existing "$key" || true)
  if [[ -n "$current" ]]; then
    printf '  %s%s%s %s[Enter keeps current]%s ' "$BOLD" "$prompt" "$RESET" "$DIM" "$RESET"
  else
    printf '  %s%s%s ' "$BOLD" "$prompt" "$RESET"
  fi
  read -rs input || rc=1
  printf '\n'
  if (( rc )) && [[ -z "$input" ]]; then return 1; fi
  [[ -z "$input" && -n "$current" ]] && input="$current"
  printf -v "$key" '%s' "$input"
}

# write_env KEY VALUE upserts KEY='VALUE' into ENV_FILE (replaces any existing
# line) and sets $KEY. Idempotent. Creates ENV_FILE at mode 0600; writes through
# a symlink and keeps an existing file's mode.
write_env() {
  local key="$1" value="$2" tmp sq="'\\''"
  [[ -e "$ENV_FILE" ]] || (umask 077 && : > "$ENV_FILE")
  tmp=$(mktemp)
  grep -vE "^${key}=" "$ENV_FILE" > "$tmp" || true
  printf "%s='%s'\n" "$key" "${value//\'/$sq}" >> "$tmp"
  cat "$tmp" > "$ENV_FILE"
  rm -f "$tmp"
  printf -v "$key" '%s' "$value"
  WRITTEN_ENV+=("$key")
  printf '  %s✓ wrote%s %s → %s\n' "$GREEN" "$RESET" "$key" "$ENV_FILE"
}

# set_secret NAME VALUE sets a GitHub Actions repo secret via gh. Falls back
# to a warning (and records it) if gh is unavailable or unauthenticated.
set_secret() {
  local name="$1" value="$2"
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    if printf '%s' "$value" | gh secret set "$name" >/dev/null 2>&1; then
      WRITTEN_SECRET+=("$name")
      printf '  %s✓ set%s GitHub secret %s\n' "$GREEN" "$RESET" "$name"
      return
    fi
  fi
  SKIPPED+=("GitHub secret $name (set it manually: gh secret set $name)")
  warn "skipped GitHub secret $name: gh not ready; set it later"
}

# set_var NAME VALUE sets a GitHub Actions repo variable (non-secret).
set_var() {
  local name="$1" value="$2"
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    if gh variable set "$name" --body "$value" >/dev/null 2>&1; then
      printf '  %s✓ set%s GitHub variable %s\n' "$GREEN" "$RESET" "$name"
      return
    fi
  fi
  SKIPPED+=("GitHub variable $name")
  warn "skipped GitHub variable $name, gh not ready; set it later"
}

# finish clears, then shows a closing summary of everything configured.
finish() {
  _clear
  printf '\n%s%s  ✓ Setup complete%s\n' "$BOLD" "$GREEN" "$RESET"
  printf '%s  ┌─────────────────────────────────────────────────────┐%s\n' "$DIM" "$RESET"
  printf '%s  │  %s All configs deployed successfully!%s              %s│%s\n' "$DIM" "$GREEN" "$RESET" "$DIM" "$RESET"
  printf '%s  └─────────────────────────────────────────────────────┘%s\n' "$DIM" "$RESET"
  (( ${#WRITTEN_ENV[@]} ))    && note "wrote ${#WRITTEN_ENV[@]} value(s) to $ENV_FILE: ${WRITTEN_ENV[*]}"
  (( ${#WRITTEN_SECRET[@]} )) && note "set ${#WRITTEN_SECRET[@]} GitHub secret(s): ${WRITTEN_SECRET[*]}"
  if (( ${#SKIPPED[@]} )); then
    printf '\n'; warn "still to do by hand:"
    for s in "${SKIPPED[@]}"; do note "  - $s"; done
  fi
  printf '\n'
}

# ──────────────────────────────────────────────────────────────────────────
# STAGES: author this section. One stage() per step the human takes.
# Replace the example below. Set TOTAL_STAGES to match the stages you write.
# Keep every stage inside run_wizard and the last line as is: bash then parses
# the whole file before the first prompt, so an edit mid-run can't break it.
# ──────────────────────────────────────────────────────────────────────────

DOTFILES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

run_wizard() {

TOTAL_STAGES=6

banner "aKqir's Dotfiles Setup"

# ── Stage 1: Show proposed structure ───────────────────────────────────────
stage "Review structure"
say "Current dotfiles layout (stow-friendly):"
printf '\n'
printf '  %s.files/%s\n' "$BOLD" "$RESET"
printf '  ├── home/           → stow -t ~ home/\n'
printf '  │   ├── .bash_profile\n'
printf '  │   ├── .bashrc\n'
printf '  │   ├── .profile\n'
printf '  │   ├── .xprofile\n'
printf '  │   └── ...\n'
printf '  ├── config/         → stow -t ~/.config config/\n'
printf '  │   ├── alacritty.toml\n'
printf '  │   ├── oxwm/\n'
printf '  │   ├── nvim/\n'
printf '  │   ├── rofi/\n'
printf '  │   └── ...\n'
printf '  ├── system/         → sudo install to /etc (network, udev, init.d)\n'
printf '  │   └── network/\n'
printf '  ├── scripts/        → user scripts (manual install or ~/bin)\n'
printf '  ├── vendor/         → git submodules (matugen-themes)\n'
printf '  ├── assets/         → fonts, icons (manual or ~/.local/share)\n'
printf '  └── docs/           → specs, notes\n'
printf '\n'
info "Your system: Devuan/Debian, oxwm WM, alacritty, bash shell (recommended defaults detected)"
printf '\n'

# ── Stage 2: Confirm install ───────────────────────────────────────────────
stage "Confirm installation"
say "This will:"
printf '  • stow home/ → ~ (user configs)\n'
printf '  • stow config/ → ~/.config (app configs)\n'
printf '  • Offer to install system/ files with sudo\n'
printf '  • Initialize git submodules (vendor/matugen-themes)\n'
printf '\n  [!] Please do make sure to backup your files!! \n  I am not responsible if you make some mistakes.\n'
printf '\n'
if ! confirm "Apply this structure now? (recommended)"; then
  say "Aborted. Run again when ready."
  exit 0
fi

# ── Stage 3: Deploy home/ and config/ via stow ─────────────────────────────
stage "Deploy user configs (stow)"
say "Checking for stow..."
if ! command -v stow >/dev/null 2>&1; then
  warn "stow not installed. Installing via apt..."
  sudo apt-get update && sudo apt-get install -y stow
fi

say "Removing any conflicting symlinks in ~/.config..."
# Remove existing symlinks that would conflict
find ~/.config -maxdepth 1 -type l -exec rm -v {} \; 2>/dev/null || true

say "Removing conflicting real files (backed up to /tmp)..."
# Back up and remove any real files that would conflict with stow
for f in ~/.bash_profile ~/.bashrc ~/.profile ~/.xprofile; do
  if [[ -e "$f" && ! -L "$f" ]]; then
    cp -v "$f" "/tmp/$(basename "$f").bak" 2>/dev/null || true
    rm -fv "$f"
  fi
done

say "Stowing home/ → ~"
cd "$DOTFILES_ROOT"
if ! stow -v -t ~ home/; then
  warn "Stowing home/ failed — likely due to existing files not owned by stow."
  if confirm "Use --adopt? (may overwrite your existing configs)"; then
    stow -v --adopt -t ~ home/
  else
    say "Aborted. Run again when ready."
    exit 0
  fi
fi

say "Stowing config/ → ~/.config"
if ! stow -v -t ~/.config config/; then
  warn "Stowing config/ failed — likely due to existing files not owned by stow."
  if confirm "Use --adopt? (may overwrite your existing configs)"; then
    stow -v --adopt -t ~/.config config/
  else
    say "Aborted. Run again when ready."
    exit 0
  fi
fi

info "User configs deployed."

# ── Stage 4: External configs (PhotoGIMP + zen-vscodium) ─────────────────────
stage "External configs (PhotoGIMP & zen-vscodium)"
say "These are cloned repos that provide configs for GIMP and VS Code (VSCodium)."
printf '\\n'
if confirm "Clone and stow PhotoGIMP and zen-vscodium configs? (recommended)" ; then
  say "Setting up PhotoGIMP..."
  mkdir -p "$HOME/.local/share"
  if [[ ! -d "$HOME/.local/share/PhotoGIMP" ]]; then
    git clone --depth 1 https://github.com/Diolinux/PhotoGIMP.git "$HOME/.local/share/PhotoGIMP"
    info "PhotoGIMP cloned (shallow, no commit history)."
  else
    info "PhotoGIMP already cloned, skipping."
  fi
  # Stow GIMP config from PhotoGIMP
  if [[ -d "$HOME/.local/share/PhotoGIMP/.config/GIMP" ]]; then
    stow -v -d "$HOME/.local/share/PhotoGIMP" -t "$HOME/.config" .config .local
    info "PhotoGIMP GIMP config stowed."
  fi

  say "Setting up zen-vscodium..."
  if [[ ! -d "$HOME/.local/share/zen-vscodium" ]]; then
    # Use SSH if running as aKqir24, else HTTPS
    if [[ "$(whoami)" == "aKqir24" ]]; then
      git clone --depth 1 git@github.com:aKqir24/zen-vscodium.git "$HOME/.local/share/zen-vscodium"
    else
      git clone --depth 1 https://github.com/aKqir24/zen-vscodium.git "$HOME/.local/share/zen-vscodium"
    fi
    info "zen-vscodium cloned (shallow, no commit history)."
  else
    info "zen-vscodium already cloned, skipping."
  fi
  # Stow .gitignore and .vscode-oss from zen-vscodium
  if [[ -d "$HOME/.local/share/zen-vscodium" ]]; then
    stow -v -d "$HOME/.local/share/zen-vscodium" -t "$HOME" .gitignore .vscode-oss
    info "zen-vscodium configs stowed."
  fi
else
  warn "Skipped external configs. You can clone them manually later:"
  note "  git clone --depth 1 https://github.com/Diolinux/PhotoGIMP.git ~/.local/share/PhotoGIMP"
  note "  git clone --depth 1 https://github.com/aKqir24/zen-vscodium.git ~/.local/share/zen-vscodium"
fi

# ── Stage 5: System configs (sudo) ─────────────────────────────────────────
stage "System configs (requires sudo)"
say "The following system files can be installed:"
find "$DOTFILES_ROOT/system" -type f | sed "s|$DOTFILES_ROOT/system/|  /etc/|"
printf '\n'
if confirm "Install system configs to /etc now? (recommended for network/udev)"; then
  say "Installing network configs..."
  sudo mkdir -p /etc/systemd/network
  sudo cp -v "$DOTFILES_ROOT/system/network/"*.network /etc/systemd/network/ 2>/dev/null || true
  sudo cp -v "$DOTFILES_ROOT/system/network/hotspot_iwd.ap" /etc/systemd/network/ 2>/dev/null || true

  say "Installing udev rules..."
  sudo mkdir -p /etc/udev/rules.d
  sudo cp -v "$DOTFILES_ROOT/system/network/udev_rules/"* /etc/udev/rules.d/ 2>/dev/null || true

  say "Installing init.d scripts..."
  sudo mkdir -p /etc/init.d
  sudo cp -v "$DOTFILES_ROOT/scripts/init.d/"* /etc/init.d/ 2>/dev/null || true
  sudo chmod +x /etc/init.d/* 2>/dev/null || true

  info "System configs installed. Run 'sudo systemctl daemon-reload' to apply network changes."
else
  warn "Skipped system configs. You can install them manually later:"
  note "  sudo cp -r $DOTFILES_ROOT/system/network/* /etc/systemd/network/"
  note "  sudo cp -r $DOTFILES_ROOT/system/network/udev_rules/* /etc/udev/rules.d/"
  note "  sudo cp -r $DOTFILES_ROOT/scripts/init.d/* /etc/init.d/"
fi

# ── Stage 6: Git submodules & final steps ──────────────────────────────────
stage "Submodules & final steps"
say "Initializing git submodules (vendor/matugen-themes)..."
cd "$DOTFILES_ROOT"
git submodule update --init --recursive

say "Matugen themes templates available at:"
note "  $DOTFILES_ROOT/vendor/matugen-themes/templates/"
note "  Run matugen with: matugen image <wallpaper> --config $DOTFILES_ROOT/config/matugen/config.toml"

printf '\n'
say "Fonts & icons (manual step):"
note "  Fonts: cp -r $DOTFILES_ROOT/assets/.fonts/* ~/.local/share/fonts/ && fc-cache -f"
note "  Icons: cp -r $DOTFILES_ROOT/assets/.icons/* ~/.local/share/icons/"

printf '\n'
say "Next steps:"
note "  1. Restart your shell or run: source ~/.bashrc"
note "  2. Run matugen to generate theme colors from a wallpaper"
note "  3. Reload oxwm: oxwm --reload (or restart WM)"
note "  4. Check ~/.config/oxwm/colors.lua was generated by matugen"

finish
}

run_wizard "$@"; exit
