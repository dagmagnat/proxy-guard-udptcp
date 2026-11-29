# Proxy Guard UDPTCP

Готовый серверный скрипт для разрешения доверенного IP на нужном порту для TCP, UDP или TCP + UDP трафика.

Проект подходит для сервера, на который приходит перенаправленный прокси-трафик. Скрипт добавляет разрешающее правило в UFW или iptables, а также может добавить IP в whitelist Fail2Ban и применить базовую сетевую оптимизацию.

## Быстрая установка

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/dagmagnat/proxy-guard-udptcp/main/install.sh)
```

## Запуск после установки

```bash
sudo proxy-guard-udptcp
```

## Что спрашивает скрипт

1. IP разрешенного сервера.
2. Порт перенаправления.
3. Протокол: TCP, UDP или TCP + UDP.
4. Нужно ли добавить IP в whitelist Fail2Ban.
5. Нужно ли применить базовую оптимизацию сети.

## Неинтерактивный запуск

```bash
sudo proxy-guard-udptcp --ip 1.2.3.4 --port 443 --proto both --yes
```

Доступные варианты протокола:

- `tcp`
- `udp`
- `both`

Дополнительные параметры:

```bash
sudo proxy-guard-udptcp --ip 1.2.3.4 --port 443 --proto both --fail2ban yes --tune yes --yes
```

## Установка из клонированного репозитория

```bash
git clone https://github.com/dagmagnat/proxy-guard-udptcp.git
cd proxy-guard-udptcp
sudo bash install.sh
```

## Удаление

```bash
sudo bash uninstall.sh
```

## Важно

Скрипт управляет правилами на самом сервере. Если трафик ограничивает хостер, внешняя DDoS-защита или сеть провайдера, это нельзя исправить локальной командой на сервере. В таком случае нужно обращаться к хостеру и просить whitelist, увеличение лимитов или отключение агрессивной фильтрации для нужного IP/порта.
