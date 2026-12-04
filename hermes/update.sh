#!/usr/bin/env bash
# update.sh — hermes: agente Hermes (Skippy)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(hermes)
copia() {
  # su home sin lo que se reinstala solo (paquetes, binarios, cachés)
  copia_volumen hermes /opt/data lazy-packages .local bin home .cache .cua-driver
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
