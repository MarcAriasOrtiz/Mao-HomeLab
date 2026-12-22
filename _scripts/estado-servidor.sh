#!/usr/bin/env bash
# =============================================================================
#  estado-servidor.sh — foto del estado del servidor, como nota del Vault
#
#  Para qué: Hermes no ve Docker ni el host; Claude Code sí, pero tarda en
#  mirarlo todo. Esta nota junta en un sitio cómo está el servidor ahora:
#  contenedores y su salud, servicios, unidades fallidas, discos, memoria,
#  tareas programadas y su último resultado, copias y certificados.
#
#  Escribe:  <VAULT>/HomeLab/Estado del servidor.md
#  Cuándo:   cron de mao, cada hora (crontab -l).
#  Reescribe la nota solo si algo cambió, o si la última foto tiene más de 24 h
#  (así la fecha de "Comprobado" nunca miente por más de un día).
#
#  Sin secretos: no lee ningún .env; de Caddy solo los nombres de los subdominios
#  y la fecha de caducidad de cada certificado (vista desde fuera, con TLS).
#
#  Uso:  ./estado-servidor.sh            # escribe la nota si toca
#        ./estado-servidor.sh --stdout   # solo la enseña, no escribe nada
# =============================================================================
set -uo pipefail
export LC_ALL=C.UTF-8
# Desde cron no hay sesión: sin esto, systemctl --user no encuentra el gestor del usuario
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"

VAULT="${VAULT:-/home/mao/docker/obsidian/vault/Hermes}"
DOCKER_DIR="${DOCKER_DIR:-/home/mao/docker}"
NOTA="$VAULT/HomeLab/Estado del servidor.md"
AHORA="$(date '+%Y-%m-%d %H:%M')"
HOY="$(date -u +%F)"

# ---------------------------------------------------------------- utilidades
gib() { awk -v b="$1" 'BEGIN { printf "%.1f GiB", b / 1073741824 }'; }
fila() { local out="|" c; for c in "$@"; do out+=" $c |"; done; echo "$out"; }
ok() { [[ "$1" == "$2" ]] && echo "✅ $1" || echo "⚠️ $1"; }

avisos=()

# ---------------------------------------------------------------- contenedores
contenedores() {
  echo "| Contenedor | Estado | Salud | Imagen | Arrancado |"
  echo "|---|---|---|---|---|"
  local total=0 mal=0
  while IFS=';' read -r nombre estado salud imagen inicio; do
    total=$((total + 1))
    [[ -z "$salud" ]] && salud="—"
    local e="✅ $estado"
    if [[ "$estado" != "running" || "$salud" == "unhealthy" ]]; then
      e="❌ $estado"; mal=$((mal + 1)); avisos+=("Contenedor \`$nombre\`: $estado, salud $salud")
    elif [[ "$salud" == "starting" ]]; then
      e="⏳ $estado"
    fi
    fila "\`$nombre\`" "$e" "$salud" "\`$imagen\`" "${inicio:0:10}"
  done < <(docker ps -a --format '{{.Names}}' | sort | xargs -r docker inspect --format \
    '{{.Name}};{{.State.Status}};{{if .State.Health}}{{.State.Health.Status}}{{end}};{{.Config.Image}};{{.State.StartedAt}}' \
    | sed 's#^/##')
  echo
  echo "**$total contenedores**, $((total - mal)) bien."
}

# ---------------------------------------------------------------- servicios
UNIDADES_SISTEMA=(docker cloudflared sshd cronie bluetooth auto-cpufreq thermald NetworkManager systemd-timesyncd)
UNIDADES_USUARIO=(recipes_backend mao-notes)

servicios() {
  echo "| Servicio | Dónde | Arranca solo | Ahora |"
  echo "|---|---|---|---|"
  local u en ac
  for u in "${UNIDADES_SISTEMA[@]}"; do
    en=$(systemctl is-enabled "$u" 2>/dev/null); ac=$(systemctl is-active "$u" 2>/dev/null)
    [[ "$ac" == active ]] || avisos+=("Servicio del sistema \`$u\`: $ac")
    fila "\`$u\`" "sistema" "${en:-—}" "$(ok "${ac:-—}" active)"
  done
  for u in "${UNIDADES_USUARIO[@]}"; do
    en=$(systemctl --user is-enabled "$u" 2>/dev/null); ac=$(systemctl --user is-active "$u" 2>/dev/null)
    [[ "$ac" == active ]] || avisos+=("Servicio de usuario \`$u\`: $ac")
    fila "\`$u\`" "usuario mao" "${en:-—}" "$(ok "${ac:-—}" active)"
  done
  echo
  local fs fu
  fs=$(systemctl --failed --no-legend --plain 2>/dev/null | awk '{print "`"$1"`"}' | paste -sd, - | sed 's/,/, /g')
  fu=$(systemctl --user --failed --no-legend --plain 2>/dev/null | awk '{print "`"$1"`"}' | paste -sd, - | sed 's/,/, /g')
  [[ -n "$fs" ]] && avisos+=("Unidades fallidas del sistema: $fs")
  [[ -n "$fu" ]] && avisos+=("Unidades fallidas del usuario mao: $fu")
  echo "- **Unidades fallidas del sistema:** ${fs:-ninguna}"
  echo "- **Unidades fallidas del usuario mao:** ${fu:-ninguna}"
}

# ---------------------------------------------------------------- discos y memoria
recursos() {
  echo "| Disco | Tamaño | Usado | Libre | Uso |"
  echo "|---|---|---|---|---|"
  local m tam usado libre pct
  for m in / /home; do
    read -r tam usado libre pct < <(df -B1 --output=size,used,avail,pcent "$m" | tail -1)
    pct=${pct%\%}
    local marca="$pct %"
    (( pct >= 85 )) && { marca="⚠️ $pct %"; avisos+=("Disco \`$m\` al $pct %"); }
    fila "\`$m\`" "$(gib "$tam")" "$(gib "$usado")" "$(gib "$libre")" "$marca"
  done
  echo
  local mt ma st su
  mt=$(awk '/^MemTotal/ {print $2 * 1024}' /proc/meminfo)
  ma=$(awk '/^MemAvailable/ {print $2 * 1024}' /proc/meminfo)
  st=$(awk '/^SwapTotal/ {print $2 * 1024}' /proc/meminfo)
  su=$(awk '/^SwapTotal/ {t=$2} /^SwapFree/ {f=$2} END {print (t - f) * 1024}' /proc/meminfo)
  # Redondeado a 1 GiB para que la nota no cambie cada hora por unos MB
  echo "- **Memoria:** $(awk -v t="$mt" -v a="$ma" 'BEGIN { printf "%d GiB en uso de %d GiB", (t-a)/1073741824 + 0.5, t/1073741824 + 0.5 }')"
  echo "- **Swap (zram):** $(awk -v t="$st" -v u="$su" 'BEGIN { printf "%d GiB en uso de %d GiB", u/1073741824 + 0.5, t/1073741824 + 0.5 }')"
  echo "- **Docker** (datos en \`$(docker info --format '{{.DockerRootDir}}' 2>/dev/null)\`): $(docker system df --format '{{.Type}}: {{.Size}} ({{.Reclaimable}} recuperable)' 2>/dev/null | grep -E '^(Images|Build Cache)' | sed 's/^Images/imágenes/; s/^Build Cache/caché de build/' | paste -sd';' - | sed 's/;/ · /g')"
  echo "- **Arrancado desde:** $(uptime -s | cut -c1-16) · kernel \`$(uname -r)\` · arranque en \`$(systemctl get-default)\`"
}

# ---------------------------------------------------------------- tareas programadas
tareas() {
  echo "| Cuándo (cron) | Qué | Último resultado |"
  echo "|---|---|---|"
  local r
  r=$(grep '\[update-all\] Resumen' "$DOCKER_DIR/update.log" 2>/dev/null | tail -1)
  [[ "$r" == *"con fallo: ninguno"* ]] || [[ -z "$r" ]] || avisos+=("Última actualización semanal con fallos: ${r##*con fallo: }")
  local bien; bien=$(sed -n 's/.*correctos: \(.*\) · con fallo.*/\1/p' <<<"$r" | wc -w)
  fila "domingo 03:30" "Copia + actualización de los stacks (\`_scripts/update-all.sh --apply\`)" "${r:0:10}: $bien stacks bien, con fallo: ${r##*con fallo: }"
  r=$(grep -a 'Resumen' /home/mao/projects/D01/pull-repos.log 2>/dev/null | tail -1)
  fila "lunes 08:00" "Pull de los repos de D01 (\`projects/D01/pull-repos.sh\`)" "${r:0:10}: ${r##*Resumen: }"
  local f=/home/mao/projects/n8n_workflows/cron.log
  if [[ -f "$f" ]]; then
    r="$(date -r "$f" +%F): $(grep -av '^\s*$' "$f" | tail -1 | sed 's/[|`]//g' | cut -c1-80)"
  else r="sin registro"; fi
  fila "lunes 09:00" "Exporta los flujos de n8n a git (\`projects/n8n_workflows\`)" "$r"
  fila "cada hora" "Esta nota (\`_scripts/estado-servidor.sh\`)" "—"
  f="${XDG_CACHE_HOME:-$HOME/.cache}/recopilar-codigo/estado.json"
  if [[ -f "$f" ]]; then r="$(date -r "$f" '+%F'): $(jq 'length' "$f" 2>/dev/null) repos copiados"; else r="sin ejecutar"; fi
  fila "cada hora (min. 37)" "Copia el código de los proyectos al Vault (\`Procedimientos/scripts/recopilar-codigo.sh\`)" "$r"
  # Las tareas de Hermes (su propio cron, dentro del contenedor). Solo nombre, horario y resultado: el prompt no.
  local jobs=/home/mao/hermes/data/cron/jobs.json
  [[ -r "$jobs" ]] || return 0
  echo
  echo "Tareas del cron de [[Hermes]] (\`hermes/data/cron/jobs.json\`):"
  echo
  echo "| Tarea | Cuándo | Activa | Última vez | Resultado |"
  echo "|---|---|---|---|---|"
  local nombre cuando activa ultima estado
  while IFS=';' read -r nombre cuando activa ultima estado; do
    [[ "$activa" == true ]] && activa="sí" || { activa="⚠️ no"; avisos+=("Tarea de Hermes «$nombre» desactivada"); }
    if [[ "$estado" != ok ]]; then avisos+=("Tarea de Hermes «$nombre»: $estado"); estado="❌ $estado"; else estado="✅ ok"; fi
    fila "$nombre" "$cuando" "$activa" "${ultima:0:10}" "$estado"
  done < <(jq -r '(.jobs // .)[] | [.name, (.schedule_display // .schedule.display), ((.enabled and (.paused_at == null)) | tostring), (.last_run_at // "—"), (.last_status // "—")] | map(tostring | gsub("[;|]"; " ")) | join(";")' "$jobs" 2>/dev/null)
}

# ---------------------------------------------------------------- copias
copias() {
  local d ultimo
  echo "| Stack | Última copia |"
  echo "|---|---|"
  for d in "$DOCKER_DIR"/*/backups; do
    ultimo=$(ls -1 "$d" 2>/dev/null | sort | tail -1)
    [[ -n "$ultimo" ]] || continue
    fila "\`$(basename "$(dirname "$d")")\`" "${ultimo:0:4}-${ultimo:4:2}-${ultimo:6:2}"
  done
}

# ---------------------------------------------------------------- certificados
certificados() {
  local dominio sub fin
  dominio=$(docker exec caddy printenv HOMELAB_DOMAIN 2>/dev/null)
  if [[ -z "$dominio" ]]; then echo "No se pudo leer el dominio de Caddy."; avisos+=("Caddy: no responde"); return; fi
  echo "| Subdominio | Caduca |"
  echo "|---|---|"
  while read -r sub; do
    fin=$(echo | timeout 5 openssl s_client -connect 127.0.0.1:443 -servername "$sub.$dominio" 2>/dev/null \
      | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
    if [[ -n "$fin" ]]; then
      fin=$(date -d "$fin" +%F)
      if (( $(date -d "$fin" +%s) - $(date +%s) < 14 * 86400 )); then
        avisos+=("Certificado de \`$sub.\` caduca el $fin"); fin="⚠️ $fin"
      fi
    else fin="❌ sin certificado"; avisos+=("Sin certificado para \`$sub.\`"); fi
    fila "\`$sub.\`" "$fin"
  done < <(grep -oE '^[a-z0-9-]+\.\{\$HOMELAB_DOMAIN\}' "$DOCKER_DIR/caddy/caddy-config/Caddyfile" | cut -d. -f1)
}

# ---------------------------------------------------------------- nota
cuerpo() {
  # Cada sección a un fichero (no con $(...): en un subshell se perderían los avisos)
  local tmpd c s r t cp ce
  tmpd=$(mktemp -d); trap 'rm -rf "$tmpd"' RETURN
  contenedores > "$tmpd/c"; servicios > "$tmpd/s"; recursos > "$tmpd/r"
  tareas > "$tmpd/t"; copias > "$tmpd/cp"; certificados > "$tmpd/ce"
  c=$(<"$tmpd/c"); s=$(<"$tmpd/s"); r=$(<"$tmpd/r"); t=$(<"$tmpd/t"); cp=$(<"$tmpd/cp"); ce=$(<"$tmpd/ce")
  echo "## Resumen"
  echo
  if (( ${#avisos[@]} == 0 )); then
    echo "✅ **Todo en orden.** Ningún contenedor ni servicio caído ni unidad fallida, discos por debajo del 85 %, última"
    echo "actualización semanal sin fallos y certificados con más de 14 días."
  else
    echo "⚠️ **${#avisos[@]} aviso(s):**"
    echo
    printf -- '- %s\n' "${avisos[@]}"
  fi
  printf '\n## Contenedores\n\n%s\n\n## Servicios fuera de Docker\n\n%s\n\n' "$c" "$s"
  printf '## Discos y memoria\n\n%s\n\n## Tareas programadas\n\n%s\n\n' "$r" "$t"
  printf '## Copias de seguridad\n\nCopias que deja `update.sh` en `<stack>/backups/` (en el mismo disco).\n\n%s\n\n' "$cp"
  printf '## Certificados (Caddy)\n\n%s\n' "$ce"
}

nota() {
  local creada="$1" body="$2"
  cat <<EOF
---
tags: [homelab, homelab/estado]
aliases: [Estado, Estado actual, Cómo está el servidor]
generado-por: /home/mao/docker/_scripts/estado-servidor.sh
creation-date: $creada
modified-date: $HOY
---
# Estado del servidor

> [!info] Nota generada: no editar a mano
> La escribe \`_scripts/estado-servidor.sh\` (cron de mao, cada hora) y se rehace sola. **Comprobado: $AHORA.**
> Solo se reescribe si algo cambió o cada 24 h: si la hora de arriba tiene menos de un día, los datos son los de
> ahora. Qué es cada cosa: [[Sistema]], [[Servicios]], [[Tareas programadas]].

$body

## Relacionado

* [[Sistema]]
* [[Servicios]]
* [[Tareas programadas]]
* [[HomeLab]]
EOF
}

BODY="$(cuerpo)"
if [[ "${1:-}" == "--stdout" ]]; then nota "$HOY" "$BODY"; exit 0; fi

[[ -d "$VAULT/HomeLab" ]] || { echo "ERROR: no existe $VAULT/HomeLab"; exit 1; }
CREADA="$HOY"
if [[ -f "$NOTA" ]]; then
  CREADA=$(sed -n 's/^creation-date: //p' "$NOTA" | head -1)
  VIEJO=$(sed -n '/^## Resumen/,/^## Relacionado/p' "$NOTA")
  NUEVO=$(printf '%s\n\n## Relacionado' "$BODY")
  edad=$(( $(date +%s) - $(stat -c %Y "$NOTA") ))
  if [[ "$VIEJO" == "$NUEVO" ]] && (( edad < 86400 )); then exit 0; fi
fi
tmp="$(mktemp "$VAULT/HomeLab/.estado.XXXXXX")"
nota "${CREADA:-$HOY}" "$BODY" > "$tmp" && chmod 644 "$tmp" && mv "$tmp" "$NOTA"
