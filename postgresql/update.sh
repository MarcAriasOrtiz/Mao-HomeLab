#!/usr/bin/env bash
# update.sh — postgresql: PostgreSQL + pgAdmin
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(pgadmin)
MANUAL=("postgres|versión fijada en postgres:17. Con --apply postgres sube a la última 17.x; cambiar a 18 o más exige pg_upgrade o volcado y restauración")
copia() {
  copia_pg_todo
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
