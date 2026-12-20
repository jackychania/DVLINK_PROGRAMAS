#!/bin/bash
# Compila UNA fuente de programas de radio (G4KLX, F4FXL, CA6JAU) y deja
# los programas en DESTINO/programas y lo que necesitan en DESTINO/recursos.
#
#   bash construir.sh FUENTE DESTINO
#
# FUENTE: MMDVMHost DMRGateway YSFClients P25Clients NXDNClients
#         DAPNETGateway APRSGateway Display-Driver MMDVMCal DStarGateway MMDVM_CM
#
# Necesita: build-essential git libmosquitto-dev libboost-dev
# nlohmann-json3-dev libcurl4-openssl-dev.
set -euo pipefail

FUENTE="$1"
DESTINO="$2"
CODIGO="${CODIGO:-/tmp/fuentes}"
HILOS="$(nproc)"
mkdir -p "$DESTINO/programas" "$DESTINO/recursos" "$CODIGO"

case "$FUENTE" in
	MMDVM_CM) REPO=juribeparada/MMDVM_CM ;;
	*) REPO="g4klx/$FUENTE" ;;
esac
DIR="$CODIGO/$FUENTE"
rm -rf "$DIR"
git clone -q --depth 1 "https://github.com/$REPO" "$DIR"

hacer() { # carpeta programa [nombre-final]
	echo "== $2"
	make -s -C "$1" -j"$HILOS" "$2" >/dev/null 2>"$CODIGO/error.txt" || { cat "$CODIGO/error.txt"; exit 1; }
	install -m 755 "$1/$2" "$DESTINO/programas/${3:-$2}"
}

case "$FUENTE" in
	MMDVMHost) hacer "$DIR" MMDVM-Host ;;
	DMRGateway)
		hacer "$DIR" DMRGateway
		cp -r "$DIR/Audio" "$DESTINO/recursos/DMRGateway-Audio"
		;;
	YSFClients)
		hacer "$DIR/YSFGateway" YSFGateway
		hacer "$DIR/DGIdGateway" DGIdGateway
		;;
	P25Clients) hacer "$DIR/P25Gateway" P25Gateway ;;
	NXDNClients) hacer "$DIR/NXDNGateway" NXDNGateway ;;
	DAPNETGateway) hacer "$DIR" DAPNETGateway ;;
	APRSGateway) hacer "$DIR" APRSGateway ;;
	Display-Driver) hacer "$DIR" MMDVM-Display ;;
	MMDVMCal) hacer "$DIR" MMDVMCal ;;
	DStarGateway)
		echo "== DStarGateway"
		make -s -C "$DIR" -j"$HILOS" >/dev/null 2>"$CODIGO/error.txt" || { cat "$CODIGO/error.txt"; exit 1; }
		install -m 755 "$DIR/DStarGateway/dstargateway" "$DESTINO/programas/DStarGateway"
		cp -r "$DIR/Data" "$DESTINO/recursos/DStarGateway-Data"
		;;
	MMDVM_CM)
		for p in YSF2DMR DMR2YSF YSF2NXDN YSF2P25 DMR2NXDN NXDN2DMR; do hacer "$DIR/$p" "$p"; done
		;;
	*) echo "fuente desconocida: $FUENTE" >&2; exit 1 ;;
esac

# Qué versión se ha compilado (para la web de dvlink y para volver atrás).
printf '%s %s\n' "$FUENTE" "$(git -C "$DIR" log -1 --abbrev=7 --format='%h %cs')" > "$DESTINO/VERSION-$FUENTE.txt"
cat "$DESTINO/VERSION-$FUENTE.txt"
