#!/usr/bin/env bash
set -euo pipefail

# --- Global Directories --- #
SYSTEMD_USER="$HOME/.config/systemd/user/"
CLONE_DIR=""
KANATA_DIR="$HOME/.config/kanata"
AUR_HELPER=$(command -v paru || command -v yay || true)

# --- Command Checker --- #
have() { command -v "$1" &>/dev/null; }

cleanup() {
  if [[ -n $CLONE_DIR && -d $CLONE_DIR ]]; then
    rm -rf -- "$CLONE_DIR"
  fi
}
trap cleanup EXIT

cat <<'EOF'
 _   __                  _        
| | / /                 | |       
| |/ /  __ _ _ __   __ _| |_ __ _ 
|    \ / _` | '_ \ / _` | __/ _` |
| |\  \ (_| | | | | (_| | || (_| |
\_| \_/\__,_|_| |_|\__,_|\__\__,_|
                                  
                                  
EOF

# --- Clonning Repo Mechanism --- #
cloneRepo() {
  CLONE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/home-row-mods.XXXXXX")
  chmod 700 -- "$CLONE_DIR"
  printf "%b\n" "Cloning home-row-mods into ${CLONE_DIR}"
  git clone --depth 1 https://github.com/harshv5094/home-row-mods "$CLONE_DIR"
}

# --- Main Keymods Setup function --- #
setupKanata() {
  # NOTE: Installing Kanata Package
  if have "$AUR_HELPER"; then
    printf "%b\n" "**Installing kanata from $AUR_HELPER**"
    if grep -qE '\[chaotic-aur\]' '/etc/pacman.conf'; then
      printf "%b\n" "** Installing kanata from Chaotic AUR **"
      $AUR_HELPER -S kanata
    else
      printf "%b\n" "** Installing kanata Binary AUR package **"
      $AUR_HELPER -S kanata-bin
    fi
  else
    printf "%b\n" "**Please install $AUR_HELPER aur helper first**"
    exit 1
  fi

  # NOTE: Creating `uinput` and `input` group if missing
  printf "%b\n" "Creating group uinput and input "
  # List of groups to check
  for group in uinput input; do
    if getent group "$group" >/dev/null; then
      printf "%b\n" "Group '$group' already exists. Leaving it unchanged."
    else
      printf "%b\n" "Group '$group' does not exist. Creating it."
      # Explicitly use sudo for group modification commands
      sudo groupadd --system "$group"
    fi
  done

  # NOTE: Adding current user to `uinput` and `input`
  target_user=$(id -un)
  printf "%b\n" "Adding group uinput and input to user $target_user "
  sudo usermod -aG uinput "$target_user"
  sudo usermod -aG input "$target_user"

  printf "%b\n" "Copying rules file"
  sudo install -m 0644 -- "$CLONE_DIR/linux/kanata/99-input.rules" /etc/udev/rules.d/99-input.rules

  printf "%b\n" "Reloading Rules"
  sudo udevadm control --reload-rules && sudo udevadm trigger

  printf "%b\n" "Loading uinput drivers"
  sudo modprobe uinput

  printf "%b\n" "Verifying uinput file"
  if [[ -e /dev/uinput ]]; then
    ls -l /dev/uinput
  else
    printf "%b\n" "/dev/uinput is missing; check the udev rule and module." >&2
  fi

  mkdir -p -- "$SYSTEMD_USER" "$KANATA_DIR"

  printf "%b\n" "Copying Service file"
  install -m 0644 -- "$CLONE_DIR/linux/kanata/kanata.service" "$SYSTEMD_USER/kanata.service"

  printf "%b\n" "Copying kanata config file"
  install -m 0644 -- "$CLONE_DIR/linux/kanata/config.kbd" "$KANATA_DIR/config.kbd"

  printf "%b\n" "** Enabling Services **"
  systemctl --user daemon-reload
  systemctl --user enable kanata.service
  systemctl --user start kanata.service
  systemctl --user status kanata.service || true # check whether the service is running

  printf "%b\n" "** Driver installation is done! Reboot the system to let kanata work properly. **"
}

# --- Rest of the instruction --- #
if [ "$(id -u)" -eq 0 ]; then
  printf "%b\n" "Please do not run this script as root." >&2
  exit 1
fi

if ! have sudo; then
  printf "%b\n" "sudo is required to configure kanata." >&2
  exit 1
fi

printf "%b\n" "***Welcome to Home Mod Row Keybinding setup***"
cloneRepo
setupKanata
