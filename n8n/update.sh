#!/usr/bin/env bash
# update.sh — n8n: n8n + Ollama + Qdrant
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
COMPOSE_ARGS=(--profile cpu)
ACTUALIZAR=(n8n ollama-cpu)
MANUAL=("qdrant|imagen sin versión fijada: una versión nueva puede migrar el almacenamiento; fíjala antes de actualizar")
copia() {
  copia_pg n8n &&                     # flujos, credenciales y ejecuciones
  copia_volumen n8n /home/node/.n8n   # configuración local (incluye la clave de cifrado)
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
