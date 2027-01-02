#!/usr/bin/env bash

# Ensure the config path is set when launched from Hyprland/rofi.
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

SCRIPT_DIR=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/wallpaper-ipc.sh
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/wallpaper-ipc.sh"

# 1. Read the cached wallpaper directory as plain data (never execute it).
if [ -f "$HOME/.cache/current_theme_env" ]; then
  IFS= read -r cached_theme_bg <"$HOME/.cache/current_theme_env" || true
  if [[ -n ${cached_theme_bg:-} && -d $cached_theme_bg ]]; then
    CURRENT_THEME_BG=$cached_theme_bg
  fi
fi

# 2. Fallback if the variable still isn't set
WALLPAPER_DIR="${CURRENT_THEME_BG:-$HOME/Pictures/wallpapers}"

if [ ! -d "$WALLPAPER_DIR" ]; then
  notify-send -u critical "Directory $WALLPAPER_DIR does not exist."
  exit 1
fi

wallpaper=$(find "$WALLPAPER_DIR" -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) |
  awk -F/ '{print $NF "\0icon\x1f" $0}' |
  rofi -dmenu -i -p " " -location 0 \
    -show-icons \
    -theme-str 'window { width: 800px; }
                element-icon { size: 250px; }
                listview { columns: 3; lines: 1; spacing: 10px; }
                element { orientation: vertical; }
                element-text { horizontal-align: 0.5; }')

# Exit if no value is selected
[[ -z "$wallpaper" ]] && exit 0

# Important: Because Rofi now returns the "Display Text" (the basename),
# we must ensure we use the full path.
# To do this safely, we search for the full path based on the filename:
wallpaper_full_path=$(find "$WALLPAPER_DIR" -name "$wallpaper" -print | head -n1)

if [[ -z "$wallpaper_full_path" ]]; then
  notify-send -u critical "Wallpaper Error" "Could not resolve path for $wallpaper"
  exit 1
fi

escaped_path=$(printf '%s' "$wallpaper_full_path" | sed 's/[\\&|]/\\&/g')

# Main Wallpaper Screen (persisted for the next hyprpaper start)
if ! sed -i "s|^[[:space:]]*path = .*|    path = $escaped_path|" "$XDG_CONFIG_HOME/hypr/hyprpaper.conf"; then
  notify-send -u critical "Wallpaper Error" "Failed to update hyprpaper.conf"
  exit 1
fi

# Lock Screen
if ! sed -i "s|^[[:space:]]*path = .*|    path = $escaped_path|" "$XDG_CONFIG_HOME/hypr/lock-background.conf"; then
  notify-send -u critical "Wallpaper Error" "Failed to update lock-background.conf"
  exit 1
fi

# Apply live through hyprpaper IPC; restarts only if needed.
if ! apply_wallpaper "$wallpaper_full_path" cover; then
  notify-send -u critical "Wallpaper Error" "Failed to apply wallpaper via hyprpaper"
  exit 1
fi

notify-send -u low "Wallpaper Applied" "$wallpaper"
