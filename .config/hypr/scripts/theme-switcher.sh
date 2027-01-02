#!/usr/bin/env bash

# Switches themes for various applications based on user selection from rofi.

# --- Configuration ---
XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}

SCRIPT_DIR=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DOTFILES_DIR=$(cd -P -- "$SCRIPT_DIR/../../.." && pwd)
HYPR_THEMES_DIR="$DOTFILES_DIR/.config/themes"
TEMPLATES_DIR="$HYPR_THEMES_DIR/templates"

# shellcheck source=lib/wallpaper-ipc.sh
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/wallpaper-ipc.sh"

declare -A TARGETS=(
  ["kitty.conf.tmpl"]="$XDG_CONFIG_HOME/kitty/current-theme.conf"
  ["mako.ini.tmpl"]="$XDG_CONFIG_HOME/mako/config"
  ["waybar.css.tmpl"]="$XDG_CONFIG_HOME/waybar/colors.css"
  ["rofi.rasi.tmpl"]="$XDG_CONFIG_HOME/rofi/colors.rasi"
  ["rmpc.ron.tmpl"]="$XDG_CONFIG_HOME/rmpc/themes/default.ron"
  ["lazygit.yml.tmpl"]="$XDG_CONFIG_HOME/lazygit/config.yml"
  ["btop.theme.tmpl"]="$XDG_CONFIG_HOME/btop/themes/current.theme"
)

# --- Functions ---

# Presents a theme selection menu using rofi.
select_theme() {
  local options="" dir name
  for dir in "$HYPR_THEMES_DIR"/*/; do
    dir=${dir%/}
    name=${dir##*/}
    [[ -f "$dir/theme.env" ]] && options+="$name"$'\n'
  done
  printf "%s" "$options" |
    rofi -dmenu -i -p " " -location 0 \
      -theme-str 'window { width: 200px; }
                  listview { columns: 1; lines: 2; spacing: 10px; }
                  element { orientation: vertical; }
                  element-icon { size: 250px; }
                  element-text { horizontal-align: 0.5; }'
}

# Validates that the selected theme is a single safe path component inside
# the themes directory and has a theme.env file.
validate_theme() {
  local name=$1

  [[ -n $name && $name != "." && $name != ".." ]] || return 1
  [[ $name =~ ^[A-Za-z0-9._-]+$ ]] || return 1
  [[ -f "$HYPR_THEMES_DIR/$name/theme.env" ]] || return 1
}

# Loads theme.env into THEME_VARS and sets app variables for update_*.
load_theme_vars() {
  theme=$1
  theme_env="$HYPR_THEMES_DIR/$theme/theme.env"

  declare -gA THEME_VARS=()
  while IFS= read -r line || [[ -n $line ]]; do
    [[ $line =~ ^[[:space:]]*(#|$) ]] && continue
    key=${line%%=*}
    value=${line#*=}
    THEME_VARS["$key"]=$value
  done <"$theme_env"

  gtk_theme=${THEME_VARS[gtk_theme]:-}
  gtk_color_scheme=${THEME_VARS[gtk_color_scheme]:-}
  gtk_prefer_dark=${THEME_VARS[gtk_prefer_dark]:-1}
  icon_theme=${THEME_VARS[icon_theme]:-}
  bat_theme=${THEME_VARS[bat_theme]:-}
  qt_color=${THEME_VARS[qt_color]:-}
  emacs_theme=${THEME_VARS[emacs_theme]:-}
}

# Renders theme templates to their respective target directories.
render_theme_files() {
  for tmpl in "${!TARGETS[@]}"; do
    source_file="$TEMPLATES_DIR/$tmpl"
    target_file="${TARGETS[$tmpl]}"
    [ -f "$source_file" ] || continue

    content=$(<"$source_file")
    for key in "${!THEME_VARS[@]}"; do
      content=${content//"{{$key}}"/"${THEME_VARS[$key]}"}
    done

    if [[ $content == *"{{"* ]]; then
      notify-send "Theme Error" "Unreplaced placeholder in template: $tmpl" 2>/dev/null || true
    fi

    printf '%s\n' "$content" >"$target_file"
  done
}

# Updates GTK and icon themes.
update_gtk() {
  # Fall back to dark when a theme does not define this variable.
  gtk_prefer_dark=${gtk_prefer_dark:-1}

  if command -v gsettings &>/dev/null; then
    # shellcheck disable=SC2154
    gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme"
    # shellcheck disable=SC2154
    gsettings set org.gnome.desktop.interface color-scheme "$gtk_color_scheme"
    # shellcheck disable=SC2154
    gsettings set org.gnome.desktop.interface icon-theme "$icon_theme"
  fi

  # gtk-application-prefer-dark-theme is a GTK settings.ini key, not a
  # gsettings schema key. gsettings has no equivalent option; the closest is
  # org.gnome.desktop.interface color-scheme (set above).
  for gtk_settings in "$XDG_CONFIG_HOME/gtk-3.0/settings.ini" "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"; do
    [ -f "$gtk_settings" ] || continue
    if grep -q '^gtk-application-prefer-dark-theme=' "$gtk_settings"; then
      sed -i "s/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=$gtk_prefer_dark/" "$gtk_settings"
    else
      printf 'gtk-application-prefer-dark-theme=%s\n' "$gtk_prefer_dark" >>"$gtk_settings"
    fi
  done

  # Link GTK4 assets
  gtk_theme_dir="$HOME/.themes/$gtk_theme"
  gtk4_config_dir="$XDG_CONFIG_HOME/gtk-4.0"
  if [ -d "$gtk_theme_dir/gtk-4.0" ]; then
    mkdir -p "$gtk4_config_dir"
    ln -sf "$gtk_theme_dir/gtk-4.0/assets" "$gtk4_config_dir/assets"
    ln -sf "$gtk_theme_dir/gtk-4.0/gtk.css" "$gtk4_config_dir/gtk.css"
    ln -sf "$gtk_theme_dir/gtk-4.0/gtk-dark.css" "$gtk4_config_dir/gtk-dark.css"
    if [ -f "$gtk4_config_dir/settings.ini" ]; then
      sed -i "s/^gtk-theme-name=.*/gtk-theme-name=$gtk_theme/" "$gtk4_config_dir/settings.ini"
      sed -i "s/^gtk-icon-theme-name=.*/gtk-icon-theme-name=$icon_theme/" "$gtk4_config_dir/settings.ini"
    fi
  fi

  # Update GTK3 settings
  gtk3_config_dir="$XDG_CONFIG_HOME/gtk-3.0"
  if [ -d "$gtk3_config_dir" ] && [ -f "$gtk3_config_dir/settings.ini" ]; then
    sed -i "s/^gtk-theme-name=.*/gtk-theme-name=$gtk_theme/" "$gtk3_config_dir/settings.ini"
    sed -i "s/^gtk-icon-theme-name=.*/gtk-icon-theme-name=$icon_theme/" "$gtk3_config_dir/settings.ini"
  fi
}

# Overrides the Flatpak theme.
update_flatpak() {
  if command -v flatpak &>/dev/null; then
    # shellcheck disable=SC2154
    flatpak override --user --env=GTK_THEME="$gtk_theme" --env=ICON_THEME="$icon_theme" \
      --filesystem=xdg-config/gtk-3.0 --filesystem=xdg-config/gtk-4.0 \
      --filesystem=~/.themes --filesystem=~/.icons
  fi
}

# Updates QT5 and QT6 themes.
update_qt() {
  qt5_conf="$XDG_CONFIG_HOME/qt5ct/qt5ct.conf"
  # shellcheck disable=SC2154
  if [ -f "$qt5_conf" ]; then
    sed -i "s/icon_theme=.*/icon_theme=$icon_theme/" "$qt5_conf"
    sed -i "s|color_scheme_path=.*|color_scheme_path=/usr/share/qt5ct/colors/$qt_color.conf|" "$qt5_conf"
  fi

  # shellcheck disable=SC2154
  qt6_conf="$XDG_CONFIG_HOME/qt6ct/qt6ct.conf"
  if [ -f "$qt6_conf" ]; then
    sed -i "s/icon_theme=.*/icon_theme=$icon_theme/" "$qt6_conf"
    sed -i "s|color_scheme_path=.*|color_scheme_path=/usr/share/qt6ct/colors/$qt_color.conf|" "$qt6_conf"
  fi
}

# Updates the bat (cat clone) theme.
update_bat() {
  # shellcheck disable=SC2154
  if command -v bat &>/dev/null && [ -f "$XDG_CONFIG_HOME/bat/config" ] && [ -n "$bat_theme" ]; then
    sed -i "s/--theme=.*/--theme=\"$bat_theme\"/" "$DOTFILES_DIR/.config/bat/config"
    bat cache --build &>/dev/null
  fi
}

# Sets a random wallpaper from the theme's directory.
update_wallpaper() {
  theme=$1
  wallpaper_dir="$HOME/Pictures/wallpapers/$theme/"

  # Cache the wallpaper directory as plain data for other scripts/processes.
  mkdir -p -- "$HOME/.cache"
  printf '%s\n' "$wallpaper_dir" >~/.cache/current_theme_env
  export CURRENT_THEME_BG="$wallpaper_dir"

  if [ ! -d "$wallpaper_dir" ]; then
    command -v notify-send &>/dev/null && notify-send "Wallpaper Error" "Directory not found: $wallpaper_dir"
    return
  fi

  wallpaper=$(find "$wallpaper_dir" -type f \( -iname \*.png -o -iname \*.jpg -o -iname \*.jpeg -o -iname \*.webp \) | shuf -n1)

  if [ -z "$wallpaper" ]; then
    command -v notify-send &>/dev/null && notify-send "Wallpaper Error" "No wallpaper images found in $wallpaper_dir"
    return
  fi

  escaped_path=$(printf '%s' "$wallpaper" | sed 's/[\\&|]/\\&/g')

  # Main Wallpaper Screen (persisted for the next hyprpaper start)
  sed -i "s|^[[:space:]]*path = .*|    path = $escaped_path|" "$XDG_CONFIG_HOME/hypr/hyprpaper.conf"
  # Lock Screen
  sed -i "s|^[[:space:]]*path = .*|    path = $escaped_path|" "$XDG_CONFIG_HOME/hypr/lock-background.conf"

  # Apply live through hyprpaper IPC; restarts only if needed.
  if ! apply_wallpaper "$wallpaper" cover; then
    command -v notify-send &>/dev/null && notify-send -u critical "Wallpaper Error" "Failed to apply wallpaper via hyprpaper"
  fi
}

# Updates the Emacs theme.
update_emacs() {
  # shellcheck disable=SC2154
  if command -v emacs &>/dev/null && [ -n "$emacs_theme" ]; then
    for config_file in "$XDG_CONFIG_HOME/emacs/init.el" "$XDG_CONFIG_HOME/emacs/README.org"; do
      [ -f "$config_file" ] && sed -i -E "s/\(load-theme '[^']+ t\)/(load-theme '$emacs_theme t)/" "$config_file"
    done

    if command -v emacsclient &>/dev/null; then
      emacsclient -e "(progn (mapc #'disable-theme custom-enabled-themes) (load-theme '$emacs_theme t))" &>/dev/null || true
    fi
  fi
}

# Reloads services to apply theme changes.
reload_services() {
  command -v makoctl &>/dev/null && makoctl reload
  pgrep -x kitty &>/dev/null && kill -SIGUSR1 "$(pgrep -x kitty)"
  if pgrep -x waybar &>/dev/null; then
    pkill -SIGUSR2 -x waybar || true
  fi
}

# --- Main ---
main() {
  choice=$(select_theme)

  if [[ -z "$choice" ]]; then
    exit 0
  fi

  if ! validate_theme "$choice"; then
    command -v notify-send >/dev/null && notify-send -u critical "Theme Error" "Invalid theme: $choice"
    exit 1
  fi

  load_theme_vars "$choice"
  render_theme_files
  update_gtk
  update_flatpak
  update_qt
  update_bat
  update_wallpaper "$choice"
  update_emacs

  reload_services
  command -v notify-send >/dev/null && notify-send "Theme Switcher" "Switched to $choice"
}

main "$@"
