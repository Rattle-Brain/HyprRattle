#!/usr/bin/env bash
# install.sh — bootstrap this environment on a fresh Arch Linux install.
#
#   git clone <this repo> ~/dotfiles && ~/dotfiles/install.sh
#
# options:
#   --profile NAME   profile to activate (default: concrete)
#   --no-packages    skip pacman / AUR installation
#   --no-dev         skip optional dev toolchains (packages/dev.txt)
#   --no-shell       don't install oh-my-zsh / change login shell
#   --no-greeter     don't install / theme the SDDM login screen
#   --yes            don't ask for confirmation
#
# Everything is copied into the system (~/.local/bin, ~/.config,
# ~/.local/share/forge), so this checkout can be deleted afterwards.
# Re-run from a newer checkout to update. Existing files that differ are
# moved to ~/.local/state/forge/backups/<timestamp>/ (never deleted).
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
PROFILE=concrete
PACKAGES=1
DEV=1
SHELL_SETUP=1
GREETER=1
YES=0

while (($#)); do
  case "$1" in
    --profile) PROFILE="$2"; shift ;;
    --no-packages) PACKAGES=0 ;;
    --no-dev) DEV=0 ;;
    --no-shell) SHELL_SETUP=0 ;;
    --no-greeter) GREETER=0 ;;
    -y|--yes) YES=1 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
  shift
done

t=$'\e[38;2;67;160;146m'; o=$'\e[38;2;208;135;112m'; d=$'\e[2m'; b=$'\e[1m'; z=$'\e[0m'
step() { printf '\n%s▌ %s%s%s\n' "$t" "$b" "$*" "$z"; }
note() { printf '%s  %s%s\n' "$d" "$*" "$z"; }
fail() { printf '%s▌ %s%s\n' "$o" "$*" "$z" >&2; exit 1; }

FAILED=()
[[ -f /etc/arch-release ]] || fail "This installer targets Arch Linux."
[[ $EUID -ne 0 ]] || fail "Run as your normal user (sudo is used where needed)."
[[ -d "$REPO/profiles/$PROFILE" ]] || fail "Unknown profile '$PROFILE'."

pkglist() { grep -v '^\s*#' "$1" | sed 's/#.*//; /^\s*$/d'; }

printf '\n%s%s▌ FORGE%s  %sdotfiles installer · profile: %s%s\n\n' "$t" "$b" "$z" "$d" "$PROFILE" "$z"
note "repo      $REPO"
note "packages  $([[ $PACKAGES == 1 ]] && echo yes || echo skip)   dev: $([[ $DEV == 1 ]] && echo yes || echo skip)   shell: $([[ $SHELL_SETUP == 1 ]] && echo yes || echo skip)"
if [[ $YES == 0 ]]; then
  read -rp "  continue? [Y/n] " a
  [[ -z "$a" || "$a" =~ ^[Yy] ]] || exit 0
fi

# ── packages ────────────────────────────────────────────────────────
# Only what is missing gets installed: `pacman -T` prints the unsatisfied
# names from a list. If a batch fails (e.g. one name vanished from the
# repos), fall back to one-by-one so a single bad entry can't block the rest.
FAILED=()

missing_from() { # file -> names not yet installed
  local pk; pk=$(pkglist "$1")
  [[ -n "$pk" ]] || return 0
  pacman -T $pk 2>/dev/null || true
}

install_repo() { # names...
  (($#)) || return 0
  note "installing: $*"
  if ! sudo pacman -S --needed --noconfirm "$@"; then
    note "batch failed — retrying one by one"
    for p in "$@"; do
      sudo pacman -S --needed --noconfirm "$p" || FAILED+=("$p")
    done
  fi
}

install_aur() { # names...
  (($#)) || return 0
  note "installing (AUR): $*"
  if ! "$AUR" -S --needed --noconfirm "$@"; then
    for p in "$@"; do
      "$AUR" -S --needed --noconfirm "$p" || FAILED+=("$p (AUR)")
    done
  fi
}

if [[ $PACKAGES == 1 ]]; then
  step "prerequisites"
  command -v sudo >/dev/null || fail "sudo is required (pacman -S sudo, then add yourself to wheel)."
  sudo -v || fail "sudo authentication failed."
  sudo pacman -Sy --noconfirm >/dev/null
  install_repo $(pacman -T git base-devel curl 2>/dev/null || true)

  step "repository packages"
  mapfile -t need < <(missing_from "$REPO/packages/pacman.txt")
  if ((${#need[@]})); then install_repo "${need[@]}"; else note "all present"; fi
  if [[ $DEV == 1 ]]; then
    mapfile -t need < <(missing_from "$REPO/packages/dev.txt")
    ((${#need[@]})) && install_repo "${need[@]}"
  fi

  step "AUR helper"
  if command -v yay >/dev/null || command -v paru >/dev/null; then
    note "found $(command -v yay || command -v paru)"
  else
    tmp=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
    rm -rf "$tmp"
  fi
  AUR=$(command -v yay || command -v paru) || fail "no AUR helper available"

  step "AUR packages"
  mapfile -t need < <(missing_from "$REPO/packages/aur.txt")
  if ((${#need[@]})); then install_aur "${need[@]}"; else note "all present"; fi

  step "system services"
  sudo systemctl enable --now NetworkManager.service || true
fi

# ── shell ───────────────────────────────────────────────────────────
if [[ $SHELL_SETUP == 1 ]]; then
  step "zsh + oh-my-zsh"
  if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
      "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  else
    note "oh-my-zsh already installed"
  fi
  if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]]; then
    chsh -s "$(command -v zsh)" || note "could not change shell; run: chsh -s $(command -v zsh)"
  fi
fi

# ── install into the system & activate profile ─────────────────────
step "installing tools, store and shared configs"
"$REPO/forge" install "$REPO"

step "activating profile '$PROFILE'"
"$HOME/.local/bin/forge" switch --fresh "$PROFILE"

# SDDM login screen: installs SDDM if missing, themes it, makes it the display
# manager (asks before replacing another one; --yes replaces it)
if [[ $GREETER == 1 ]]; then
  step "login screen (SDDM)"
  if [[ $PACKAGES == 0 ]] && ! command -v sddm >/dev/null; then
    note "SDDM not installed and --no-packages given — skipped (later: forge greeter)"
  else
    gargs=(install); [[ $YES == 1 ]] && gargs+=(--yes)
    "$HOME/.local/bin/forge" greeter "${gargs[@]}" || FAILED+=("SDDM login screen (retry: forge greeter)")
  fi
fi

# GTK 4 / libadwaita apps read the theme through these css links
if [[ -d /usr/share/themes/Nordic/gtk-4.0 ]]; then
  mkdir -p "$HOME/.config/gtk-4.0"
  for f in gtk.css gtk-dark.css; do
    [[ -e "$HOME/.config/gtk-4.0/$f" ]] || ln -s "/usr/share/themes/Nordic/gtk-4.0/$f" "$HOME/.config/gtk-4.0/$f"
  done
fi
if command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface gtk-theme Nordic 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark 2>/dev/null || true
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
fi

# first data for the widgets
"$HOME/.local/bin/forge-year" --quiet || true
( "$HOME/.local/bin/forge-update" check >/dev/null 2>&1 & ) || true

# monitors.lua for this machine (only inside a running Hyprland)
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" && ! -f "$HOME/.config/forge/monitors.lua" ]]; then
  "$HOME/.local/bin/forge-displays" --generate >/dev/null || true
fi

step "health check"
if [[ $PACKAGES == 1 ]]; then
  # last line of defence: anything a forge tool needs but is still missing
  "$HOME/.local/bin/forge" doctor --fix || true
else
  "$HOME/.local/bin/forge" doctor || true
fi
if ((${#FAILED[@]})); then
  printf '%s▌ could not install: %s%s\n' "$o" "${FAILED[*]}" "$z"
fi

cat <<EOF

${t}${b}done.${z}
  • the SDDM login screen appears at the next boot (picture: forge greeter avatar <image>)
    without SDDM, Hyprland starts after a console login on tty1 (opt out: touch ~/.config/forge/no-autostart)
  • SUPER+SHIFT+P  arrange monitors        SUPER+D  peek the desk
  • SUPER+U        run system upgrade      SUPER+R  launcher
  • ${b}forge switch legacy${z} / ${b}forge switch ${PROFILE}${z} to flip profiles
  • this checkout is no longer needed — everything lives in ~/.local and ~/.config.
    ${b}rm -rf $REPO${z} is safe. To update later: clone again and re-run install.sh.
EOF

# From a bare TTY: offer to go straight into the desktop.
if [[ -z "${WAYLAND_DISPLAY:-}" && -t 0 ]] && command -v start-hyprland >/dev/null; then
  if [[ $YES == 1 ]]; then
    note "log out and back in on tty1 — Hyprland starts automatically"
  else
    read -rp "  start Hyprland now? [Y/n] " a
    [[ -z "$a" || "$a" =~ ^[Yy] ]] && exec start-hyprland
  fi
fi
