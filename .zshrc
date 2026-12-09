# History settings
export HISTFILE="$HOME/.zsh_history"
export HISTSIZE=5000
export SAVEHIST=$HISTSIZE

# Zsh specific history options
setopt appendhistory sharehistory hist_ignore_space hist_ignore_all_dups hist_save_no_dups hist_find_no_dups

# Setting fzf default options
export FZF_DEFAULT_OPTS="--reverse --border --bind 'alt-j:down,alt-k:up'"

# Fzf Completion check
# shellcheck disable=SC1094
[[ -f /usr/share/fzf/completion.zsh ]] && source /usr/share/fzf/completion.zsh
# shellcheck disable=SC1094
[[ -f /usr/share/fzf/key-bindings.zsh ]] && source /usr/share/fzf/key-bindings.zsh

# Adding home binary path
export PATH="$HOME/.local/bin:$HOME/bin:$HOME/.config/emacs/bin:$HOME/.cargo/bin:$HOME/.local/share/pnpm/bin:/opt/homebrew/opt/man-db/libexec/bin:$PATH"

# set up XDG folders
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"

# Changing password store directory path
export PASSWORD_STORE_DIR="$HOME/.password/"

# If user is mac
if [[ "$OSTYPE" == "darwin"* && -x "/opt/homebrew/bin/brew" ]]; then
  export HOMEBREW_PREFIX="/opt/homebrew"
  export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}"
  export MANPATH="/opt/homebrew/share/man${MANPATH+:$MANPATH}"
  export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
  export TERM="xterm-256color"
  # shellcheck disable=SC2155
  export GPG_TTY=$(tty)
fi

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [ ! -d "$ZINIT_HOME" ]; then
  # shellcheck disable=SC2086
  mkdir -p "$(dirname $ZINIT_HOME)"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Source/Load zinit
# shellcheck disable=SC1091
source "${ZINIT_HOME}/zinit.zsh"

# Add in zsh plugins
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

# Add in snippets (command-not-found removed: it slows startup and runs a subprocess per prompt)
zinit snippet OMZL::git.zsh
zinit snippet OMZL::completion.zsh
zinit snippet OMZP::git
zinit snippet OMZP::sudo
[[ "$OSTYPE" == "linux"* ]] && zinit snippet OMZP::archlinux
[[ "$OSTYPE" == "darwin"* ]] && zinit snippet OMZP::brew

# Load compinit by default if zsh autocompletions not work
autoload -Uz compinit && compinit
zinit cdreplay -q

# Keybindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# Completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
# shellcheck disable=SC2296
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
# shellcheck disable=SC2016
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
# shellcheck disable=SC2016
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# Open buffer line in editor
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^x^e' edit-command-line

# Bind Magic space command
bindkey " " magic-space

# Basic Aliases
alias ls="ls -F --color=auto"
alias la='ls -AF --color=auto'
alias l='ls -CF --color=auto'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias cpa="cp -rf"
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
  # shellcheck disable=SC1091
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
  export EDITOR=nvim
  export SUDO_EDITOR="nvim"
  export VISUAL=nvim
  export MANPAGER="nvim +Man!"
fi

# Git prompt — robbyrussell-style colors, branch and directory behavior preserved
if [ -f /usr/share/git/completion/git-prompt.sh ]; then
  # shellcheck source=/dev/null
  . /usr/share/git/completion/git-prompt.sh
  setopt PROMPT_SUBST

  __dotfiles_git_dirty() {
    [[ -n "$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain --ignore-submodules -unormal 2>/dev/null)" ]]
  }

  precmd() {
    unset __git_ps1_branch_name
    __git_ps1 "" "" "%s"
    PROMPT="%n:%c"
    if [[ -n "${__git_ps1_branch_name-}" ]]; then
      PROMPT+=" git:(${__git_ps1_branch_name})"
      __dotfiles_git_dirty && PROMPT+=" *"
    fi
    PROMPT+=' %(!.#.$) '
  }
else
  # shellcheck disable=SC2034
  PROMPT='%n:%c %(!.#.$) '
fi

command -v fzf &>/dev/null && eval "$(fzf --zsh)"
command -v gh &>/dev/null && eval "$(gh completion -s zsh)"
command -v zoxide &>/dev/null && eval "$(zoxide init --cmd cd zsh)"

# NVM Directory
[[ -d "$HOME/.config/nvm" ]] && export NVM_DIR="$HOME/.config/nvm"
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh" # This loads nvm
