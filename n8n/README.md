# ⚙️ n8n + Ollama + Qdrant

**Automation** platform with local AI: n8n orchestrates, Ollama runs language models and Qdrant stores vectors.

| Service | Image | Port / access |
|---|---|---|
| `n8n` | `n8nio/n8n` | 5678 (Internet through Cloudflare Tunnel) |
| `ollama-cpu` | `ollama/ollama` | 11434 |
| `qdrant` | `qdrant/qdrant` | 6333 |
| `ollama-pull-llama-cpu` | `ollama/ollama` | — (pulls `llama3.2` on start) |

## How it fits

- **The only service reachable from the Internet**, because it receives webhooks: it comes in through a
  Cloudflare Tunnel (`cloudflared` on the host), without opening ports.
- **Workflows and credentials live in PostgreSQL** (the [postgresql](../postgresql/) stack), not in a volume.
- Workflow credentials are encrypted with `N8N_ENCRYPTION_KEY`: **if it's lost they're unrecoverable**,
  even with a database backup. Keep it somewhere off the server.
- Ollama uses **profiles**: `--profile cpu` (what runs here) or `--profile gpu-nvidia`.

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
docker compose --profile cpu up -d
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `POSTGRES_USER` | Postgres user for n8n |
| `POSTGRES_PASSWORD` | Its password |
| `POSTGRES_DB` | n8n's database |
| `HOMELAB_DOMAIN` | Base domain: n8n announces `https://n8n.<domain>` as its webhook URL |

## 💾 Data (not in git)

| Where | What |
|---|---|
| `volume `n8n_storage`` | n8n local config |
| `volume `ollama_storage`` | downloaded models (GBs) |
| `volume `qdrant_storage`` | vectors |
| `shared/` | files shared with workflows |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

n8n and Ollama update automatically. **Qdrant doesn't:** its image has no pinned version and a new one could migrate the storage. Backup: the `n8n` database + local config.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore one database (`pg-<db>.dump`):

```bash
docker exec -i postgres_db sh -c 'pg_restore -U "$POSTGRES_USER" -d n8n --clean --if-exists' \
  < backups/<date>/pg-n8n.dump
```

Restore a data folder (`<service>_<path>.tar.gz`), with the service stopped:

```bash
docker compose stop n8n
docker run --rm --volumes-from n8n -v "$PWD/backups/<date>:/b" alpine:3 \
  sh -c 'rm -rf /home/node/.n8n/* && tar xzf /b/n8n_home_node_.n8n.tar.gz -C /'
docker compose start n8n
```

---

← [Back to the HomeLab](../README.md)
