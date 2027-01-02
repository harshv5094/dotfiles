#!/usr/bin/env bash
set -euo pipefail

# -- Node JS Banner -- #
cat <<'EOF'
 _   _           _          ___ _____   _____          _        _ _       _   _             
| \ | |         | |        |_  /  ___| |_   _|        | |      | | |     | | (_)            
|  \| | ___   __| | ___      | \ `--.    | | _ __  ___| |_ __ _| | | __ _| |_ _  ___  _ __  
| . ` |/ _ \ / _` |/ _ \     | |`--. \   | || '_ \/ __| __/ _` | | |/ _` | __| |/ _ \| '_ \ 
| |\  | (_) | (_| |  __/ /\__/ /\__/ /  _| || | | \__ \ || (_| | | | (_| | |_| | (_) | | | |
\_| \_/\___/ \__,_|\___| \____/\____/   \___/_| |_|___/\__\__,_|_|_|\__,_|\__|_|\___/|_| |_|
                                                                                            
                                                                                            
EOF

# -- Running installation script -- #
NVM_INSTALL_URL="https://raw.githubusercontent.com/nvm-sh/nvm/v0.41.0/install.sh"
NVM_INSTALL_SHA256="045932fe05f0d4247c946f2ec0ec4026dbfd8ce88a5f67ea28d8ea833227f48b"

installer=$(mktemp) || exit 1
trap 'rm -f -- "$installer"' EXIT

printf '%s\n' "Downloading nvm installer..."
if ! curl --fail --show-error --silent --proto '=https' --tlsv1.2 -o "$installer" "$NVM_INSTALL_URL"; then
  printf 'Failed to download nvm installer.\n' >&2
  exit 1
fi

actual_sha256=$(sha256sum -- "$installer" | awk '{print $1}')
if [[ $actual_sha256 != "$NVM_INSTALL_SHA256" ]]; then
  printf 'nvm installer checksum mismatch: expected %s, got %s\n' "$NVM_INSTALL_SHA256" "$actual_sha256" >&2
  exit 1
fi

bash -- "$installer"

# -- Checking bashrc for nvm variables and paths -- #
if ! grep -q -A3 "NVM_DIR" ~/.bashrc; then
  cat <<EOF | tee -a "$HOME/.bashrc"
[[ -d "$HOME/.config/nvm" ]] && export NVM_DIR="$HOME/.config/nvm"
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh" # This loads nvm
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion" # This loads nvm bash_completion
EOF
fi

# -- Checking zshrc for nvm variables and paths -- #
if ! grep -q -A3 "NVM_DIR" ~/.zshrc; then
  cat <<EOF | tee -a "$HOME/.zshrc"
[[ -d "$HOME/.config/nvm" ]] && export NVM_DIR="$HOME/.config/nvm"
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh" # This loads nvm
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion" # This loads nvm bash_completion
EOF
fi

## -- Adding default package for nvm -- #
# if [[ ! -f "$HOME/.config/nvm/default-packages" ]]; then
#   cat <<EOF | tee -a "$HOME/.config/nvm/default-packages"
# yarn
# EOF
# fi
