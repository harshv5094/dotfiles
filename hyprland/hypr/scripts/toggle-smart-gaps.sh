#!/usr/bin/env bash

XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}

CONFIG_FILE="$XDG_CONFIG_HOME/hypr/hyprland.lua"
TARGET_LINE='require("sections.smart_gaps")'

# shellcheck disable=SC2001
if grep -q "^$(echo "$TARGET_LINE" | sed 's/\./\\./g')" "$CONFIG_FILE"; then
  if ! sed -i "s|^${TARGET_LINE}$|-- &|" "$CONFIG_FILE"; then
    notify-send -u critical "Smart Gaps" "Failed to update $CONFIG_FILE"
    exit 1
  fi
  new_state="Off"
else
  if ! sed -i "s|^\s*--\s*${TARGET_LINE}$|${TARGET_LINE}|" "$CONFIG_FILE"; then
    notify-send -u critical "Smart Gaps" "Failed to update $CONFIG_FILE"
    exit 1
  fi
  new_state="On"
fi

if ! hyprctl reload >/dev/null 2>&1; then
  notify-send -u critical "Smart Gaps" "Saved status: $new_state, but failed to reload Hyprland"
  exit 1
fi

notify-send -u low "Smart Gaps" "Status: $new_state"
