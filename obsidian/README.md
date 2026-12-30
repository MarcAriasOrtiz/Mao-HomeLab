# 📓 Obsidian Vault

Home of the **Vault** (the "second brain" Hermes writes to) and its weekly backup. There is **no container** any more:
the Obsidian web app was removed on 2026-12-30 and the Vault is read with [mao-notes](../mao-notes/) (`wiki.`).

⚠️ Do not delete `vault/`: `hermes` mounts it (read/write) and so does `mao-notes` (read-only).

## 💾 Data (not in git)

| Where | What |
|---|---|
| `vault/` | the Vault |
| `config/` | configuration of the old container, unused |

## 🔄 Backup

```bash
./update.sh            # dry run
./update.sh --copia    # backup now (the weekly job does it with --apply)
```

## ↩️ Restoring a backup

Extract it next to the live data and compare before replacing anything (Hermes writes to the Vault):

```bash
mkdir restore && tar xzf backups/<date>/obsidian_vault.tar.gz -C restore
diff -rq vault restore/vault
```

Then copy back only what you need. To replace the whole Vault, stop what uses it first (`hermes`, `mao-notes`).

---

← [Back to the HomeLab](../README.md)
