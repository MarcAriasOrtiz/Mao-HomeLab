#!/usr/bin/env bash
# update.sh — pi-hole: DNS con bloqueo de anuncios para la casa y el tailnet
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=()
MANUAL=("pihole|es un DNS de la casa: si falla, quien lo use se queda sin Internet; actualiza a mano cuando puedas vigilarlo")
copia() {
  copia_volumen pihole /etc/pihole &&
  copia_volumen pihole /etc/dnsmasq.d
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
