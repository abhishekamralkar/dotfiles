# ============================================================================
# Environment & Path
# ============================================================================
if [[ "$(uname)" == Darwin ]]; then
    if [[ -x /opt/homebrew/bin/brew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x /usr/local/bin/brew ]]; then
        eval "$(/usr/local/bin/brew shellenv)"
    elif command -v brew >/dev/null; then
        eval "$(brew shellenv)"
    fi
fi

export GOPATH=$HOME/go
export PATH=$PATH:/usr/local/go/bin:$GOPATH/bin:~/bin:~/.local/bin:~/.opencode/bin
export AWS_CLI_AUTO_PROMPT=on

[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

# ============================================================================
# Zinit Plugin Manager Setup
# ============================================================================
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [[ ! -r "$ZINIT_HOME/zinit.zsh" ]]; then
    if [[ -e "$ZINIT_HOME" || -L "$ZINIT_HOME" ]] &&
        ! command rmdir -- "$ZINIT_HOME" 2>/dev/null; then
        if [[ ! -r "$ZINIT_HOME/zinit.zsh" ]]; then
            print -ru2 -- "Zinit checkout at $ZINIT_HOME is incomplete. Move it aside to reinstall."
        fi
    else
        # Publish the checkout only after a successful clone.
        (
            command mkdir -p -- "${ZINIT_HOME:h}" || exit 1
            zinit_staging=$(command mktemp -d "${ZINIT_HOME:h}/.zinit-bootstrap.XXXXXXXX") || exit 1
            {
                command git clone -- https://github.com/zdharma-continuum/zinit.git "$zinit_staging/${ZINIT_HOME:t}" &&
                    [[ -r "$zinit_staging/${ZINIT_HOME:t}/zinit.zsh" ]] &&
                    command mv -n -- "$zinit_staging/${ZINIT_HOME:t}" "${ZINIT_HOME:h}/"
            } always {
                command rm -rf -- "$zinit_staging"
            }
        )
        if [[ ! -r "$ZINIT_HOME/zinit.zsh" ]]; then
            print -ru2 -- "Zinit installation failed. Plugins are disabled for this shell."
        fi
    fi
fi

if [[ -r "$ZINIT_HOME/zinit.zsh" ]]; then
    source "$ZINIT_HOME/zinit.zsh"
fi

# ============================================================================
# Plugins & Completions
# ============================================================================
if (( $+functions[zinit] )); then
    zinit light zsh-users/zsh-completions
    zinit snippet OMZP::git
    zinit snippet OMZP::sudo
    zinit snippet OMZP::aws
    zinit snippet OMZP::kubectl
    zinit snippet OMZP::kubectx
fi

if autoload -Uz compinit && compinit && (( $+functions[zinit] )); then
    zinit cdreplay -q
    if command -v fzf >/dev/null; then
        zinit light Aloxaf/fzf-tab
    fi
fi

if (( $+functions[zinit] )); then
    zinit light zsh-users/zsh-autosuggestions
    zinit light zsh-users/zsh-syntax-highlighting
fi

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compcache"
if command -v eza >/dev/null; then
    zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath'
    zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'eza -1 --color=always $realpath'
fi

# ============================================================================
# Keybindings
# ============================================================================
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# History (Atuin will take over, but we keep these for fallback)
HISTSIZE=100000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
setopt appendhistory sharehistory hist_ignore_space hist_ignore_all_dups
setopt inc_append_history extended_history hist_expire_dups_first hist_verify

# Default editor
export EDITOR='vim'
export VISUAL="$EDITOR"

# ============================================================================
# --- Modern Rust Replacements & Aliases ---
# ============================================================================

# eza (Modern ls)
if command -v eza >/dev/null; then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -lh --icons --git --group-directories-first'
  alias lt='eza --tree --level=2 --icons'
  alias tree="eza --tree --icons"
fi

# bat (Modern cat)
if command -v bat >/dev/null; then
  alias cat='bat --style=plain'
  alias bathelp='bat --plain --language=help'
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
fi

# Search & Disk (rg, fd, dust)
command -v fd >/dev/null && alias find='fd'
command -v rg >/dev/null && alias grep='rg'
command -v dust >/dev/null && alias du='dust'

# System Monitoring & Utilities
command -v kubectl >/dev/null && alias k='kubectl'
command -v tldr >/dev/null && alias man='tldr'
command -v gping >/dev/null && alias ping='gping'
if command -v btm >/dev/null; then
    alias top='btm'
    alias htop='btm'
fi
command -v nvim >/dev/null && alias vim='nvim'

# ============================================================================
# Shell Integrations (Initializations)
# ============================================================================

# Zoxide (Smarter cd)
if command -v zoxide >/dev/null; then
  eval "$(zoxide init zsh)"
  alias cd='z'
fi

# Atuin (Magic Shell History)
if command -v atuin >/dev/null; then
  eval "$(atuin init zsh)"
fi

# FZF
if command -v fzf >/dev/null; then
  if fzf --zsh >/dev/null 2>&1; then
    eval "$(fzf --zsh)"
  else
    [ -f /usr/share/doc/fzf/examples/key-bindings.zsh ] && source /usr/share/doc/fzf/examples/key-bindings.zsh
    [ -f /usr/share/doc/fzf/examples/completion.zsh ] && source /usr/share/doc/fzf/examples/completion.zsh
  fi
fi

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
command -v direnv >/dev/null && eval "$(direnv hook zsh)"

if [[ -f ~/.fzf.zsh ]]; then
    source ~/.fzf.zsh
fi

# Oh My Posh (Prompt)
if command -v oh-my-posh >/dev/null; then
    eval "$(oh-my-posh init zsh --config ~/.config/ohmyposh/base.toml)"
fi

# fnm
FNM_PATH="/opt/homebrew/opt/fnm/bin"
if [ -d "$FNM_PATH" ]; then
  eval "$(fnm env --shell zsh)"
fi
eval "$(fnm env --use-on-cd)"
