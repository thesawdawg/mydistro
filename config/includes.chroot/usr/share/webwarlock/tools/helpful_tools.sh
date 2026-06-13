#!/usr/bin/env bash
set -euo pipefail

APT_UPDATED=0

if [ "${EUID}" -eq 0 ]; then
  SUDO=()
else
  SUDO=(sudo)
fi

need_sudo() {
  if [ "${#SUDO[@]}" -gt 0 ]; then
    sudo -v
  fi
}

ask() {
  local prompt="$1"
  local answer
  read -r -p "$prompt [y/N] " answer
  case "$answer" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

apt_update_once() {
  if [ "$APT_UPDATED" -eq 0 ]; then
    "${SUDO[@]}" apt-get update
    APT_UPDATED=1
  fi
}

pkg_available() {
  apt-cache show "$1" >/dev/null 2>&1
}

pkg_installed() {
  dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'
}

install_apt_packages() {
  local missing=()
  local skipped=()
  local pkg

  apt_update_once

  for pkg in "$@"; do
    if ! pkg_available "$pkg"; then
      skipped+=("$pkg")
    elif ! pkg_installed "$pkg"; then
      missing+=("$pkg")
    fi
  done

  if [ "${#skipped[@]}" -gt 0 ]; then
    printf 'Skipped unavailable packages: %s\n' "${skipped[*]}"
  fi

  if [ "${#missing[@]}" -eq 0 ]; then
    printf 'Requested packages are already installed or unavailable.\n'
    return 0
  fi

  "${SUDO[@]}" apt-get install -y --no-install-recommends "${missing[@]}"
}

ensure_flathub() {
  if ! command -v flatpak >/dev/null 2>&1; then
    install_apt_packages flatpak
  fi
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
}

install_desktop_utilities() {
  printf '\nDesktop utilities are optional user tools. No background services are enabled by this option.\n\n'
  if ask "Install Flameshot, CopyQ, KeePassXC, FileZilla, and Remmina"; then
    need_sudo
    install_apt_packages flameshot copyq keepassxc filezilla remmina
  fi
}

install_system_utilities() {
  printf '\nSystem utilities include partitioning, package, backup, and process tools.\n\n'
  if ask "Install GParted, Synaptic, Timeshift, and btop"; then
    need_sudo
    install_apt_packages gparted synaptic timeshift btop
  fi
}

install_fonts() {
  printf '\nDeveloper-friendly fonts will be installed when available in Ubuntu repositories.\n\n'
  if ask "Install Fira Code and JetBrains Mono fonts"; then
    need_sudo
    install_apt_packages fonts-firacode fonts-jetbrains-mono
  fi
}

install_flatpak_utilities() {
  printf '\nFlatpak utilities will be installed for the current user from Flathub.\n\n'
  if ask "Install Flatseal and Warehouse from Flathub"; then
    ensure_flathub
    for app in com.github.tchx84.Flatseal io.github.flattool.Warehouse; do
      if flatpak info --user "$app" >/dev/null 2>&1; then
        printf '%s is already installed.\n' "$app"
      elif ! flatpak install --user -y flathub "$app"; then
        printf 'Skipped Flatpak app: %s\n' "$app" >&2
      fi
    done
  fi
}

show_menu() {
  cat <<'EOF'

Helpful WebWarlock OS Tools

1. Desktop utilities
2. System utilities
3. Developer fonts
4. Flatpak utilities
5. Run all categories with prompts
0. Exit

EOF
}

main() {
  while true; do
    show_menu
    read -r -p "Choose an option: " choice
    case "$choice" in
      1) install_desktop_utilities ;;
      2) install_system_utilities ;;
      3) install_fonts ;;
      4) install_flatpak_utilities ;;
      5)
        install_desktop_utilities
        install_system_utilities
        install_fonts
        install_flatpak_utilities
        ;;
      0) exit 0 ;;
      *) printf 'Unknown option: %s\n' "$choice" ;;
    esac
  done
}

main "$@"
