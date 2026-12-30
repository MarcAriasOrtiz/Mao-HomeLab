#!/usr/bin/env bash
# update.sh — langfuse: registro de llamadas a LLM (Langfuse + ClickHouse + Redis + MinIO; Postgres compartido)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
# La copia es la base de Postgres (usuarios, proyectos, claves). Las trazas (ClickHouse, MinIO) no se copian: caducan a los 90 días.
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(langfuse-redis)
MANUAL=(
  "langfuse|versión fijada en compose.yml: cada versión migra la base; cámbiala a la vez en langfuse y langfuse-worker"
  "langfuse-worker|misma versión que langfuse"
  "langfuse-clickhouse|versión fijada en compose.yml"
  "langfuse-minio|fijada por digest en compose.yml"
)
copia() {
  copia_pg langfuse
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
