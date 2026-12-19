# 📊 mao-bi

**BI of household spending** (MaoBiPlatform): dashboards over the receipts, invoices and orders that
`recipes_backend` stores in PostgreSQL.

| Service | Image | Port / access |
|---|---|---|
| `mao-bi` | local build from `~/projects/MaoBiPlatform` (`deploy/Dockerfile`) | — (through Caddy: `bi.`, tailnet only) |

- Reads `arch_projects` with the role **`mao_bi`**: `SELECT` on the `vi_*` views only. It writes nothing.
- Original receipt files: `/home/mao/data` mounted **read-only** at `/data`.
- No published ports.
- Runs as Mao's uid (`user: "1000:1000"`): some file folders of `recipes_backend` are private to him.
- The role `mao_bi` allows 10 connections and the app uses up to 8: do not run a second API with the same role.

## 🚀 Start

```bash
cp .env.example .env    # set the mao_bi password in DATABASE_URL
docker compose up -d --build
docker compose exec mao-bi python -c "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8000/api/health').read())"
```

## 🔑 Variables (`.env`)

| Variable | Purpose |
|---|---|
| `DATABASE_URL` | `postgresql+psycopg://mao_bi:<password>@postgres_db:5432/arch_projects` |
| `CACHE_TTL` | Seconds API responses are cached (default 60) |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + rebuild from the repo with automatic rollback
```

Rebuilds the image from `~/projects/MaoBiPlatform` (whatever is checked out there). No backup step: the app
has no data of its own (everything is views owned by `recipes_backend`).

---

← [Back to the HomeLab](../README.md)
