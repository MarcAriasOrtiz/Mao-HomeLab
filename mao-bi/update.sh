#!/usr/bin/env bash
# update.sh — mao-bi: BI de gastos (imagen construida en local desde ~/projects/MaoBiPlatform)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(mao-bi)
# Copia: solo el esquema bi de arch_projects (las propuestas de corrección, lo único que guarda la app; lo demás
# son vistas de recipes_backend). Se restaura con: pg_restore -U <usuario> -d arch_projects --clean -n bi <fichero>
copia() {
  local f="$OUT/pg-arch_projects-bi.dump"
  if docker exec "$PG_CONTAINER" sh -c 'pg_dump -U "$POSTGRES_USER" -Fc -n bi arch_projects' > "$f" 2>>"$LOG" && [[ -s "$f" ]]; then
    log "  ✔ copia del esquema bi → pg-arch_projects-bi.dump ($(du -h "$f" | cut -f1))"
  else
    log "  ✘ copia del esquema bi falló"; return 1
  fi
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
