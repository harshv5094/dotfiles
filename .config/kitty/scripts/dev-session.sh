#!/usr/bin/env bash

# Define a persistent cache directory
CACHE_DIR="$HOME/.cache/kitty-sessions"
[[ ! -d $CACHE_DIR ]] && mkdir -p "$CACHE_DIR"

if [ "$#" -eq 1 ]; then
  selected=$1
else
  selected=$(
    find ~/Projects/* -mindepth 1 -maxdepth 1 -type d -not -path '*/.git*' | fzf --style full --layout=reverse \
      --border --padding 1,2 \
      --border-label '** Kitty Sessionizer **' --input-label ' Input ' --header-label ' File Type ' \
      --bind 'focus:transform-header:file --brief {}' \
      --bind 'alt-j:down,alt-k:up' \
      --preview "tree -C --noreport -L 1 {}" \
      --preview-window=right:40%:wrap \
      --ansi
  )
fi

if [ -z "$selected" ]; then
  exit 0
fi

# Reject characters that kitty parses as session line breaks/control input.
if [[ $selected == *[[:cntrl:]]* || $selected == *$'\u0085'* || $selected == *$'\u2028'* || $selected == *$'\u2029'* ]]; then
  printf 'Invalid project path: contains control characters\n' >&2
  exit 1
fi

if [ ! -d "$selected" ]; then
  printf 'Not a directory: %s\n' "$selected" >&2
  exit 1
fi

selected_name=$(basename "$selected" | tr '.' '_')
if [[ -z $selected_name || $selected_name == "/" ]]; then
  printf 'Invalid project name: %s\n' "$selected" >&2
  exit 1
fi
session_file="$CACHE_DIR/$selected_name"
# Prevent kitty's expandvars() from expanding $ in the path.
selected_for_session=$(printf '%s' "$selected" | sed 's/\$/$$/g')

cat >"$session_file" <<EOF
# Tab 1: Neovim
new_tab editor
cd $selected_for_session
launch nvim .

# Tab 2: Neovim
new_tab git
cd $selected_for_session
launch lazygit

# Tab 3: Terminal
new_tab terminal
cd $selected_for_session
launch bash
EOF

kitty --session "$session_file" --detach
[[ "$?" -eq 0 ]] && notify-send -u low "Kitty Sessionizer" "Session: $selected_name"
