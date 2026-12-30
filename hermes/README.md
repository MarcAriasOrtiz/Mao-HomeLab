# 🤖 Hermes (Skippy)

My own AI agent, built on [Hermes Agent](https://github.com/NousResearch/hermes-agent). It automates everyday tasks, talks to Home Assistant and **documents the HomeLab** in the Obsidian Vault.

| Service | Image | Port / access |
|---|---|---|
| `hermes` | `nousresearch/hermes-agent` | — (dashboard through Caddy: `hermes.`, port 9119) |

## How it fits

- Its home (`/opt/data`) lives on the host, outside this repo: config, memory, skills and cron jobs.
- It mounts the **Obsidian Vault** at `/mnt/obsidian` and can write to it (`HERMES_WRITE_SAFE_ROOT`).
  That's its "second brain": it can't see the host's disk, so the Vault is how it knows the server.
- Model: DeepSeek through its API.
- Every turn is traced to [Langfuse](../langfuse/) by the official `langfuse` plugin (keys in `/opt/data/.env`).

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
docker compose up -d
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `DEEPSEEK_API_KEY` | Model provider API key |
| `API_SERVER_KEY` | Key for its internal API |

## 💾 Data (not in git)

| Where | What |
|---|---|
| `/home/mao/hermes/data` | the agent's home (outside this folder) |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

Updates automatically. Backup: its home, without caches or reinstallable packages.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore a data folder (`<service>_<path>.tar.gz`), with the service stopped:

```bash
docker compose stop hermes
docker run --rm --volumes-from hermes -v "$PWD/backups/<date>:/b" alpine:3 \
  sh -c 'rm -rf /opt/data/* && tar xzf /b/hermes_opt_data.tar.gz -C /'
docker compose start hermes
```

---

← [Back to the HomeLab](../README.md)
