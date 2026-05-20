#!/usr/bin/env bash

set -Eeuo pipefail

APP_ID="proxy-guard-udptcp"
APP_SCRIPT="${APP_ID}.sh"
GITHUB_USER="dagmagnat"
REPO_NAME="proxy-guard-udptcp"
BRANCH="main"
INSTALL_PATH="/usr/local/bin/${APP_ID}"
RAW_BASE="https://raw.githubusercontent.com/${GITHUB_USER}/${REPO_NAME}/${BRANCH}"

require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    echo "Ошибка: запустите установку от root."
    echo "Пример: sudo bash install.sh"
    exit 1
  fi
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

download_file() {
  local url="$1"
  local output="$2"

  if command_exists curl; then
    curl -fsSL "$url" -o "$output"
  elif command_exists wget; then
    wget -qO "$output" "$url"
  else
    echo "Ошибка: нужен curl или wget."
    echo "Debian/Ubuntu: apt install curl -y"
    exit 1
  fi
}

install_from_local_or_github() {
  local script_dir
  script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

  if [[ -f "${script_dir}/${APP_SCRIPT}" ]]; then
    cp "${script_dir}/${APP_SCRIPT}" "$INSTALL_PATH"
  else
    download_file "${RAW_BASE}/${APP_SCRIPT}" "$INSTALL_PATH"
  fi

  chmod +x "$INSTALL_PATH"
}

main() {
  require_root

  echo "========================================"
  echo " Proxy Guard UDPTCP Installer"
  echo "========================================"
  echo

  install_from_local_or_github

  echo "Установлено: $INSTALL_PATH"
  echo "Команда запуска: ${APP_ID}"
  echo

  if [[ "${1:-}" == "--no-run" ]]; then
    exit 0
  fi

  read -rp "Запустить настройку сейчас? [Y/n]: " run_now
  if [[ -z "$run_now" || "$run_now" =~ ^[Yy]$ ]]; then
    "$INSTALL_PATH"
  fi
}

main "$@"
