[Русский](README.md) · [**English**](README.en.md)

# Proxy Guard UDPTCP

Allow a trusted source IP on a TCP/UDP port through UFW or iptables, optionally adding it to the Fail2Ban allowlist.

## Installation

```sh
curl -fsSL https://raw.githubusercontent.com/dagmagnat/proxy-guard-udptcp/main/install.sh -o /tmp/proxy-guard-install.sh && sudo bash /tmp/proxy-guard-install.sh
```

Run on your own server/router with the required privileges. Review the downloaded script before running it.

## Main commands

```sh
sudo proxy-guard-udptcp
sudo proxy-guard-udptcp --ip 203.0.113.10 --port 443 --proto both --yes
```

## Operation and limits

Replace the example IP with your own. This adds a local allow rule; it does not create a VPN, forward traffic or guarantee that other sources are blocked. It cannot remove provider filtering. Network tuning is optional; measure the issue first.

## Removal

```sh
sudo bash uninstall.sh
```

Run the uninstall script from the downloaded project directory. Inspect remaining firewall rules separately.

[Detailed guide (Russian)](GUIDE.ru.md) · [Releases](https://github.com/dagmagnat/proxy-guard-udptcp/releases)
