# WireGuard: VPS to home lab

**Status:** tested 27-12-2026 (VPS to `192.168.0.245`)

Uptime Kuma runs on the VPS (`sakoraa`) and can't reach `192.168.0.x` on its own. `ubu-wireguard` (a small LXC: 1 core, 256 MB RAM, 2 GB disk) dials out to the VPS and routes to the LAN, so the home router needs no changes.

| Host | Tunnel IP |
|------|-----------|
| sakoraa (VPS) | 10.8.0.1 |
| ubu-wireguard | 10.8.0.2 |

## 1. Install and create keys (both hosts, as root)

```bash
apt update && apt install -y wireguard iptables
umask 077; wg genkey | tee /etc/wireguard/key | wg pubkey > /etc/wireguard/pub
cat /etc/wireguard/pub
```

## 2. `/etc/wireguard/wg0.conf` on sakoraa

```ini
[Interface]
Address = 10.8.0.1/24
ListenPort = 51820
PrivateKey = <sakoraa private key>

[Peer]
PublicKey = <ubu-wireguard public key>
AllowedIPs = 10.8.0.2/32, 192.168.0.0/24
```

## 3. `/etc/wireguard/wg0.conf` on ubu-wireguard

Check the LAN interface with `ip route show default` and replace `eth0` if needed.

```ini
[Interface]
Address = 10.8.0.2/24
PrivateKey = <ubu-wireguard private key>
PostUp = sysctl -w net.ipv4.ip_forward=1; iptables -I FORWARD -i %i -j ACCEPT; iptables -I FORWARD -o %i -j ACCEPT; iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i %i -j ACCEPT; iptables -D FORWARD -o %i -j ACCEPT; iptables -t nat -D POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE

[Peer]
PublicKey = <sakoraa public key>
Endpoint = <VPS public IP>:51820
AllowedIPs = 10.8.0.1/32
PersistentKeepalive = 25
```

## 4. Start (both hosts)

Open UDP 51820 on the VPS firewall first.

```bash
systemctl enable --now wg-quick@wg0
wg show
```

## 5. Test from sakoraa

```bash
ping -c 3 192.168.0.245
docker exec uptime-kuma ping -c 3 192.168.0.245
```

## Troubleshooting

No "latest handshake" in `wg show`: check the UDP port, the endpoint, and that the public keys aren't swapped.

## Security

- Never commit private keys, the real `wg0.conf` files or the VPS public IP.
- These rules let the VPS reach the whole LAN. Restrict them to the monitored IPs and ports once the tunnel works.

## Common errors

- `Key is not the correct length or format`: a `< >` placeholder or label is still on a key line. Use only the key after `=`.
- `Permission denied`: `/etc/wireguard` is root-only, so use `sudo`.
- `wg show` prints nothing: run it with `sudo`, and check the service started.
