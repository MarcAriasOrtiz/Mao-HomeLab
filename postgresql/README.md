# 🐘 PostgreSQL + pgAdmin

**Shared** database for the HomeLab (n8n, Vaultwarden, my own projects) and pgAdmin to manage it.

| Service | Image | Port / access |
|---|---|---|
| `postgres` | `postgres:17` | 5432 |
| `pgadmin` | `dpage/pgadmin4` | — (through Caddy: `pgadmin.`) |

## ⚠️ Pinned version

`postgres:17`, not `latest`. From 18 on, the image changes its data folder (`PGDATA`) and a major-version
jump won't start with the old data. Moving to a new major version = `pg_upgrade` or dump and restore, by hand.

`exec_postgres.sh` starts the stack with a shared `.env` from the parent folder.

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
docker compose up -d
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `POSTGRES_USER / POSTGRES_PASSWORD / POSTGRES_DB` | Superuser and initial database |
| `DB_HOST / DB_PORT / PG_PORT` | Host and ports |
| `PGADMIN_MAIL / PGADMIN_PSW` | pgAdmin login |

## 💾 Data (not in git)

| Where | What |
|---|---|
| `data/` | Postgres data |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

Only **pgAdmin** updates automatically. Postgres only on purpose (`./update.sh --apply postgres`), and within 17. Backup: `pg_dumpall` of everything.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore the full dump (`pg-todo.sql.gz`):

```bash
gunzip -c backups/<date>/pg-todo.sql.gz | docker exec -i postgres_db sh -c 'psql -U "$POSTGRES_USER" -d postgres'
```

---

← [Back to the HomeLab](../README.md)
