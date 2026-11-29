[**Русский**](README.md) · [English](README.en.md)

# Proxy Guard UDPTCP

Помощник для разрешения доверенного IP на порту TCP/UDP в UFW или iptables, с необязательным добавлением в список исключений Fail2Ban.

## Установка

```sh
curl -fsSL https://raw.githubusercontent.com/dagmagnat/proxy-guard-udptcp/main/install.sh -o /tmp/proxy-guard-install.sh && sudo bash /tmp/proxy-guard-install.sh
```

Запускайте на своём сервере/роутере с необходимыми правами. Перед запуском изучите скачанный скрипт.

## Основные команды

```sh
sudo proxy-guard-udptcp
sudo proxy-guard-udptcp --ip 203.0.113.10 --port 443 --proto both --yes
```

## Работа и ограничения

Пример IP замените своим. Скрипт добавляет локальное разрешающее правило, но не создаёт VPN, не пересылает трафик и не гарантирует, что остальные адреса запрещены. Ограничения хостера он не снимает. Сетевой тюнинг необязателен; сначала измерьте проблему.

## Удаление

```sh
sudo bash uninstall.sh
```

Команда удаления запускается из скачанной папки проекта. Проверьте оставшиеся правила firewall отдельно.

[Подробная инструкция](GUIDE.ru.md) · [Releases](https://github.com/dagmagnat/proxy-guard-udptcp/releases)
