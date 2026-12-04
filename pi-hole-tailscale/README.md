# 🧭 Pi-hole + Tailscale

**Home DNS** with ad blocking, living inside the Tailscale tailnet.

| Service | Image | Port / access |
|---|---|---|
| `pihole-tailscale` | `tailscale/tailscale` | — (`pihole` node in the tailnet) |
| `pihole` | `pihole/pihole` | — (uses `pihole-tailscale`'s network) |

## How it fits

[Tailscale](https://tailscale.com) is a WireGuard-based **mesh VPN**: every device joins a private
network (the *tailnet*) and talks to the others peer-to-peer, wherever it is.

`pihole` uses `network_mode: service:pihole-tailscale`: **they share the same network stack**. Pi-hole
shows up in the tailnet as the `pihole` node and can serve DNS to any device in the tailnet.

Consequence: if `pihole-tailscale` is recreated, `pihole` has to be recreated too (`update.sh` handles it).

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
docker compose up -d
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `TS_AUTH_KEY` | Auth key for the Tailscale node |
| `WEBPASSWORD` | Pi-hole dashboard password |
| `TZ` | Time zone |

## 💾 Data (not in git)

| Where | What |
|---|---|
| `etc-pihole/` | Pi-hole config and lists |
| `etc-dnsmasq.d/` | dnsmasq config |
| `tailscale/` | node state and identity |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

**Does not update automatically:** it's the DNS for the whole house; if it breaks, there's no Internet. Update when you can keep an eye on it: `./update.sh --apply pihole pihole-tailscale`.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore a data folder (`<service>_<path>.tar.gz`), with the service stopped:

```bash
docker compose stop pihole
docker run --rm --volumes-from pihole -v "$PWD/backups/<date>:/b" alpine:3 \
  sh -c 'rm -rf /etc/pihole/* && tar xzf /b/pihole_etc_pihole.tar.gz -C /'
docker compose start pihole
```

---

← [Back to the HomeLab](../README.md)
