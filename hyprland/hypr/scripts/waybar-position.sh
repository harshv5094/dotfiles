#!/usr/bin/env bash

# Define your waybar position here
positions=(top bottom off)

# The target file
file="$HOME/.config/waybar/config.jsonc"

# Determine the current effective state
if pgrep -x waybar >/dev/null 2>&1; then
  current=$(jq -r '.position // "top"' "$file" 2>/dev/null || true)
  [ -z "$current" ] && current="top"
else
  current="off"
fi

options=""
for position in "${positions[@]}"; do
  if [ "$position" = "$current" ]; then
    options+="● $position"$'\n'
  else
    options+="$position"$'\n'
  fi
done

# Show the menu using Rofi
choice=$(printf "%s" "$options" |
  rofi -dmenu -i -p " " -location 0 \
    -theme-str 'window { width: 180px; }
                listview { columns: 1; lines: 3; spacing: 10px; }
                element { orientation: horizontal; }
                element-text { horizontal-align: 0.5; }')

if [ -z "$choice" ]; then
  exit 1
fi

# Strip the status marker/indentation from the selected row
choice=$(printf "%s" "$choice" | sed 's/^[^a-z]*//')

case "$choice" in
top | bottom | off) ;;
*)
  notify-send -u critical "Waybar" "Unknown position: $choice"
  exit 1
  ;;
esac

if [ "$choice" == "off" ]; then
  pkill -x waybar 2>/dev/null || true
  notify-send -u low "Waybar" "Status: off"
  exit 0
fi

if [ ! -f "$file" ]; then
  notify-send "Not found - $file" "It doesn't exist in the directory"
  exit 1
fi

if ! sed -i "s/\"position\": \".*\"/\"position\": \"$choice\"/" "$file"; then
  notify-send -u critical "Waybar" "Failed to update $file"
  exit 1
fi

if pgrep -x waybar >/dev/null 2>&1; then
  # Reload waybar through its SIGUSR2 handler instead of restarting it.
  if ! pkill -SIGUSR2 -x waybar; then
    pkill -x waybar 2>/dev/null || true
    if ! hyprctl dispatch 'hl.dsp.exec_cmd("waybar")' >/dev/null 2>&1; then
      notify-send -u critical "Waybar" "Failed to restart waybar"
      exit 1
    fi
  fi
else
  if ! hyprctl dispatch 'hl.dsp.exec_cmd("waybar")' >/dev/null 2>&1; then
    notify-send -u critical "Waybar" "Failed to start waybar"
    exit 1
  fi
fi

if [ "$choice" = "$current" ]; then
  notify-send -u low "Waybar" "Position: $choice"
else
  notify-send -u low "Waybar" "Position changed: $choice"
fi
