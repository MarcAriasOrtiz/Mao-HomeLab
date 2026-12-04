# 📓 Obsidian

Obsidian in the browser ([linuxserver/obsidian](https://docs.linuxserver.io/images/docker-obsidian/)): home of the **Vault** that Hermes writes to.

| Service | Image | Port / access |
|---|---|---|
| `obsidian` | `mao/obsidian` (local build) | — (through Caddy: `obsidian.`) |

## Custom image

The [`dockerfile`](dockerfile) starts from `linuxserver/obsidian` and adds [opencode](https://opencode.ai).
To rebuild it:

```bash
docker build --pull -t mao/obsidian:latest -f dockerfile .
./update.sh --apply obsidian     # recreates the container, with rollback
```

## 🚀 Start

```bash
docker compose up -d
```

## 💾 Data (not in git)

| Where | What |
|---|---|
| `vault/` | the Obsidian Vaults |
| `config/` | app configuration |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

**Does not update automatically** (custom image, see above). Backup: vault and config.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore a data folder (`<service>_<path>.tar.gz`), with the service stopped:

```bash
docker compose stop obsidian
docker run --rm --volumes-from obsidian -v "$PWD/backups/<date>:/b" alpine:3 \
  sh -c 'rm -rf /vault/* && tar xzf /b/obsidian_vault.tar.gz -C /'
docker compose start obsidian
```

---

← [Back to the HomeLab](../README.md)
