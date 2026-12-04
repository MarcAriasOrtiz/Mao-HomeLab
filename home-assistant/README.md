# 🏡 Home Assistant

Home automation: lights, blinds, appliances and automations.

| Service | Image | Port / access |
|---|---|---|
| `homeassistant` | `ghcr.io/home-assistant/home-assistant:stable` | — (through Caddy: `ha.`) |

Hermes listens to its events to react to what happens at home.

## 🚀 Start

```bash
docker compose up -d
```

## 💾 Data (not in git)

| Where | What |
|---|---|
| `config/` | all the configuration, the history database and `secrets.yaml` |

## 🔄 Updating

```bash
./update.sh            # dry run
./update.sh --apply    # backup + update with automatic rollback
```

**Does not update automatically:** any release can break integrations. Read the release notes and run `./update.sh --apply homeassistant`. Backup: `/config`.

How it works: see the [main README](../README.md#-updates-and-backups).

## ↩️ Restoring a backup

Restore a data folder (`<service>_<path>.tar.gz`), with the service stopped:

```bash
docker compose stop homeassistant
docker run --rm --volumes-from home-assistant -v "$PWD/backups/<date>:/b" alpine:3 \
  sh -c 'rm -rf /config/* && tar xzf /b/homeassistant_config.tar.gz -C /'
docker compose start homeassistant
```

---

← [Back to the HomeLab](../README.md)
