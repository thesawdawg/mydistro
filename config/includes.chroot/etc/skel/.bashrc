# ~/.bashrc: executed by bash for non-login interactive shells.

case $- in
  *i*) ;;
  *) return ;;
esac

HISTCONTROL=ignoreboth
HISTSIZE=2000
HISTFILESIZE=4000
shopt -s histappend checkwinsize

if [ -f /etc/bash_completion ]; then
  . /etc/bash_completion
fi

if [ -f "$HOME/.bash_aliases" ]; then
  . "$HOME/.bash_aliases"
fi

if [ -d /usr/share/nvm ] && [ ! -d "$HOME/.nvm" ]; then
  cp -a /usr/share/nvm "$HOME/.nvm" 2>/dev/null || true
fi

export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
fi
if [ -s "$NVM_DIR/bash_completion" ]; then
  . "$NVM_DIR/bash_completion"
fi

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) PATH="$HOME/.local/bin:$PATH" ;;
esac
export PATH

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi
