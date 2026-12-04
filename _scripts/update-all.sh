#!/usr/bin/env bash
# =============================================================================
#  update-all.sh — ejecuta el update.sh de todos los stacks, uno detrás de otro
#
#    ./update-all.sh           SIMULACIÓN de todos
#    ./update-all.sh --apply   copia + actualiza los servicios automáticos de cada stack
#
#  Solo actualiza lo que cada update.sh tiene en ACTUALIZAR: los servicios
#  "manuales" (postgres, pihole, homeassistant…) nunca se tocan desde aquí.
#  Un stack que falla no para a los demás. Lo lanza cron una vez a la semana.
#  Registro: /home/mao/docker/update.log
# =============================================================================
set -uo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
LOG="${LOG:-$BASE/update.log}"
export LOG

modo=()
[[ "${1:-}" == "--apply" ]] && modo=(--apply)

ok=(); fallo=()
for u in "$BASE"/*/update.sh; do
  stack="$(basename "$(dirname "$u")")"
  if bash "$u" "${modo[@]}"; then ok+=("$stack"); else fallo+=("$stack"); fi
done

printf '%s  [update-all] Resumen: correctos: %s · con fallo: %s\n' \
  "$(date '+%Y-%m-%d %H:%M:%S')" "${ok[*]:-ninguno}" "${fallo[*]:-ninguno}" | tee -a "$LOG"
(( ${#fallo[@]} == 0 ))
