#!/usr/bin/env bash
# update.sh — mao-notes: visor web del Vault (imagen construida en local desde ~/projects/Mao-Notes)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio>   (detalle en ../_scripts/update-lib.sh)
# Sin copia propia: la app no guarda datos (el Vault se monta en solo lectura y tiene su propia copia en obsidian).
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(mao-notes)
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
