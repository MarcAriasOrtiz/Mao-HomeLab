#!/usr/bin/env bash
# update.sh — obsidian: servidor del Vault
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=()
MANUAL=("obsidian|imagen propia: se reconstruye a mano con  docker build --pull -t mao/obsidian:latest -f dockerfile .  y luego ./update.sh --apply obsidian la recrea (con vuelta atrás)")
copia() {
  copia_volumen obsidian /vault &&
  copia_volumen obsidian /config
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
