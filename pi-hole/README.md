# 🧭 Pi-hole

**DNS with ad and tracker blocking**, for the devices that choose to use it.

| Service | Image | Port / access |
|---|---|---|
| `pihole` | `pihole/pihole` | DNS `53` (tcp/udp) · web `8081` → `http://<server>:8081/admin` |

## How it fits

Pi-hole publishes its DNS on **every interface of the server**:

- **Home network:** `192.168.1.200` — for devices without Tailscale (e.g. the TV): set it as their DNS by hand.
- **Tailnet:** `100.81.198.32` — the server's tailnet IP, so it also works away from home.

Nothing is opened on the router: it is not reachable from the Internet. The web admin is on `8081` because
`80`/`443` belong to [Caddy](../caddy/).

**Who uses it is chosen per device.** It is not the DNS of the router nor of the tailnet: if the server goes
down, only the devices pointed at it lose DNS. For those, set a second DNS (the router or `1.1.1.1`) as a
fallback.

> Until 2026-12-20 this stack was `pi-hole-tailscale` and Pi-hole lived inside its own Tailscale node
> (`mao-pihole-arch-msi`). That node was retired; its state is kept in `nodo-tailscale-retirado/` (outside `backups/`, so the rotation does not delete it; not in git).

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
docker compose up -d
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `WEBPASSWORD` | Pi-hole dashboard password |
| `TZ` | Time zone |

## 💾 Data (not in git)

| Where | What |
|---|---|
| `etc-pihole/` | Pi-hole config, lists and query log |
| `etc-dnsmasq.d/` | dnsmasq config |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

**Does not update automatically:** devices that use it lose DNS if it breaks. Update when you can keep an
eye on it: `./update.sh --apply pihole`.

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
