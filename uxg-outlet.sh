#!/bin/sh
# A --router-power command for UniFi gateways with a built-in switched outlet (UXG-Pro): `uxg-outlet.sh on|off`.
# It asks the gateway's own udapi server, as UniFi's scripts do, so it works with the WAN and the controller down.
# It switches every outlet the gateway has (the UXG-Pro has one), then checks that the setting took.
set -eu

case "${1-}" in
on) want=true ;;
off) want=false ;;
*)
	echo "usage: $0 on|off" >&2
	exit 2
	;;
esac

now=$(ubios-udapi-client get -r /peripherals)
new=$(printf '%s' "$now" | jq --argjson want "$want" '
	if (.acOutlets // []) == [] then error("this gateway has no switched outlet") else .acOutlets[].relayState = $want end')
ubios-udapi-client put -r /peripherals "$new" >/dev/null

now=$(ubios-udapi-client get -r /peripherals)
if ! printf '%s' "$now" | jq -e --argjson want "$want" 'all(.acOutlets[]; .relayState == $want)' >/dev/null; then
	echo "$0: the outlet didn't turn $1" >&2
	exit 1
fi
