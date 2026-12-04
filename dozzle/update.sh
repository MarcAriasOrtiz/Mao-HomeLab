#!/usr/bin/env bash
# update.sh — dozzle: visor de logs, sin estado
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(dozzle)
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
