#!/usr/bin/env bash
# Shared helpers for applying wallpapers through hyprpaper's IPC.

# Set the wallpaper on every monitor using hyprpaper >= 0.8 IPC.
# Returns non-zero if any monitor request fails.
set_wallpaper_ipc() {
  local path="$1"
  local fit="${2:-cover}"
  local monitor
  local failed=0
  local -a monitors=()

  mapfile -t monitors < <(hyprctl monitors -j 2>/dev/null | jq -r '.[].name // empty' 2>/dev/null)

  # Fall back to the catch-all monitor selector if no monitors were reported.
  if [ "${#monitors[@]}" -eq 0 ]; then
    monitors=("")
  fi

  for monitor in "${monitors[@]}"; do
    if ! hyprctl hyprpaper wallpaper "$monitor, $path, $fit" >/dev/null 2>&1; then
      failed=1
    fi
  done

  return "$failed"
}

# Apply a wallpaper live via hyprpaper IPC, restarting hyprpaper from the
# already-updated config only if it is not running or IPC is unavailable.
apply_wallpaper() {
  local path="$1"
  local fit="${2:-cover}"

  if pgrep -x hyprpaper >/dev/null 2>&1 && set_wallpaper_ipc "$path" "$fit"; then
    return 0
  fi

  killall -w hyprpaper 2>/dev/null || true
  hyprctl dispatch 'hl.dsp.exec_cmd("hyprpaper")' >/dev/null 2>&1
}
