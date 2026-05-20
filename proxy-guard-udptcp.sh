#!/usr/bin/env bash

set -Eeuo pipefail

APP_NAME="Proxy Guard UDPTCP"
APP_ID="proxy-guard-udptcp"
SYSCTL_FILE="/etc/sysctl.d/99-${APP_ID}.conf"
F2B_JAIL_LOCAL="/etc/fail2ban/jail.local"

ALLOWED_IP=""
PORT=""
PROTO_CHOICE=""
AUTO_YES="0"
ADD_FAIL2BAN="ask"
APPLY_TUNING="ask"

print_header() {
  clear || true
  echo "========================================"
  echo " ${APP_NAME}"
  echo " TCP/UDP Proxy Firewall Allowlist Manager"
  echo "========================================"
  echo
}

usage() {
  cat <<USAGE
${APP_NAME}

Usage:
  ${APP_ID}
  ${APP_ID} --ip 1.2.3.4 --port 443 --proto tcp|udp|both [--yes]

Options:
  --ip IP             Allowed IPv4 address or CIDR, for example 1.2.3.4 or 1.2.3.0/24
  --port PORT         Proxy/forwarding port, from 1 to 65535
  --proto PROTOCOL    tcp, udp, or both
  --fail2ban yes|no   Add IP to Fail2Ban ignore list if Fail2Ban is installed
  --tune yes|no       Apply basic Linux network tuning
  --yes               Do not ask for confirmation
  --help              Show this help
USAGE
}

require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    echo "Ошибка: запустите от root."
    echo "Пример: sudo ${APP_ID}"
    exit 1
  fi
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

validate_ipv4_or_cidr() {
  local input="$1"
  local ip="${input%/*}"
  local cidr=""

  if [[ "$input" == */* ]]; then
    cidr="${input#*/}"
    if ! [[ "$cidr" =~ ^[0-9]+$ ]] || (( cidr < 0 || cidr > 32 )); then
      return 1
    fi
  fi

  if ! [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    return 1
  fi

  local IFS='.'
  read -r o1 o2 o3 o4 <<< "$ip"
  for octet in "$o1" "$o2" "$o3" "$o4"; do
    if ! [[ "$octet" =~ ^[0-9]+$ ]] || (( octet < 0 || octet > 255 )); then
      return 1
    fi
  done

  return 0
}

validate_port() {
  local p="$1"
  [[ "$p" =~ ^[0-9]+$ ]] && (( p >= 1 && p <= 65535 ))
}

normalize_proto_choice() {
  local choice="$1"
  case "${choice,,}" in
    1|tcp) echo "tcp" ;;
    2|udp) echo "udp" ;;
    3|both|all|tcp+udp|udp+tcp) echo "both" ;;
    *) return 1 ;;
  esac
}

protocols_from_choice() {
  local normalized="$1"
  case "$normalized" in
    tcp) echo "tcp" ;;
    udp) echo "udp" ;;
    both) echo "tcp udp" ;;
  esac
}

ask_inputs() {
  print_header

  while [[ -z "$ALLOWED_IP" ]]; do
    read -rp "Введите IP разрешенного сервера: " ALLOWED_IP
    if ! validate_ipv4_or_cidr "$ALLOWED_IP"; then
      echo "Ошибка: введите корректный IPv4 или CIDR, например 185.10.10.10 или 185.10.10.0/24."
      ALLOWED_IP=""
    fi
  done

  while [[ -z "$PORT" ]]; do
    read -rp "Введите порт перенаправления: " PORT
    if ! validate_port "$PORT"; then
      echo "Ошибка: порт должен быть числом от 1 до 65535."
      PORT=""
    fi
  done

  while [[ -z "$PROTO_CHOICE" ]]; do
    echo
    echo "Выберите протокол:"
    echo "1) TCP"
    echo "2) UDP"
    echo "3) TCP + UDP"
    read -rp "Ваш выбор [1-3]: " raw_choice
    if ! PROTO_CHOICE="$(normalize_proto_choice "$raw_choice")"; then
      echo "Ошибка: выберите 1, 2 или 3."
      PROTO_CHOICE=""
    fi
  done
}

confirm_action() {
  local protocols
  protocols="$(protocols_from_choice "$PROTO_CHOICE")"

  echo
  echo "Будет разрешено:"
  echo "IP/CIDR: $ALLOWED_IP"
  echo "Порт: $PORT"
  echo "Протоколы: $protocols"
  echo

  if [[ "$AUTO_YES" == "1" ]]; then
    return 0
  fi

  read -rp "Продолжить? [y/N]: " confirm
  [[ "$confirm" =~ ^[Yy]$ ]]
}

ufw_is_active() {
  command_exists ufw && ufw status 2>/dev/null | grep -qi "Status: active"
}

add_ufw_rules() {
  local protocols="$1"
  echo "Обнаружен активный UFW. Добавляю правила..."

  for proto in $protocols; do
    ufw allow from "$ALLOWED_IP" to any port "$PORT" proto "$proto"
  done

  ufw reload >/dev/null || true
}

install_iptables_persistence_note() {
  echo
  echo "Важно: правила iptables могут не сохраниться после перезагрузки."
  echo "Для постоянного сохранения можно установить пакет iptables-persistent."
}

save_iptables_rules() {
  if command_exists netfilter-persistent; then
    netfilter-persistent save >/dev/null || true
    echo "Правила iptables сохранены через netfilter-persistent."
  elif command_exists iptables-save; then
    mkdir -p /etc/iptables
    iptables-save > /etc/iptables/rules.v4
    echo "Правила сохранены в /etc/iptables/rules.v4."
    install_iptables_persistence_note
  else
    install_iptables_persistence_note
  fi
}

add_iptables_rules() {
  local protocols="$1"
  echo "UFW не активен. Использую iptables..."

  if ! command_exists iptables; then
    echo "Ошибка: iptables не найден. Установите iptables или используйте UFW."
    exit 1
  fi

  for proto in $protocols; do
    if iptables -C INPUT -p "$proto" -s "$ALLOWED_IP" --dport "$PORT" -j ACCEPT 2>/dev/null; then
      echo "Правило уже существует: $ALLOWED_IP -> $PORT/$proto"
    else
      iptables -I INPUT -p "$proto" -s "$ALLOWED_IP" --dport "$PORT" -j ACCEPT
      echo "Добавлено правило: $ALLOWED_IP -> $PORT/$proto"
    fi
  done

  save_iptables_rules
}

apply_firewall_rules() {
  local protocols
  protocols="$(protocols_from_choice "$PROTO_CHOICE")"

  echo
  if ufw_is_active; then
    add_ufw_rules "$protocols"
  else
    add_iptables_rules "$protocols"
  fi
}

add_fail2ban_ignoreip() {
  if ! command_exists fail2ban-client; then
    echo "Fail2Ban не установлен. Пропускаю."
    return 0
  fi

  mkdir -p /etc/fail2ban
  touch "$F2B_JAIL_LOCAL"
  cp -a "$F2B_JAIL_LOCAL" "${F2B_JAIL_LOCAL}.bak.$(date +%Y%m%d%H%M%S)"

  if grep -Eq '^\s*ignoreip\s*=' "$F2B_JAIL_LOCAL"; then
    if grep -Eq "^\s*ignoreip\s*=.*(^|[[:space:]])${ALLOWED_IP//./\\.}([[:space:]]|$)" "$F2B_JAIL_LOCAL"; then
      echo "IP уже есть в Fail2Ban ignoreip."
    else
      sed -i "0,/^\s*ignoreip\s*=/{s/^\s*ignoreip\s*=.*/& $ALLOWED_IP/}" "$F2B_JAIL_LOCAL"
      echo "IP добавлен в Fail2Ban ignoreip."
    fi
  else
    if grep -Eq '^\s*\[DEFAULT\]\s*$' "$F2B_JAIL_LOCAL"; then
      sed -i "/^\s*\[DEFAULT\]\s*$/a ignoreip = 127.0.0.1/8 ::1 $ALLOWED_IP" "$F2B_JAIL_LOCAL"
    else
      cat >> "$F2B_JAIL_LOCAL" <<F2B

[DEFAULT]
ignoreip = 127.0.0.1/8 ::1 $ALLOWED_IP
F2B
    fi
    echo "Создан Fail2Ban ignoreip."
  fi

  systemctl restart fail2ban 2>/dev/null || service fail2ban restart 2>/dev/null || true
  echo "Fail2Ban перезапущен."
}

maybe_fail2ban() {
  local answer="$ADD_FAIL2BAN"

  if [[ "$answer" == "ask" ]]; then
    read -rp "Добавить IP в whitelist Fail2Ban, если он установлен? [y/N]: " answer
  fi

  if [[ "$answer" =~ ^([Yy]|yes)$ ]]; then
    add_fail2ban_ignoreip
  fi
}

apply_network_tuning() {
  cat > "$SYSCTL_FILE" <<SYSCTL
# ${APP_NAME} basic network tuning
net.core.somaxconn = 65535
net.core.netdev_max_backlog = 250000
net.ipv4.tcp_max_syn_backlog = 65535
net.ipv4.ip_local_port_range = 1024 65535
net.netfilter.nf_conntrack_max = 1048576
SYSCTL

  modprobe nf_conntrack 2>/dev/null || true
  sysctl --system >/dev/null 2>&1 || sysctl -p "$SYSCTL_FILE" >/dev/null 2>&1 || true
  echo "Базовая оптимизация сети применена: $SYSCTL_FILE"
}

maybe_tuning() {
  local answer="$APPLY_TUNING"

  if [[ "$answer" == "ask" ]]; then
    read -rp "Применить базовую оптимизацию сети для большого количества соединений? [y/N]: " answer
  fi

  if [[ "$answer" =~ ^([Yy]|yes)$ ]]; then
    apply_network_tuning
  fi
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --ip)
        ALLOWED_IP="${2:-}"
        shift 2
        ;;
      --port)
        PORT="${2:-}"
        shift 2
        ;;
      --proto)
        PROTO_CHOICE="$(normalize_proto_choice "${2:-}")" || {
          echo "Ошибка: --proto должен быть tcp, udp или both."
          exit 1
        }
        shift 2
        ;;
      --fail2ban)
        ADD_FAIL2BAN="${2:-}"
        shift 2
        ;;
      --tune)
        APPLY_TUNING="${2:-}"
        shift 2
        ;;
      --yes|-y)
        AUTO_YES="1"
        shift
        ;;
      --help|-h)
        usage
        exit 0
        ;;
      *)
        echo "Неизвестный параметр: $1"
        usage
        exit 1
        ;;
    esac
  done
}

validate_args_or_prompt() {
  if [[ -n "$ALLOWED_IP" ]] && ! validate_ipv4_or_cidr "$ALLOWED_IP"; then
    echo "Ошибка: некорректный IP/CIDR: $ALLOWED_IP"
    exit 1
  fi

  if [[ -n "$PORT" ]] && ! validate_port "$PORT"; then
    echo "Ошибка: некорректный порт: $PORT"
    exit 1
  fi

  if [[ -z "$ALLOWED_IP" || -z "$PORT" || -z "$PROTO_CHOICE" ]]; then
    ask_inputs
  fi
}

main() {
  parse_args "$@"
  require_root
  validate_args_or_prompt

  if ! confirm_action; then
    echo "Отменено."
    exit 0
  fi

  apply_firewall_rules
  echo
  maybe_fail2ban
  echo
  maybe_tuning

  echo
  echo "========================================"
  echo "Готово."
  echo "Разрешенный IP/CIDR: $ALLOWED_IP"
  echo "Порт: $PORT"
  echo "Протокол: $PROTO_CHOICE"
  echo "========================================"
}

main "$@"
