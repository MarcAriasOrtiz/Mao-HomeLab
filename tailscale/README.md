# 🛡️ Tailscale

**The server's node in the tailnet** (`mao-arch-msi`, `100.81.198.32`): remote access to everything on this
server. Runs in a container instead of the host package (moved on 2026-12-20).

| Service | Image | Port / access |
|---|---|---|
| `tailscale` | `tailscale/tailscale` | host network · UDP `41641` · node `mao-arch-msi` |

## How it fits

`network_mode: host` + kernel mode (`TS_USERSPACE=false`): the container creates `tailscale0` **on the host**, so
everything listening on the host is reachable through the tailnet exactly as with the installed `tailscaled`:
[Caddy](../caddy/) on `443` (the `*.mao-datascience.com` names point to `100.81.198.32`), [Pi-hole](../pi-hole/)
DNS on `53`, etc.

- `TS_AUTH_ONCE=true`: it is already logged in; the identity lives in `state/`. No auth key needed.
- `TS_ACCEPT_DNS=false`: the server keeps its own DNS (`/etc/resolv.conf`), no MagicDNS.
- `restart: always` + Docker enabled at boot: it comes back after a reboot.
- **Healthcheck** = connected to the tailnet (`BackendState: Running`), not just running.

⚠️ If this container does not come up, the server is only reachable from home (`192.168.1.200`, SSH is
LAN-only). Fix it from there: `docker compose up -d`, `docker logs tailscale`.

CLI: `docker exec tailscale tailscale status` (there is no `tailscale` command on the host any more).

## 🚀 Start

```bash
docker compose up -d
```

A new install needs an auth key the first time (`TS_AUTHKEY` in a `.env`); this one reuses the identity copied
from the old host package. The original host state is still in `/var/lib/tailscale` (root, not used).

## 💾 Data (not in git)

| Where | What |
|---|---|
| `state/` | Node identity and state (root). **Losing it = a new node with a new IP**: the DNS records would have to change. |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

**Updates automatically** every Sunday (`update-all.sh`): if the new image does not reconnect within 120 s,
it goes back to the previous one.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

```bash
docker compose down
sudo rm -rf state && sudo mkdir state
sudo tar xzf backups/<date>/tailscale_var_lib_tailscale.tar.gz -C state --strip-components=3
docker compose up -d
```

---

← [Back to the HomeLab](../README.md)
