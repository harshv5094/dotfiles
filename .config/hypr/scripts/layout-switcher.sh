#!/usr/bin/env bash

# Define the menu options
layouts=(dwindle master scrolling)

file="$HOME/.config/hypr/sections/layouts.lua"

# Mark the currently active layout
current=$(hyprctl getoption general:layout -j 2>/dev/null | jq -r '.str // empty' 2>/dev/null || true)

options=""
for layout in "${layouts[@]}"; do
  if [ "$layout" = "$current" ]; then
    options+="● $layout"$'\n'
  else
    options+="$layout"$'\n'
  fi
done

# Show the menu using Rofi
choice=$(printf "%s" "$options" |
  rofi -dmenu -i -p " " -location 0 \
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
dwindle | master | scrolling) ;;
*)
  notify-send -u critical "Layout Switcher" "Unknown layout: $choice"
  exit 1
  ;;
esac

if [ -f "$file" ]; then
  if ! sed -i "s/layout = \".*\"/layout = \"$choice\"/" "$file"; then
    notify-send -u critical "Layout Switcher" "Failed to update $file"
    exit 1
  fi

  if ! hyprctl reload >/dev/null 2>&1; then
    notify-send -u critical "Layout Switcher" "Saved $choice, but failed to reload Hyprland"
    exit 1
  fi

  if [ "$choice" = "$current" ]; then
    notify-send -u low "Layout Switcher" "Layout: $choice"
  else
    notify-send -u low "Layout Switcher" "Switched to $choice"
  fi
else
  notify-send "Not found - $file" "It doesn't exist in the directory"
  exit 1
fi
