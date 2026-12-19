#!/usr/bin/env bash
# update.sh — mao-bi: BI de gastos (imagen construida en local desde ~/projects/MaoBiPlatform)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(mao-bi)
# Sin copia(): la app no guarda datos propios (todo son vistas de recipes_backend).
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
