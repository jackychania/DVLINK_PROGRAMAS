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
MD380="${MD380:-/tmp/md380}" # programa de la MD-380 (ver md380/LEEME.md)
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
	MMDVMHost)
		hacer "$DIR" MMDVM-Host
		cp "$DIR/RSSI.dat" "$DESTINO/recursos/RSSI.dat"
		;;
	DMRGateway)
		# Las redes DMR ven «DvLink 2.0» como programa, menos BrandMeister, que
		# rechaza la entrada si no es la versión de DMRGateway (comprobado el
		# 22/12/2026). Sus servidores se llaman «BM_…». El tipo sigue siendo «MMDVM».
		grep -q 'url.c_str(), VERSION, "MMDVM")' "$DIR/DMRGateway.cpp" || { echo "DMRGateway ha cambiado: revisar el parche de DvLink"; exit 1; }
		sed -i 's/url.c_str(), VERSION, "MMDVM")/url.c_str(), name.compare(0U, 3U, "BM_") == 0 ? VERSION : "DvLink 2.0", "MMDVM")/' "$DIR/DMRGateway.cpp"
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
		# DMR2P25 y P252DMR pasan la voz de un sistema a otro con el programa
		# interno de la emisora MD-380, que solo funciona en ARM de 32 bits
		# con procesador ARMv7 o más (Pi 2, 3 y 4 con sistema de 32 bits,
		# también Raspberry Pi OS de 32 bits). En Pi Zero y Pi 1 no arrancan:
		# DvLink no los ofrece allí. Si algo falla, se sigue sin ellos.
		if [ "$(dpkg --print-architecture)" = armhf ]; then
			if (
				# (dentro de un «if» bash no para solo con los fallos: «|| exit 1»)
				DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends wget >/dev/null || exit 1
				for v in md380_vocoder imbe_vocoder; do
					git clone -q --depth 1 "https://github.com/nostar/$v" "$CODIGO/$v" || exit 1
				done
				# El programa de la MD-380 (md380fw.img y md380ram.img): si están
				# en la carpeta md380/ de este repositorio se usan esos; si no, se
				# descargan de la web de siempre (dudetronics.com).
				if [ -s "$MD380/md380fw.img" ] && [ -s "$MD380/md380ram.img" ]; then
					echo "== MD-380: uso los ficheros de la carpeta md380/"
					cp "$MD380/md380fw.img" "$MD380/md380ram.img" "$CODIGO/md380_vocoder/"
					sed -i '/wget /d' "$CODIGO/md380_vocoder/Makefile"
				else
					# La web de la MD-380 a veces no contesta: como mucho 3
					# intentos de 30 segundos, y si no, se sigue sin los puentes
					# (si no, wget reintenta sin fin y la compilación se atasca).
					sed -i 's/wget /wget --tries=3 --timeout=30 /' "$CODIGO/md380_vocoder/Makefile"
				fi
				for v in md380_vocoder imbe_vocoder; do
					make -s -C "$CODIGO/$v" >/dev/null || exit 1
					make -s -C "$CODIGO/$v" install >/dev/null || exit 1
				done
				# El programa de la MD-380 está hecho para una dirección fija de
				# memoria: con «PIE» (lo normal hoy al compilar) compila bien,
				# pero se cierra en cuanto entra voz (comprobado el 27/12/2026).
				for p in DMR2P25 P252DMR; do
					sed -i '/^CFLAGS/s/$/ -fno-pie -no-pie/' "$DIR/$p/Makefile"
					hacer "$DIR/$p" "$p"
					readelf -h "$DESTINO/programas/$p" | grep -q 'Type: *EXEC' || { echo "$p ha salido como PIE" >&2; exit 1; }
				done
			); then
				echo "== DMR2P25 y P252DMR listos"
			else
				echo "AVISO: no se han podido compilar DMR2P25 ni P252DMR; sigo sin ellos." >&2
				echo "AVISO: si falla la descarga de la MD-380, pon md380fw.img y md380ram.img en la carpeta md380/ del repositorio (ver md380/LEEME.md)." >&2
				rm -f "$DESTINO/programas/DMR2P25" "$DESTINO/programas/P252DMR"
			fi
		fi
		;;
	*) echo "fuente desconocida: $FUENTE" >&2; exit 1 ;;
esac

# Qué versión se ha compilado (para la web de dvlink y para volver atrás).
printf '%s %s\n' "$FUENTE" "$(git -C "$DIR" log -1 --abbrev=7 --format='%h %cs')" > "$DESTINO/VERSION-$FUENTE.txt"
cat "$DESTINO/VERSION-$FUENTE.txt"
