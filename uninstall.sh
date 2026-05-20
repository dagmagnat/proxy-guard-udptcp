#!/usr/bin/env bash

set -Eeuo pipefail

APP_ID="proxy-guard-udptcp"
INSTALL_PATH="/usr/local/bin/${APP_ID}"
SYSCTL_FILE="/etc/sysctl.d/99-${APP_ID}.conf"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Ошибка: запустите от root."
  echo "Пример: sudo bash uninstall.sh"
  exit 1
fi

rm -f "$INSTALL_PATH"

if [[ -f "$SYSCTL_FILE" ]]; then
  rm -f "$SYSCTL_FILE"
  sysctl --system >/dev/null 2>&1 || true
fi

echo "Proxy Guard UDPTCP удален."
echo "Важно: firewall-правила, добавленные ранее, автоматически не удаляются."
