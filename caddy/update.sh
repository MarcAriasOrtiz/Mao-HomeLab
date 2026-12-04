#!/usr/bin/env bash
# update.sh — caddy: proxy inverso (imagen construida en local con el plugin de Cloudflare)
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=(caddy)
copia() {
  copia_volumen caddy /etc/caddy &&   # Caddyfile
  copia_volumen caddy /data           # certificados
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
