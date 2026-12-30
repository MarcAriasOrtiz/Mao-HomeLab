# 🔭 Langfuse

**LLM observability**: calls, tokens, cost, latency and errors of whatever sends traces to it.

| Service | Image | Port / access |
|---|---|---|
| `langfuse` | `langfuse/langfuse` (pinned) | — (through Caddy: `langfuse.`, tailnet only) |
| `langfuse-worker` | `langfuse/langfuse-worker` (same version) | — |
| `langfuse-clickhouse` | `clickhouse/clickhouse-server` (pinned) | — |
| `langfuse-redis` | `redis:7-alpine` | — |
| `langfuse-minio` | `chainguard/minio` (pinned by digest) | — |

- Uses the **shared PostgreSQL** (`postgres_db`), database and role `langfuse`.
- Services on `mao_msi` send traces to `http://langfuse:3000`. Nothing is proxied: if Langfuse is down, they keep working.
- Memory limits on every container; ClickHouse is tuned down for a small server.
- Media attachments cannot be opened in the browser (MinIO is not published).

## 🚀 Start

```bash
cp .env.example .env    # fill in the values
# in Postgres, as superuser:
#   CREATE ROLE langfuse LOGIN PASSWORD '...' CONNECTION LIMIT 25;
#   CREATE DATABASE langfuse OWNER langfuse;
docker compose up -d
```

## 🗑️ Retention: 90 days

Set once, after the first start. In ClickHouse:

```sql
ALTER TABLE events_full MODIFY TTL toDate(start_time) + INTERVAL 90 DAY DELETE;
ALTER TABLE events_core MODIFY TTL toDate(start_time) + INTERVAL 90 DAY DELETE;
ALTER TABLE observations MODIFY TTL toDate(start_time) + INTERVAL 90 DAY DELETE;
ALTER TABLE traces MODIFY TTL toDate(timestamp) + INTERVAL 90 DAY DELETE;
ALTER TABLE scores MODIFY TTL toDate(timestamp) + INTERVAL 90 DAY DELETE;
```

In MinIO: `mc ilm rule add --expire-days 90 --prefix events/ <alias>/langfuse`.

## 🔄 Updating

Versions are pinned: every release migrates the database. Change the tag of `langfuse` **and** `langfuse-worker` in
`compose.yml`, then `./update.sh --apply langfuse langfuse-worker`.

Backup: the `langfuse` database (users, projects, keys). **Traces are not backed up.** Keep `ENCRYPTION_KEY` and `SALT` safe.

## ↩️ Restoring a backup

```bash
docker exec -i postgres_db sh -c 'pg_restore -U "$POSTGRES_USER" -d langfuse --clean --if-exists' \
  < backups/<date>/pg-langfuse.dump
```

---

← [Back to the HomeLab](../README.md)
