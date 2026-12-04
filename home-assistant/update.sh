#!/usr/bin/env bash
# update.sh — home-assistant: domótica
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=()
MANUAL=("homeassistant|cada versión puede romper integraciones: lee las notas de la versión y usa ./update.sh --apply homeassistant")
copia() {
  copia_volumen homeassistant /config
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
