#!/usr/bin/env bash
# update.sh — tailscale: el nodo del servidor en el tailnet (acceso remoto a todo)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(tailscale)   # semanal (domingo 3:30); si no queda conectado, update-lib vuelve a la imagen anterior
MANUAL=()
copia() {
  copia_volumen tailscale /var/lib/tailscale
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
