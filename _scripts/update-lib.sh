#!/usr/bin/env bash
# =============================================================================
#  update-lib.sh — lógica común de los update.sh de cada stack
#
#  No se ejecuta solo: cada /home/mao/docker/<stack>/update.sh define su
#  configuración y hace `source` de este fichero. Uso de un update.sh:
#
#    ./update.sh                    SIMULACIÓN: muestra el plan, no toca nada
#    ./update.sh --apply            copia de seguridad + actualiza los servicios de ACTUALIZAR
#    ./update.sh --apply <svc>...   lo mismo, pero solo esos servicios (sirve para los de MANUAL)
#    ./update.sh --copia            solo la copia de seguridad
#
#  Qué hace con --apply:
#    1. Copia de seguridad en <stack>/backups/<fecha>/ (se guardan las 5 últimas).
#       Si la copia falla, NO se actualiza nada.
#    2. Apunta la imagen actual de cada servicio (para poder volver atrás).
#    3. docker compose pull  (o build --pull si el servicio se construye en local).
#    4. Si la imagen no ha cambiado, no recrea nada.
#    5. docker compose up -d --no-deps de los servicios con imagen nueva
#       (y de los que comparten su red: network_mode: service:<svc>).
#    6. Espera a que estén running/healthy de forma estable.
#    7. Si no levantan: vuelve a la imagen anterior y recrea.
#
#  Configuración que define cada update.sh antes del source:
#    ACTUALIZAR=(svc ...)          servicios que se actualizan con --apply
#    MANUAL=("svc|motivo" ...)     servicios que solo se actualizan si se nombran
#    COMPOSE_ARGS=(...)            p. ej. (--profile cpu)
#    copia() { ... }               qué se copia, con copia_volumen / copia_carpeta / copia_pg / copia_pg_todo
#
#  Registro: /home/mao/docker/update.log (el mismo que update-homelab.sh)
#  Autor: Marc Arias Ortiz (Mao) + Claude Code
# =============================================================================
set -uo pipefail

: "${STACK_DIR:?el update.sh debe definir STACK_DIR}"
STACK="$(basename "$STACK_DIR")"
BASE="${BASE:-/home/mao/docker}"
LOG="${LOG:-$BASE/update.log}"
CONSERVAR="${CONSERVAR:-5}"
HEALTH_TIMEOUT="${HEALTH_TIMEOUT:-120}"
PG_CONTAINER="${PG_CONTAINER:-postgres_db}"
HELPER_IMAGE="${HELPER_IMAGE:-alpine:3}"
STAMP="$(date +%Y%m%d-%H%M%S)"
declare -a ACTUALIZAR MANUAL COMPOSE_ARGS
[[ -v ACTUALIZAR ]]   || ACTUALIZAR=()
[[ -v MANUAL ]]       || MANUAL=()
[[ -v COMPOSE_ARGS ]] || COMPOSE_ARGS=()

log()  { printf '%s  [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$STACK" "$*" | tee -a "$LOG"; }
dc()   { (cd "$STACK_DIR" && docker compose "${COMPOSE_ARGS[@]}" "$@"); }
cid()  { dc ps -aq "$1" 2>/dev/null | head -1; }
en()   { local x="$1"; shift; local y; for y in "$@"; do [[ "$x" == "$y" ]] && return 0; done; return 1; }
motivo_manual() { local m; for m in "${MANUAL[@]}"; do [[ "${m%%|*}" == "$1" ]] && { echo "${m#*|}"; return 0; }; done; return 1; }

# Datos de los servicios sacados de `docker compose config`: "svc|build|network_mode"
servicios_info() {
  dc config --format json 2>/dev/null | python3 -I -c '
import json, sys
for n, s in json.load(sys.stdin).get("services", {}).items():
    print("|".join([n, "1" if "build" in s else "0", s.get("network_mode", "")]))'
}

# ---------------------------------------------------------------------------
# Copias de seguridad (las usa la función copia() de cada update.sh)
# ---------------------------------------------------------------------------
OUT=""

# copia_volumen <servicio> <ruta en el contenedor> [excluir relativo a esa ruta]...
# Usa --volumes-from: vale para bind mounts y volúmenes, sin sudo, y aunque el contenedor esté parado.
copia_volumen() {
  local svc="$1" ruta="$2"; shift 2
  local c; c="$(cid "$svc")"
  [[ -n "$c" ]] || { log "  ✘ copia: no hay contenedor para '$svc'"; return 1; }
  local nombre="${svc}$(echo "$ruta" | tr '/' '_').tar.gz" ex=() e
  for e in "$@"; do ex+=("--exclude=${ruta#/}/$e"); done
  if docker run --rm --volumes-from "$c:ro" -v "$OUT:/out" "$HELPER_IMAGE" \
       sh -c 'n="$1"; r="$2"; shift 2; tar czf "/out/$n" -C / "$@" "$r" && chown "$(stat -c %u:%g /out)" "/out/$n"' \
       sh "$nombre" "${ruta#/}" "${ex[@]}" >>"$LOG" 2>&1; then
    log "  ✔ copia $svc:$ruta → $nombre ($(du -h "$OUT/$nombre" | cut -f1))"
  else
    log "  ✘ copia de $svc:$ruta falló"; return 1
  fi
}

# copia_carpeta <carpeta del stack>
# Para carpetas del host que mao puede leer enteras: no necesita que exista ningún contenedor.
copia_carpeta() {
  local carpeta="$1" f="$OUT/${STACK}_$1.tar.gz" rc=0
  [[ -d "$STACK_DIR/$carpeta" ]] || { log "  ✘ copia: no existe la carpeta '$carpeta'"; return 1; }
  tar czf "$f" -C "$STACK_DIR" "$carpeta" >>"$LOG" 2>&1 || rc=$?
  # tar devuelve 1 si algún fichero cambió mientras se leía (Hermes puede estar escribiendo): la copia vale
  (( rc == 1 )) && log "  ⚠ algún fichero de '$carpeta' cambió durante la copia (detalle en el log)"
  if (( rc <= 1 )) && gzip -t "$f" 2>>"$LOG"; then
    log "  ✔ copia $carpeta/ → ${f##*/} ($(du -h "$f" | cut -f1))"
  else
    log "  ✘ copia de la carpeta '$carpeta' falló"; return 1
  fi
}

# copia_pg <base de datos>: pg_dump en formato custom (se restaura con pg_restore)
copia_pg() {
  local db="$1" f="$OUT/pg-$1.dump"
  if docker exec "$PG_CONTAINER" sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "$1"' sh "$db" > "$f" 2>>"$LOG" && [[ -s "$f" ]]; then
    log "  ✔ copia de la base '$db' → pg-$db.dump ($(du -h "$f" | cut -f1))"
  else
    log "  ✘ copia de la base '$db' falló"; return 1
  fi
}

# copia_pg_todo: pg_dumpall (todas las bases, roles incluidos)
copia_pg_todo() {
  local f="$OUT/pg-todo.sql.gz"
  if docker exec "$PG_CONTAINER" sh -c 'pg_dumpall -U "$POSTGRES_USER"' 2>>"$LOG" | gzip > "$f" && [[ -s "$f" ]]; then
    log "  ✔ copia de todo Postgres → pg-todo.sql.gz ($(du -h "$f" | cut -f1))"
  else
    log "  ✘ pg_dumpall falló"; return 1
  fi
}

hacer_copia() {
  declare -F copia >/dev/null || { log "  (este stack no define copia)"; return 0; }
  OUT="$STACK_DIR/backups/$STAMP"
  mkdir -p "$OUT"
  log "Copia de seguridad en backups/$STAMP"
  if ! copia; then
    log "✘ La copia de seguridad ha fallado: no se actualiza nada. Restos en $OUT"
    return 1
  fi
  # rotación: se quedan las $CONSERVAR últimas
  local viejas
  mapfile -t viejas < <(find "$STACK_DIR/backups" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort | head -n -"$CONSERVAR")
  if (( ${#viejas[@]} )); then
    rm -rf -- "${viejas[@]}"
    log "  ↻ borradas ${#viejas[@]} copias antiguas (se conservan $CONSERVAR)"
  fi
}

# ---------------------------------------------------------------------------
# Salud: running (y healthy si tiene healthcheck) en 3 comprobaciones seguidas
# ---------------------------------------------------------------------------
sanos() {
  local svc c st hl
  for svc in "$@"; do
    c="$(dc ps -q "$svc" 2>/dev/null | head -1)"
    [[ -n "$c" ]] || return 1
    st="$(docker inspect -f '{{.State.Status}}' "$c" 2>/dev/null)"
    hl="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$c" 2>/dev/null)"
    [[ "$st" == running ]] || return 1
    [[ "$hl" == none || "$hl" == healthy ]] || return 1
  done
}

esperar_sanos() {
  local fin=$((SECONDS + HEALTH_TIMEOUT)) seguidas=0
  while (( SECONDS < fin )); do
    if sanos "$@"; then
      seguidas=$((seguidas + 1))
      (( seguidas >= 3 )) && return 0
    else
      seguidas=0
    fi
    sleep 5
  done
  return 1
}

# ---------------------------------------------------------------------------
# Actualizar
# ---------------------------------------------------------------------------
actualizar() {
  local -a svcs=("$@") pull=() build=() cambiados=() recrear=()
  local -A ref_de=() id_de=() es_build=() red_de=()
  local svc c info n b red

  while IFS='|' read -r n b red; do
    [[ -n "$n" ]] || continue
    es_build[$n]="$b"; red_de[$n]="$red"
  done < <(servicios_info)

  for svc in "${svcs[@]}"; do
    [[ -v "es_build[$svc]" ]] || { log "  ✘ '$svc' no existe en el compose"; return 1; }
    c="$(cid "$svc")"
    if [[ -z "$c" ]]; then log "  · '$svc' no tiene contenedor creado, se salta"; continue; fi
    ref_de[$svc]="$(docker inspect -f '{{.Config.Image}}' "$c")"
    id_de[$svc]="$(docker inspect -f '{{.Image}}' "$c")"
    if [[ "${es_build[$svc]}" == 1 ]]; then build+=("$svc"); else pull+=("$svc"); fi
    log "  · $svc  ${ref_de[$svc]}  (${id_de[$svc]:7:12})"
  done
  (( ${#pull[@]} + ${#build[@]} )) || { log "Nada que actualizar."; return 0; }

  if (( ${#pull[@]} )); then
    log "  ↓ pull: ${pull[*]}"
    # --ignore-pull-failures: las imágenes que solo existen en local (p. ej. mao/obsidian) no se pueden bajar;
    # en ese caso se compara con la imagen local, que es la que se habrá reconstruido a mano
    dc pull --ignore-pull-failures "${pull[@]}" >>"$LOG" 2>&1 || log "  ⚠ el pull ha devuelto error (mira el log)"
  fi
  if (( ${#build[@]} )); then
    log "  ⚙ build --pull: ${build[*]}"
    dc build --pull "${build[@]}" >>"$LOG" 2>&1 || { log "  ✘ el build ha fallado: no se toca nada"; return 1; }
  fi

  for svc in "${pull[@]}" "${build[@]}"; do
    local nuevo; nuevo="$(docker image inspect -f '{{.Id}}' "${ref_de[$svc]}" 2>/dev/null)"
    if [[ -n "$nuevo" && "$nuevo" != "${id_de[$svc]}" ]]; then
      cambiados+=("$svc"); log "  ↑ $svc tiene versión nueva (${nuevo:7:12})"
    else
      log "  = $svc ya estaba al día"
    fi
  done
  (( ${#cambiados[@]} )) || { log "✔ Todo al día, no se recrea nada."; return 0; }

  # los que comparten red con un servicio recreado también hay que recrearlos
  recrear=("${cambiados[@]}")
  for n in "${!red_de[@]}"; do
    for svc in "${cambiados[@]}"; do
      [[ "${red_de[$n]}" == "service:$svc" ]] && ! en "$n" "${recrear[@]}" && recrear+=("$n") \
        && log "  ↺ '$n' comparte la red de '$svc': también se recrea"
    done
  done

  log "  ↑ up -d: ${recrear[*]}"
  if dc up -d --no-deps --force-recreate "${recrear[@]}" >>"$LOG" 2>&1 && esperar_sanos "${recrear[@]}"; then
    log "✔ Actualizado y sano: ${cambiados[*]}"
    return 0
  fi

  log "  ✘ No ha quedado sano en ${HEALTH_TIMEOUT}s. Volviendo a la versión anterior..."
  for svc in "${cambiados[@]}"; do
    docker tag "${id_de[$svc]}" "${ref_de[$svc]}" >>"$LOG" 2>&1 \
      && log "    ${ref_de[$svc]} → imagen anterior (${id_de[$svc]:7:12})" \
      || log "    ⚠ no se pudo volver a etiquetar ${ref_de[$svc]}"
  done
  if dc up -d --no-deps --force-recreate "${recrear[@]}" >>"$LOG" 2>&1 && esperar_sanos "${recrear[@]}"; then
    log "↺ Recuperado con la versión anterior. La nueva no funciona: revisa el log antes de reintentar."
  else
    log "✘ SIGUE roto tras volver atrás: requiere mano. Copia de seguridad en ${OUT:-<sin copia>}"
  fi
  return 1
}

# ---------------------------------------------------------------------------
# Programa
# ---------------------------------------------------------------------------
main() {
  local modo=simulacion; local -a pedidos=()
  while (( $# )); do
    case "$1" in
      --apply) modo=apply ;;
      --copia) modo=copia ;;
      -h|--help) sed -n '5,11p' "$BASE/_scripts/update-lib.sh" | sed 's/^# \{0,1\}//'; return 0 ;;
      -*) echo "Opción desconocida: $1" >&2; return 2 ;;
      *) pedidos+=("$1") ;;
    esac
    shift
  done
  command -v docker >/dev/null || { echo "ERROR: docker no está en el PATH" >&2; return 1; }

  local -a objetivo
  if (( ${#pedidos[@]} )); then objetivo=("${pedidos[@]}"); else objetivo=("${ACTUALIZAR[@]}"); fi

  log "════════ update.sh · $modo · $STAMP ════════"
  local m
  for m in "${MANUAL[@]}"; do
    en "${m%%|*}" "${objetivo[@]}" || log "· ${m%%|*}: no se actualiza solo — ${m#*|}"
  done

  case "$modo" in
    simulacion)
      log "SIMULACIÓN. Con --apply se haría:"
      declare -F copia >/dev/null && log "  1. copia de seguridad en backups/<fecha> (se conservan $CONSERVAR):" \
        && declare -f copia | sed -n 's/^ *\(copia_[a-z_]* .*\);*$/       \1/p; s/^ *\(copia_pg_todo\);*$/       \1/p' | while read -r l; do log "$l"; done
      if (( ${#objetivo[@]} )); then
        log "  2. pull/build y recrear si hay versión nueva: ${objetivo[*]}"
      else
        log "  2. nada que actualizar automáticamente en este stack"
      fi
      ;;
    copia) hacer_copia ;;
    apply)
      hacer_copia || return 1
      (( ${#objetivo[@]} )) || { log "Nada que actualizar automáticamente en este stack."; return 0; }
      actualizar "${objetivo[@]}"
      ;;
  esac
}
