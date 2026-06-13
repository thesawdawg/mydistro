# WebWarlock OS developer shell defaults.

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) PATH="$HOME/.local/bin:$PATH" ;;
esac
export PATH

export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
