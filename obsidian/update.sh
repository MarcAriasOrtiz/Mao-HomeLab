#!/usr/bin/env bash
# update.sh — obsidian: solo la copia del Vault (el contenedor se eliminó el 2026-12-30; se consulta con mao-notes)
# Uso: ./update.sh (simulación) · --apply o --copia hacen la copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=()
MANUAL=()
# Copia directa de las carpetas del host. config/ es la configuración del antiguo contenedor, si aún existe.
copia() {
  copia_carpeta vault || return 1
  if [[ -d "$STACK_DIR/config" ]]; then
    copia_carpeta config
  fi
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
