#!/usr/bin/env bash

# Define your waybar position here
options="top\nbottom\noff"

# The target file
file="$HOME/.config/waybar/config.jsonc"

# Show the menu using Rofi
choice=$(printf "%b" "$options" |
  rofi -dmenu -i -p " " -location 0 \
    -theme-str 'window { width: 180px; }
                listview { columns: 1; lines: 3; spacing: 10px; }
                element { orientation: horizontal; }
                element-text { horizontal-align: 0.5; }')

if [ -z "$choice" ]; then
  exit 1
fi

if [ "$choice" == "off" ]; then
  pkill waybar
  notify-send -u low "Waybar" "Status: off"
else
  if [ -f "$file" ]; then
    sed -i "s/\"position\": \".*\"/\"position\": \"$choice\"/" "$file"
    if ! pgrep waybar; then
      hyprctl dispatch 'hl.dsp.exec_cmd("waybar")'
    else
      pkill waybar && hyprctl dispatch 'hl.dsp.exec_cmd("waybar")'
    fi
    notify-send -u low "Waybar" "Position: $choice"
  else
    notify-send "Not found - $file" "It doesn't exist in the directory"
    exit 1
  fi
fi
