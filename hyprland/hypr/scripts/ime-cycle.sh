#!/usr/bin/env bash
# Cycle input method: English -> Hindi -> Marathi -> English

set -euo pipefail

if ! fcitx5-remote --check >/dev/null 2>&1; then
  exit 0
fi

state=$(fcitx5-remote)
current=$(fcitx5-remote -n 2>/dev/null || true)

if [[ $state != 2 || $current == keyboard-us ]]; then
  fcitx5-remote -s m17n_hi_itrans
  fcitx5-remote -o
elif [[ $current == m17n_hi_itrans ]]; then
  fcitx5-remote -s m17n_mr_itrans
  fcitx5-remote -o
else
  fcitx5-remote -c
fi
