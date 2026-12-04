# 🔐 Vaultwarden

Self-hosted password manager, compatible with the **Bitwarden** clients.

| Service | Image | Port / access |
|---|---|---|
| `vaultwarden` | `vaultwarden/server` | — (through Caddy: `vaultwarden.`) |

Accounts and vaults are stored in PostgreSQL; `/data` holds attachments, RSA keys and icons. Only reachable inside the tailnet.

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
docker compose up -d
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `ADMIN_TOKEN` | Token for the `/admin` panel |
| `POSTGRES_USER / POSTGRES_PASSWORD / POSTGRES_DB` | Postgres connection |
| `DB_HOST / DB_PORT` | Postgres host and port |
| `VAULT_PORT` | Port |
| `HOMELAB_DOMAIN` | Base domain: Vaultwarden is served at `https://vaultwarden.<domain>` |

## 💾 Data (not in git)

| Where | What |
|---|---|
| `.vw-data/` | attachments, RSA keys, icons |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

Updates automatically. Backup: the `vaultwarden` database + `/data`.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore one database (`pg-<db>.dump`):

```bash
docker exec -i postgres_db sh -c 'pg_restore -U "$POSTGRES_USER" -d vaultwarden --clean --if-exists' \
  < backups/<date>/pg-vaultwarden.dump
```

Restore a data folder (`<service>_<path>.tar.gz`), with the service stopped:

```bash
docker compose stop vaultwarden
docker run --rm --volumes-from vaultwarden -v "$PWD/backups/<date>:/b" alpine:3 \
  sh -c 'rm -rf /data/* && tar xzf /b/vaultwarden_data.tar.gz -C /'
docker compose start vaultwarden
```

---

← [Back to the HomeLab](../README.md)
