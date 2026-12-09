# shellcheck disable=SC2148
# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Bash Completion Check
# shellcheck disable=SC1091
[[ -f /usr/share/bash-completion/bash_completion ]] && source /usr/share/bash-completion/bash_completion

# Fzf Completion check
# shellcheck disable=SC1091
[[ -f /usr/share/fzf/completion.bash ]] && source /usr/share/fzf/completion.bash
# shellcheck disable=SC1091
[[ -f /usr/share/fzf/key-bindings.bash ]] && source /usr/share/fzf/key-bindings.bash

# Adding home binary path
export PATH="$HOME/.local/bin:$HOME/bin:$HOME/.config/emacs/bin:$HOME/.cargo/bin:$HOME/.local/share/pnpm/bin:/opt/homebrew/opt/man-db/libexec/bin:$PATH"

# set up XDG folders
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"

# Setting up history export
export HISTSIZE=5000
export HISTFILESIZE=10000
export HISTTIMEFORMAT="%F %T " # add timestamp to history

# Don't put duplicate lines in the history and do not add lines that start with a space
export HISTCONTROL=erasedups:ignoredups:ignorespace

# Default fzf options
# shellcheck disable=SC2031
export FZF_DEFAULT_OPTS="--reverse --border --bind 'alt-j:down,alt-k:up'"

# Changing password store directory path
export PASSWORD_STORE_DIR="$HOME/.password/"

# Bash shell options
shopt -s autocd         # change to named directory
shopt -s cdspell        # autocorrects cd misspellings
shopt -s cmdhist        # save multi-line commands in history as single line
shopt -s histappend     # do not overwrite history
shopt -s expand_aliases # expand aliases
shopt -s checkwinsize   # checks term size when bash regains control

# Basic Aliases
alias ls='ls -F --color=auto'
alias la='ls -AF --color=auto'
alias l='ls -CF --color=auto'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias cpa='cp -rf'
alias rma='rm -rf'
alias ..='../'
alias .2='../..'
alias .3='../../..'
alias .4='../../../..'
alias .5='../../../../..'
alias check-gpu-id='lspci | grep -E "VGA|3D" && echo -e "\nPath: /dev/dri/by-path/" && ls -l /dev/dri/by-path'

# QOL Aliases
AUR_HELPER="$(command -v paru || command -v yay)"
if [[ -n "$AUR_HELPER" ]]; then
  # Install packages interactively
  pkgi() {
    echo "Updating database..."
    $AUR_HELPER -Sy >/dev/null || {
      echo "Database sync failed" >&2
      return 1
    }

    pkgs=$($AUR_HELPER -Slq | fzf --border-label "** Install Packages ($AUR_HELPER) **" \
      --height "60%" \
      --multi \
      --preview "${AUR_HELPER} -Sii {1}" \
      --header 'Select package to install (Ctrl-C to cancel)' \
      --preview-window=right:60%)

    # Only run if the string is not empty
    if [[ -n $pkgs ]]; then
      echo "$pkgs" | xargs -ro "$AUR_HELPER" -S
    else
      echo "No packages selected. Exiting..."
    fi
  }

  # Remove packages interactively
  pkgr() {
    pkgs=$($AUR_HELPER -Qq | fzf --border-label "** Remove Packages ($AUR_HELPER) **" \
      --height "60%" \
      --multi \
      --preview "${AUR_HELPER} -Qii {1}" \
      --header 'Select package to remove (Ctrl-C to cancel)' \
      --preview-window=right:60%)

    # Only run if the string is not empty
    if [[ -n $pkgs ]]; then
      echo "$pkgs" | xargs -ro "$AUR_HELPER" -Rns
    else
      echo "No packages selected. Exiting...."
    fi
  }
fi

# Python venv function — only runs when you call `venv_on`
venv_on() {
  # Ensure the virtualenvs directory exists
  if [[ ! -d $HOME/.virtualenvs ]]; then
    mkdir -p "$HOME/.virtualenvs"
  fi

  # Create the base venv if it doesn't exist yet
  if [[ ! -d $HOME/.virtualenvs/base ]]; then
    python -m venv "$HOME/.virtualenvs/base"
  fi

  # Activate it
  # shellcheck disable=1091
  source "$HOME/.virtualenvs/base/bin/activate"
}

# Color fix for wsl machines
if [[ -n "$WSL_DISTRO_NAME" ]] || grep -qi microsoft /proc/version &>/dev/null; then
  export COLORTERM="truecolor"
  export GALLIUM_DRIVER=d3d12
  export LIBVA_DRIVER_NAME=d3d12
fi

# Alias for quickly listening a single song
if command -v fzf &>/dev/null; then
  is_wsl() {
    [[ -n "$WSL_DISTRO_NAME" ]] || grep -qi microsoft /proc/version 2>/dev/null
  }

  listen() {
    local file player

    if is_wsl; then
      player="ffplay.exe -nodisp -autoexit"
    else
      player="play"
    fi

    if pgrep kitty &>/dev/null && ! pgrep tmux &>/dev/null; then
      file=$(kitten choose-files ~/Music/)
    else
      file=$(find ~/Music -iname "*.mp3" | fzf --header='** Select a Song **' --height=60% --prompt="Play > ")
    fi

    if [[ -n $file ]]; then
      $player "$file"
    else
      echo "No file selected. Exiting...."
    fi
  }
fi

if command -v pacman &>/dev/null; then
  alias unlock='sudo rm /var/lib/pacman/db.lck'
  alias orphan='sudo pacman -Rns $(pacman -Qtdq)'
fi

if command -v eza &>/dev/null; then
  alias ll="eza -lg --icons=auto"
  alias lla="eza -lga --icons=auto"
fi

command -v trash &>/dev/null && alias del="trash -v"
command -v fastfetch &>/dev/null && alias neofetch="fastfetch -c examples/13"
command -v lazygit &>/dev/null && alias lg="lazygit"
command -v emacs &>/dev/null && alias tmacs="emacs -nw"

# Changing default editor also setting up default man pager
if command -v nvim &>/dev/null; then
  export EDITOR='nvim'
  export SUDO_EDITOR='nvim'
  export VISUAL='nvim'
  export MANPAGER='nvim +Man!'
fi

# Git prompt — robbyrussell-style colors, branch and directory behavior preserved
if [ -f /usr/share/git/completion/git-prompt.sh ]; then
  # shellcheck source=/dev/null
  . /usr/share/git/completion/git-prompt.sh

  __dotfiles_git_dirty() {
    [ -n "$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain --ignore-submodules -unormal 2>/dev/null)" ]
  }

  __dotfiles_prompt() {
    unset __git_ps1_branch_name
    __git_ps1 "\u:\W" "" " git:(%s"
    if [ -n "${__git_ps1_branch_name-}" ]; then
      PS1+=")"
      __dotfiles_git_dirty && PS1+=" *"
    fi
    PS1+=' \$ '
  }
  PROMPT_COMMAND='__dotfiles_prompt; history -a; history -n'
else
  PROMPT_COMMAND='history -a; history -n'
  PS1='\u:\W \$ '
fi

command -v fzf &>/dev/null && eval "$(fzf --bash)"
command -v gh &>/dev/null && eval "$(gh completion -s bash)"
command -v zoxide &>/dev/null && eval "$(zoxide init --cmd cd bash)"

[[ -d $HOME/.config/nvm ]] && export NVM_DIR="$HOME/.config/nvm"
# shellcheck disable=SC1091
[[ -s $NVM_DIR/nvm.sh ]] && source "$NVM_DIR/nvm.sh" # This loads nvm
# shellcheck disable=SC1091
[[ -s $NVM_DIR/bash_completion ]] && source "$NVM_DIR/bash_completion" # This loads nvm bash_completion
