# 📜 Dozzle

**Real-time logs** for every container, in the browser.

| Service | Image | Port / access |
|---|---|---|
| `dozzle` | `amir20/dozzle` | — (through Caddy: `dozzle.`) |

Reads the Docker socket. Stateless: no backup needed.

## 🚀 Start

```bash
docker compose up -d
```

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

Updates automatically. No backup (no data).

How it works: see the [main README](../README.md#-updates-and-backups).

---

← [Back to the HomeLab](../README.md)
