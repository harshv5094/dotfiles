#!/usr/bin/env bash
# Hyprland setup for Arch Linux (pacman + an AUR helper).
# Usage: bin/hyprland.sh [-y|--yes]
# Set NO_COLOR=1 to disable colored output.
set -euo pipefail

# -- Colors -- #
if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]]; then
  C_RESET=$'\033[0m'
  C_RED=$'\033[1;31m'
  C_GREEN=$'\033[1;32m'
  C_YELLOW=$'\033[1;33m'
  C_BLUE=$'\033[1;34m'
  C_MAGENTA=$'\033[1;35m'
  C_CYAN=$'\033[1;36m'
else
  C_RESET='' C_RED='' C_GREEN='' C_YELLOW='' C_BLUE='' C_MAGENTA='' C_CYAN=''
fi

# -- Helpers -- #
die() {
  printf '%s%s%s\n' "$C_RED" "$*" "$C_RESET" >&2; exit 1
}
info() { printf '%s\n' "$*"; }
step() { printf '%s%s%s\n' "$C_CYAN" "* $* *" "$C_RESET"; }
ok() { printf '%s%s%s\n' "$C_GREEN" "* $* *" "$C_RESET"; }
header() { printf '\n%s%s%s\n' "$C_BLUE" "** $* **" "$C_RESET"; }
warn() { printf '%s%s%s\n' "$C_YELLOW" "* $* *" "$C_RESET" >&2; }
title() { printf '\n%s%s%s\n' "$C_GREEN" "*** $* ***" "$C_RESET"; }

banner() {
  local -a lines=()
  local -a colors=("$C_BLUE" "$C_BLUE" "$C_CYAN" "$C_CYAN" "$C_MAGENTA" "$C_MAGENTA" "$C_BLUE" "$C_BLUE")
  local i

  mapfile -t lines <<'EOF'
 _                      _                 _ 
| |                    | |               | |
| |__  _   _ _ __  _ __| | __ _ _ __   __| |
| '_ \| | | | '_ \| '__| |/ _` | '_ \ / _` |
| | | | |_| | |_) | |  | | (_| | | | | (_| |
|_| |_|\__, | .__/|_|  |_|\__,_|_| |_|\__,_|
        __/ | |                             
       |___/|_|                             
EOF

  for i in "${!lines[@]}"; do
    printf '%s%s%s\n' "${colors[i]:-}" "${lines[i]}" "$C_RESET"
  done
}

confirm() {
  local reply
  if ((ASSUME_YES)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    warn "Not running interactively, skipping: $1"
    return 1
  fi
  printf '%s%s%s [y/N] ' "$C_YELLOW" "$1" "$C_RESET"
  read -r reply || return 1
  [[ $reply == [yY] || $reply == [yY][eE][sS] ]]
}

backup_path() {
  local target=$1 base backup i=0
  base="$target.bak.$(date +%Y%m%d-%H%M%S)"
  backup=$base
  while [[ -e $backup ]]; do
    i=$((i + 1))
    backup="$base.$i"
  done
  mv -- "$target" "$backup"
  step "Backed up $(basename -- "$target") -> $(basename -- "$backup")"
}

# Walks the device and its parents, so LVM-on-LUKS is detected too.
root_is_encrypted() {
  local source type
  source=$(findmnt -nvo SOURCE /) || return 1
  type=$(lsblk -sno TYPE -- "$source" 2>/dev/null) || return 1
  grep -qx 'crypt' <<<"$type"
}

# -- Options -- #
ASSUME_YES=0
while (($# > 0)); do
  case $1 in
  -y | --yes) ASSUME_YES=1 ;;
  -h | --help)
    info "Usage: ${0##*/} [-y|--yes]"
    info "  -y, --yes  Skip the confirmation before login manager, GRUB and tty changes."
    info "  NO_COLOR=1 disables colored output."
    exit 0
    ;;
  *) die "Unknown option: $1 (try --help)" ;;
  esac
  shift
done

# -- Pre-flight checks -- #
if ((EUID == 0)); then
  die "Please don't run this script as root!"
fi

if ! command -v pacman >/dev/null 2>&1; then
  die "pacman not found. This script only supports Arch Linux based systems."
fi

if [[ $(findmnt -nvo FSTYPE /) == overlay ]]; then
  die "Refusing to run inside a container (overlay root)."
fi

AUR_HELPER=$(command -v paru || command -v yay || true)
ESCALATION_TOOL=$(command -v sudo || command -v doas || true)

[[ -n $AUR_HELPER ]] || die "Neither paru nor yay found. Install an AUR helper first."
[[ -n $ESCALATION_TOOL ]] || die "Neither sudo nor doas found. Install one of them first."
command -v git >/dev/null 2>&1 || die "git is required to clone the wallpapers."

script_dir=$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)
source_dirs=${DOTFILES_DIR:-$(dirname -- "$script_dir")}
XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}

[[ -d $source_dirs/hyprland ]] || die "Expected $source_dirs/hyprland to exist."

# -- Checking config directory -- #
if [[ ! -d $XDG_CONFIG_HOME ]]; then
  info "$XDG_CONFIG_HOME doesn't exist. Creating $XDG_CONFIG_HOME"
  mkdir -p -- "$XDG_CONFIG_HOME"
else
  info "$XDG_CONFIG_HOME exists."
fi

# -- Setup Config Folders -- #
copyFolders() {
  local -a hypr_conf_dirs=('hypr' 'gtk-3.0' 'gtk-4.0' 'mako' 'mpd' 'mpv'
    'nwg-look' 'qt5ct' 'qt6ct' 'rmpc'
    'rofi' 'waybar' 'themes' 'xdg-desktop-portal' 'fcitx5')
  local hypr_dir src dest

  header "Copying my config directories"
  for hypr_dir in "${hypr_conf_dirs[@]}"; do
    src="$source_dirs/hyprland/$hypr_dir"
    dest="$XDG_CONFIG_HOME/$hypr_dir"

    if [[ ! -d $src ]]; then
      warn "Skipping $hypr_dir: $src not found"
      continue
    fi

    if [[ -e $dest ]]; then
      step "$dest exists! Backing it up"
      backup_path "$dest"
    fi

    step "Copying $hypr_dir to $XDG_CONFIG_HOME"
    cp -rf -- "$src" "$XDG_CONFIG_HOME/"
  done
}

configureFcitx() {
  local gtk_settings
  local env_file="$XDG_CONFIG_HOME/environment.d/90-fcitx.conf"

  header "Configuring fcitx input method for GTK and Qt"
  # GTK settings are tracked in hyprland/gtk-*/settings.ini; keep the
  # XWayland im module key in sync (GTK_IM_MODULE itself stays unset for
  # native Wayland text-input-v3).
  for gtk_settings in "$XDG_CONFIG_HOME/gtk-3.0/settings.ini" "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"; do
    mkdir -p -- "$(dirname -- "$gtk_settings")"
    if [[ -L $gtk_settings ]]; then
      gtk_settings=$(readlink -f -- "$gtk_settings")
    fi
    if [[ ! -f $gtk_settings ]]; then
      printf '[Settings]\n' >"$gtk_settings"
    fi
    if ! grep -q '^\[Settings\]$' "$gtk_settings"; then
      printf '\n[Settings]\n' >>"$gtk_settings"
    fi
    if grep -q '^gtk-im-module=' "$gtk_settings"; then
      sed -i 's/^gtk-im-module=.*/gtk-im-module=fcitx/' "$gtk_settings"
    else
      sed -i '/^\[Settings\]$/a gtk-im-module=fcitx' "$gtk_settings"
    fi
  done

  # Qt and XWayland input method environment, kept outside the repo so the
  # script can regenerate it on fresh installs.
  mkdir -p -- "$(dirname -- "$env_file")"
  cat >"$env_file" <<'EOF'
XMODIFIERS=@im=fcitx
QT_IM_MODULE=fcitx
QT_IM_MODULES=wayland;fcitx
SDL_IM_MODULE=fcitx
GLFW_IM_MODULE=ibus
EOF
  step "Configured GTK settings.ini and $env_file for fcitx"
}

# -- My wallpapers -- #
cloneWallpapers() {
  local wall_dir="$HOME/Pictures/wallpapers"
  local repo="https://github.com/harshv5094/wallpapers"

  if [[ -e $wall_dir ]]; then
    header "Backing up existing wallpaper directory"
    backup_path "$wall_dir"
  fi

  mkdir -p -- "$HOME/Pictures"
  header "Cloning my wallpapers"
  git clone -- "$repo" "$wall_dir"
}

# -- Setup my window manager -- #
luksLoginSetup() {
  local target_dir=/etc/systemd/system/getty@tty1.service.d
  local target_file=$target_dir/override.conf
  local login_user=${SUDO_USER:-$USER}
  local config_content

  header "LOCKED: Root is encrypted"
  step "Setting up LUKS login"

  config_content="[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --noreset --noclear --autologin ${login_user} - \${TERM}"

  $ESCALATION_TOOL mkdir -p -- "$target_dir"
  printf '%s\n' "$config_content" | $ESCALATION_TOOL tee "$target_file" >/dev/null
  $ESCALATION_TOOL systemctl daemon-reload

  if [[ -f $HOME/.bash_profile ]]; then
    backup_path "$HOME/.bash_profile"
  fi
  cat >"$HOME/.bash_profile" <<'EOF'
[[ -f $HOME/.bashrc ]] && source "$HOME/.bashrc"

if [[ -z $DISPLAY ]] && [[ $(tty) = /dev/tty1 ]]; then
  printf '%s\n\n' "Starting Hyprland...."
  sleep 1
  start-hyprland
fi
EOF

  if [[ -f $HOME/.zprofile ]]; then
    backup_path "$HOME/.zprofile"
  fi
  cat >"$HOME/.zprofile" <<'EOF'
[[ -f ~/.zshrc ]] && . ~/.zshrc

if [[ -z $DISPLAY ]] && [[ $(tty) = /dev/tty1 ]]; then
  printf '%s\n\n' "Starting Hyprland...."
  sleep 1
  start-hyprland
fi
EOF
}

lyLoginManager() {
  local -a managers=('sddm' 'gdm' 'lightdm' 'lxdm' 'lxdm-gtk3' 'mdm' 'nodm' 'xdm' 'entrance')
  local manager

  header "OPEN: Root is not encrypted"
  step "Setting up login manager (ly)"
  $AUR_HELPER -S --needed --noconfirm ly

  for manager in "${managers[@]}"; do
    if $ESCALATION_TOOL systemctl is-active --quiet "$manager.service"; then
      step "Disabling $manager..."
      $ESCALATION_TOOL systemctl disable --now "$manager.service"
    elif $ESCALATION_TOOL systemctl is-enabled --quiet "$manager.service" 2>/dev/null; then
      step "Disabling $manager (enabled)..."
      $ESCALATION_TOOL systemctl disable "$manager.service"
    fi
  done

  step "Enabling ly..."
  # NOTE: https://codeberg.org/fairyglade/ly/releases/tag/v1.3.0
  # ly@tty2 already declares Conflicts=getty@tty2; disabling it is explicit.
  $ESCALATION_TOOL systemctl disable getty@tty2.service
  $ESCALATION_TOOL systemctl enable ly@tty2.service

  if [[ -d /etc/ly ]]; then
    step "Copying my ly config files"
    if [[ -f /etc/ly/config.ini ]]; then
      $ESCALATION_TOOL cp -n /etc/ly/config.ini /etc/ly/config.ini.bak
    fi
    $ESCALATION_TOOL cp -f "$source_dirs/hyprland/ly/config.ini" /etc/ly/config.ini
  fi

  ok "ly setup complete!"
}

configureGrub() {
  local grub=/etc/default/grub

  if [[ ! -f $grub ]]; then
    return 0
  fi

  if ! command -v grub-mkconfig >/dev/null 2>&1; then
    warn "grub-mkconfig not found, skipping GRUB tweaks"
    return 0
  fi

  header "Tweaking GRUB settings"
  # Only keep the pristine config, never overwrite an existing backup.
  $ESCALATION_TOOL cp -n "$grub" "$grub.bak"

  if root_is_encrypted; then
    step "Setting up plymouth for encrypted system"
    $AUR_HELPER -S --needed --noconfirm plymouth
    if ! grep -q 'splash' "$grub"; then
      $ESCALATION_TOOL sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT="\(.*\)"/GRUB_CMDLINE_LINUX_DEFAULT="\1 splash"/' "$grub"
    fi
  fi

  $ESCALATION_TOOL sed -i 's/^GRUB_DEFAULT=.*/GRUB_DEFAULT=saved/' "$grub"
  $ESCALATION_TOOL sed -i 's/^#GRUB_DISABLE_SUBMENU=.*/GRUB_DISABLE_SUBMENU=y/' "$grub"
  $ESCALATION_TOOL sed -i 's/^#GRUB_SAVEDEFAULT=.*/GRUB_SAVEDEFAULT=true/' "$grub"
  step "Generating GRUB config"
  $ESCALATION_TOOL grub-mkconfig -o /boot/grub/grub.cfg
}

configureTTYFont() {
  local vconsole=/etc/vconsole.conf

  if [[ ! -f $vconsole ]]; then
    return 0
  fi

  header "Changing tty font to terminus"
  $AUR_HELPER -S --needed --noconfirm terminus-font
  $ESCALATION_TOOL sed -i 's/^FONT=.*/FONT=ter-v20b/' "$vconsole"
}

loginSetup() {
  if ! confirm "Apply login manager, GRUB and tty font changes?"; then
    warn "Skipping login manager, GRUB and tty font setup."
    return 0
  fi

  if root_is_encrypted; then
    luksLoginSetup
  else
    lyLoginManager
  fi

  configureGrub
  configureTTYFont
}

installAndConfigureHyprland() {
  local -a packages_list=(
    # Hyprland packages
    "kitty" "hyprland" "hyprlock" "hypridle" "hyprpicker" "hyprpaper" "hyprshutdown"
    "hyprutils" "hyprland-protocols" "hyprtoolkit" "hyprland-guiutils" "base-devel" "cpio" "cmake"
    "uwsm" "rofi" "xdg-desktop-portal-hyprland" "xdg-desktop-portal-gtk" "xdg-utils" "xdg-user-dirs" "xdg-user-dirs-gtk"
    # Base tools
    "wiremix" "brightnessctl" "iwd" "impala" "bluetui" "bluez" "bluez-utils" "playerctl" "gnome-keyring" "topgrade"
    "wl-clipboard" "copyq" "mako" "waybar" "mate-polkit" "mpd" "mpd-mpris" "mpc" "rmpc" "mpv" "nwg-look" "flatpak" "ncdu"
    "libgepub" "libopenraw" "breeze" "libadwaita" "qt5ct" "qt6ct" "qt6-wayland" "speech-dispatcher" "cronie" "usbutils"
    "gnome-themes-extra"
    # Input method
    "fcitx5-im" "fcitx5-m17n"
    # GUI tools
    "firefox" "gnome-disk-utility" "gnome-characters" "easyeffects"
    "transmission-gtk" "seahorse" "timeshift" "gnome-calculator" "ristretto" "evince"
    # File Manager
    "thunar" "tumbler" "thunar-volman" "gvfs-mtp" "gvfs-gphoto2"
    "thunar-media-tags-plugin" "thunar-archive-plugin" "xarchiver"
    # Fonts & Icons
    "noto-fonts" "adwaita-icon-theme-legacy"
    "adwaita-icon-theme" "adwaita-cursors" "adwaita-fonts" "noto-fonts-emoji"
    "noto-fonts-extra" "maplemono-nf" "maplemono-variable" "inter-font"
    "ttf-nerd-fonts-symbols" "ttf-nerd-fonts-symbols-common" "ttf-nerd-fonts-symbols-mono"
    "ttf-hanazono" "noto-fonts-cjk" "papirus-icon-theme" "otf-font-awesome"
    # AUR Packages
    "localsend" "grimblast-git" "xdg-terminal-exec-git"
  )
  local -a user_services=("mpd.service" "mpd-mpris.service")
  local -a system_services=("cronie.service")
  local service

  # NOTE: --noconfirm also skips AUR PKGBUILD review, check the list before running.
  header "Updating the system and installing all packages from the list"
  $AUR_HELPER -Syu --needed --noconfirm "${packages_list[@]}"

  header "Setting up XDG default directories"
  xdg-user-dirs-update
  if command -v xdg-user-dirs-gtk-update >/dev/null 2>&1; then
    xdg-user-dirs-gtk-update || warn "xdg-user-dirs-gtk-update failed (no GUI session?)"
  fi

  header "Enabling systemctl user services"
  for service in "${user_services[@]}"; do
    if ! systemctl --user is-active --quiet "$service"; then
      systemctl --user enable --now "$service"
    fi
  done

  header "Enabling systemctl system services"
  for service in "${system_services[@]}"; do
    if ! $ESCALATION_TOOL systemctl is-active --quiet "$service"; then
      $ESCALATION_TOOL systemctl enable --now "$service"
    fi
  done
}

banner
title "Starting Hyprland Setup"
installAndConfigureHyprland
copyFolders
configureFcitx
cloneWallpapers || warn "Wallpaper clone failed, run the script again later"
loginSetup
title "Hyprland Setup is finished"
