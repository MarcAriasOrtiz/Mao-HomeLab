<div align="center">

# 🏠 Mao-HomeLab

**My home server: an old laptop turned into a Docker HomeLab.**

Automations, home automation, my own AI agent, a password manager and databases,
all self-hosted and reachable only through a Tailscale mesh network.

[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://docs.docker.com/compose/)
[![Arch Linux](https://img.shields.io/badge/Arch_Linux-host-1793D1?logo=archlinux&logoColor=white)](https://archlinux.org/)
[![Tailscale](https://img.shields.io/badge/Tailscale-mesh_VPN-242424?logo=tailscale&logoColor=white)](https://tailscale.com/)
[![Caddy](https://img.shields.io/badge/Caddy-HTTPS-1F88C0?logo=caddy&logoColor=white)](https://caddyserver.com/)
[![Cloudflare](https://img.shields.io/badge/Cloudflare-DNS_+_Tunnel-F38020?logo=cloudflare&logoColor=white)](https://www.cloudflare.com/products/tunnel/)

</div>

---

## 🗺️ Architecture

```mermaid
flowchart LR
    subgraph Internet
        user((📱 Me, away from home))
        hook((🌐 Webhooks))
    end

    subgraph Cloudflare
        dns[DNS *.domain]
        tunnel[Cloudflare Tunnel]
    end

    subgraph host["🖥️ Server (Arch Linux)"]
        ts[Tailscale<br/>container · host network<br/>tailnet IP]
        cloudflared[cloudflared]
        subgraph net["Docker network: mao_msi"]
            caddy[Caddy<br/>HTTPS]
            pihole[Pi-hole<br/>DNS]
            n8n[n8n]
            ollama[Ollama]
            qdrant[Qdrant]
            pg[(PostgreSQL)]
            pgadmin[pgAdmin]
            vw[Vaultwarden]
            ha[Home Assistant]
            hermes[Hermes<br/>AI agent]
            obs[(Vault)]
            lf[Langfuse]
            dozzle[Dozzle]
            bi[mao-bi<br/>spending BI]
            notes[mao-notes<br/>Vault viewer]
        end
    end

    user -- tailnet --> ts
    user -. "name → tailnet IP" .-> dns
    ts --> caddy
    tv((📺 Home devices)) -. "DNS (optional)" .-> pihole
    caddy --> pgadmin & vw & lf & ha & dozzle & hermes & bi & notes
    bi --> pg
    lf --> pg
    notes -. reads .-> obs
    hook --> tunnel --> cloudflared --> n8n
    n8n --> pg & ollama & qdrant
    vw --> pg
    pgadmin --> pg
    hermes -. reads & writes .-> obs
    hermes -. events .-> ha
```

**The idea:** no ports are opened on the router. Every device of mine (laptop, phone, server) is
connected through **Tailscale**, a WireGuard-based **mesh VPN**: devices talk to each other peer-to-peer
inside a private network (the *tailnet*), wherever they are.

- 🔒 **Internal web apps** (`pgadmin.`, `vaultwarden.`, `ha.`…) have a Cloudflare subdomain, but it
  points to the server's **tailnet IP**. From the Internet it leads nowhere; from the tailnet, Caddy serves
  them with valid HTTPS (certificates through the Cloudflare DNS challenge).
- 🌐 **Of the stacks in this repo, only n8n** is reachable from the Internet, because it has to receive webhooks. It comes in through
  a **Cloudflare Tunnel** (`cloudflared` on the host), an outbound connection, so no ports are opened either.
- 🧭 **Pi-hole** is an ad-blocking DNS on the server (home network and tailnet). Each device chooses
  whether to use it, so if the server goes down only those devices lose DNS.

## 📦 Services

| | Stack | What it does | Access |
|---|---|---|---|
| 🔀 | [caddy](caddy/) | Reverse proxy with automatic HTTPS (image with the Cloudflare DNS plugin) | 80 / 443 |
| 🛡️ | [tailscale](tailscale/) | The server's node in the tailnet (host network): remote access to everything | tailnet |
| 🧭 | [pi-hole](pi-hole/) | Ad-blocking DNS for the devices that choose it (home network and tailnet) | DNS 53 · web 8081 |
| 🐘 | [postgresql](postgresql/) | Shared PostgreSQL 17 + pgAdmin | `pgadmin.` |
| ⚙️ | [n8n](n8n/) | Automations + Ollama (local LLM) + Qdrant (vectors) | Cloudflare Tunnel |
| 🔐 | [vaultwarden](vaultwarden/) | Bitwarden-compatible password manager | `vaultwarden.` |
| 🏡 | [home-assistant](home-assistant/) | Home automation | `ha.` |
| 🤖 | [hermes](hermes/) | My own AI agent (Skippy): automates tasks and documents the HomeLab | `hermes.` |
| 📓 | [obsidian](obsidian/) | Home of the **Vault** (the "second brain" Hermes writes to) and its backup. No container: read it with mao-notes | — |
| 🔭 | [langfuse](langfuse/) | LLM observability: calls, tokens, cost and latency | `langfuse.` |
| 📜 | [dozzle](dozzle/) | Real-time logs for every container | `dozzle.` |
| 📊 | [mao-bi](mao-bi/) | Spending dashboards (MaoBiPlatform), read-only over the receipts database | `bi.` |
| 📚 | [mao-notes](mao-notes/) | Read-only web viewer of Hermes' Vault (Mao-Notes): notes, code files, graph, search | `wiki.` |

Each folder has its own README with the details: services, variables, data, how to update and how
to restore.

## 🚀 Getting started

```bash
# 1. Network shared by every stack
docker network create mao_msi

# 2. For each stack: variables and start
cd postgresql
cp .env.example .env     # and fill in the values
docker compose up -d
```

Suggested order: `tailscale` → `postgresql` → `caddy` → `pi-hole` → the rest (n8n and Vaultwarden need
Postgres).

## 🔄 Updates and backups

Every stack ships an `update.sh` built on the shared logic in [`_scripts/update-lib.sh`](_scripts/update-lib.sh):

```bash
./update.sh                  # dry run: shows what it would do
./update.sh --apply          # backup + update
./update.sh --apply pihole   # update one specific service (the "manual" ones)
./update.sh --copia          # backup only
```

With `--apply`:

1. 💾 **Backup** into `<stack>/backups/<date>/`: Postgres dumps (`pg_dump`) and the data folders.
   The last 5 are kept. **If the backup fails, nothing gets updated.**
2. ⬇️ `pull` (or `build --pull` for locally built images). If there is no new version, nothing is recreated.
3. ♻️ Recreates the containers and waits until they are steadily `running`/`healthy`.
4. ↩️ **If they don't come up, it rolls back to the previous image on its own.**

A weekly cron job runs [`_scripts/update-all.sh --apply`](_scripts/update-all.sh), which goes through
every stack: it backs up all of them and updates only the automatic services.

Each stack decides what updates automatically and what doesn't: the delicate services (Postgres,
Pi-hole, Home Assistant…) only update when named on purpose.

| Stack | Updates automatically | Only on purpose |
|---|---|---|
| caddy | caddy | |
| dozzle | dozzle | |
| hermes | hermes | |
| mao-bi | mao-bi (rebuilt from `~/projects/MaoBiPlatform`) | |
| mao-notes | mao-notes (rebuilt from `~/projects/Mao-Notes`) | |
| n8n | n8n, ollama | qdrant |
| postgresql | pgadmin | postgres (pinned to 17) |
| vaultwarden | vaultwarden | |
| home-assistant | | homeassistant |
| langfuse | langfuse-redis | langfuse, worker, clickhouse, minio (pinned) |
| obsidian | | — (Vault backup only) |
| pi-hole | | pihole |
| tailscale | tailscale (rolls back if it does not reconnect) | |

> The scripts' log output is in Spanish 🇪🇸.

## 🧠 Documentation

Besides these READMEs, the HomeLab is documented in an Obsidian Vault maintained by **Hermes**, the
agent running on the server itself: container inventory, network, decisions and procedures. Hermes
can't see the host's disk, so the Vault is how it knows the server.

An hourly cron job runs [`_scripts/estado-servidor.sh`](_scripts/estado-servidor.sh), which writes a
**status snapshot** into the Vault (`HomeLab/Estado del servidor.md`): containers and their health,
systemd services and failed units, disks and memory, the last result of every scheduled task, backups and
certificate expiry. It reads no `.env` and only rewrites the note when something changed (or once a day).

## 🔒 What is (and isn't) in this repo

The [`.gitignore`](.gitignore) is an **allowlist**: only `compose.yml`, `Dockerfile`, `update.sh`,
READMEs and `.env.example` get in. Never the `.env` files, container data or backups.

---

<div align="center">
<sub>Built with love, lots of coffee and a laptop that refused to retire. 🖥️</sub>
</div>
