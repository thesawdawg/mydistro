#!/usr/bin/env bash
set -euo pipefail

APT_UPDATED=0
TARGET_USER="${SUDO_USER:-${USER}}"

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

service_prompt() {
  local service="$1"
  local label="$2"

  if ! command -v systemctl >/dev/null 2>&1; then
    return 0
  fi

  if ask "Enable and start ${label} now"; then
    "${SUDO[@]}" systemctl enable --now "$service"
  else
    "${SUDO[@]}" systemctl disable --now "$service" >/dev/null 2>&1 || true
    printf '%s service left disabled and stopped.\n' "$label"
  fi
}

ensure_docker_repo() {
  local codename
  local arch
  local key_tmp

  . /etc/os-release
  codename="${VERSION_CODENAME:-resolute}"
  arch="$(dpkg --print-architecture)"

  install_apt_packages ca-certificates curl gnupg
  "${SUDO[@]}" install -d -m 0755 /etc/apt/keyrings

  if [ ! -s /etc/apt/keyrings/docker.gpg ]; then
    key_tmp="$(mktemp)"
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o "$key_tmp"
    "${SUDO[@]}" gpg --batch --yes --dearmor -o /etc/apt/keyrings/docker.gpg "$key_tmp"
    rm -f "$key_tmp"
    "${SUDO[@]}" chmod 0644 /etc/apt/keyrings/docker.gpg
  fi

  printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu %s stable\n' "$arch" "$codename" \
    | "${SUDO[@]}" tee /etc/apt/sources.list.d/docker.list >/dev/null

  APT_UPDATED=0
}

install_docker() {
  printf '\nDocker Engine and Compose plugin will be installed from Docker'\''s official APT repository.\n'
  printf 'The Docker service will only remain enabled if you choose that option.\n\n'

  if ! ask "Install Docker Engine, Buildx, and Compose plugin"; then
    return 0
  fi

  need_sudo
  ensure_docker_repo
  install_apt_packages docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

  service_prompt docker Docker

  if getent group docker >/dev/null 2>&1 && ask "Add ${TARGET_USER} to the docker group"; then
    "${SUDO[@]}" usermod -aG docker "$TARGET_USER"
    printf 'User %s was added to docker. Log out and back in before using Docker without sudo.\n' "$TARGET_USER"
  fi
}

install_database_clients() {
  printf '\nDatabase client tools will be installed. No database services are installed by this option.\n\n'
  if ask "Install PostgreSQL, MySQL/MariaDB, Redis, and SQLite client tools"; then
    need_sudo
    install_apt_packages postgresql-client mysql-client default-mysql-client redis-tools sqlite3
  fi
}

install_database_services() {
  printf '\nDatabase services are optional and may use memory in the background.\n'
  printf 'Each selected service asks before it is enabled or started.\n\n'

  need_sudo

  if ask "Install PostgreSQL server"; then
    install_apt_packages postgresql
    service_prompt postgresql PostgreSQL
  fi

  if ask "Install MariaDB server"; then
    install_apt_packages mariadb-server
    service_prompt mariadb MariaDB
  fi

  if ask "Install Redis server"; then
    install_apt_packages redis-server
    service_prompt redis-server Redis
  fi
}

install_project_helpers() {
  printf '\nProject helper CLI tools will be installed from Ubuntu repositories when available.\n'
  printf 'This does not install Node.js or Python runtimes.\n\n'

  if ask "Install httpie, direnv, shellcheck, shfmt, gh, and make helpers"; then
    need_sudo
    install_apt_packages httpie direnv shellcheck shfmt gh make cmake pkg-config
  fi
}

show_menu() {
  cat <<'EOF'

Recommended WebWarlock OS Tools

1. Docker Engine, Buildx, and Compose plugin
2. Database client tools only
3. Optional database services
4. Project helper CLIs
5. Run all categories with prompts
0. Exit

EOF
}

main() {
  while true; do
    show_menu
    read -r -p "Choose an option: " choice
    case "$choice" in
      1) install_docker ;;
      2) install_database_clients ;;
      3) install_database_services ;;
      4) install_project_helpers ;;
      5)
        install_docker
        install_database_clients
        install_database_services
        install_project_helpers
        ;;
      0) exit 0 ;;
      *) printf 'Unknown option: %s\n' "$choice" ;;
    esac
  done
}

main "$@"
