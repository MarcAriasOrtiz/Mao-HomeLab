#!/usr/bin/env bash
# update.sh — pi-hole-tailscale: DNS de la casa (Pi-hole) dentro del tailnet
# Uso: ./update.sh (simulación) · --apply · --apply <servicio> · --copia   (detalle en ../_scripts/update-lib.sh)
STACK_DIR="$(cd "$(dirname "$0")" && pwd)"
ACTUALIZAR=()
MANUAL=("pihole|es el DNS de toda la casa: si falla, no hay Internet; actualiza a mano cuando puedas vigilarlo"
        "pihole-tailscale|pihole usa su red; al recrearlo se recrea también pihole")
copia() {
  copia_volumen pihole /etc/pihole &&
  copia_volumen pihole /etc/dnsmasq.d &&
  copia_volumen pihole-tailscale /var/lib/tailscale
}
source "$STACK_DIR/../_scripts/update-lib.sh"
main "$@"
