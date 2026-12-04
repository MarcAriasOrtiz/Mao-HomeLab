#!/usr/bin/env bash
# update.sh — vaultwarden: gestor de contraseñas
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(vaultwarden)
copia() {
  copia_pg vaultwarden &&              # cuentas y bóvedas
  copia_volumen vaultwarden /data      # adjuntos, claves RSA, iconos
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
