alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias gs='git status --short'
alias gd='git diff'
alias dc='docker compose'
alias py='uv run python'

if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
  alias fd='fdfind'
fi
