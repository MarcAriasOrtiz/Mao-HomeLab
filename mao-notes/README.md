# 📚 mao-notes

**Read-only web viewer of Hermes' Vault** (Mao-Notes): read the notes as Obsidian shows them, see the code files of
the Vault highlighted, explore the 3D/2D graph and search everything, live as Hermes writes.

| Service | Image | Port / access |
|---|---|---|
| `mao-notes` | local build from `~/projects/Mao-Notes` (`deploy/Dockerfile`) | — (through Caddy: `wiki.`, tailnet only) |

- The Vault `/home/mao/docker/obsidian/vault/Hermes` is mounted **read-only** at `/vault`: the app never writes.
- No published ports. Runs as Mao's uid (`user: "1000:1000"`), the owner of the Vault.
- No `.env`: the only setting is `VAULT_DIR`, fixed in the image to `/vault`.
- Keeps no data of its own: the index lives in memory and is rebuilt at start (~0.4 s) and when the Vault changes.

## 🚀 Start

```bash
docker compose up -d --build
docker compose exec mao-notes python -c "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8000/api/health').read())"
```

The build uses the host network (`build.network: host`): on the default build network the downloads from PyPI
failed with DNS errors.

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # rebuild from the repo with automatic rollback
```

Rebuilds the image from `~/projects/Mao-Notes` (whatever is checked out there). No backup step: there is nothing to
back up (the Vault has its own backup in the `obsidian` stack).

---

← [Back to the HomeLab](../README.md)
