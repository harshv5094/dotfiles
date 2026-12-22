#!/usr/bin/env bash
# Print the active input method for the waybar custom module

set -euo pipefail

if ! fcitx5-remote --check >/dev/null 2>&1; then
  printf 'EN\n'
  exit 0
fi

state=$(fcitx5-remote)
current=$(fcitx5-remote -n 2>/dev/null || true)

if [[ $state == 2 ]]; then
  case $current in
    m17n_hi_itrans)
      printf 'हि\n'
      exit 0
      ;;
    m17n_mr_itrans)
      printf 'मरा\n'
      exit 0
      ;;
  esac
fi

printf 'EN\n'
