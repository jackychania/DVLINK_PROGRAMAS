#!/bin/bash
# Compila UNA fuente de programas de radio (G4KLX, F4FXL, CA6JAU) y deja
# los programas en DESTINO/programas y lo que necesitan en DESTINO/recursos.
#
#   bash construir.sh FUENTE DESTINO
#
# Deja también, porque lo pide la licencia GPL de estos programas:
#   DESTINO/recursos/licencia-FUENTE/: el texto de la licencia y qué se ha cambiado
#   DESTINO/codigo/codigo-FUENTE-COMMIT.tar.gz: el código exacto con el que se compila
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
GPL="${GPL:-$(cd "$(dirname "$0")" && pwd)/LICENSE}"
HILOS="$(nproc)"
[ -s "$GPL" ] || { echo "falta LICENSE (texto de la GPL) junto a construir.sh" >&2; exit 1; }
mkdir -p "$DESTINO/programas" "$DESTINO/recursos" "$CODIGO"

case "$FUENTE" in
	MMDVM_CM) REPO=juribeparada/MMDVM_CM ;;
	*) REPO="g4klx/$FUENTE" ;;
esac
DIR="$CODIGO/$FUENTE"
rm -rf "$DIR"
git clone -q --depth 1 "https://github.com/$REPO" "$DIR"

# Versión fija: se compila esa y no la última del autor. Lo lee también compilar.yml.
# El 30/12/2026 el autor añadió dPMR a MMDVMHost (3.367 líneas): no entra sin probarlo antes.
# FIJO MMDVMHost c0fde1d4252dfd75b849b92e86dd7d6a7e265b13
# Al subir este fichero a main, compilar.yml rehace solo las fuentes de la línea REHACER
# (separadas por espacios; «todo» las rehace todas). Cada fuente rehecha se descarga de
# nuevo en todas las Raspberry: poner aquí solo las que cambian.
# REHACER MMDVMHost
FIJO="$(sed -n "s/^# FIJO $FUENTE //p" "$0")"
if [ -n "$FIJO" ]; then
	git -C "$DIR" fetch -q --depth 1 origin "$FIJO"
	git -C "$DIR" checkout -q "$FIJO"
fi
COMMIT="$(git -C "$DIR" log -1 --abbrev=7 --format=%h)"

# Cambios de DvLink: antes de guardar el código, para que los lleve. Cada fichero
# cambiado lo dice en su primera línea, con la fecha.
CAMBIOS="Ninguno: es el código de su autor, sin cambios."
case "$FUENTE" in
	DMRGateway)
		# Las redes DMR ven «DvLink 2.0» como programa, menos BrandMeister, que
		# rechaza la entrada si no es la versión de DMRGateway (comprobado el
		# 22/12/2026). Sus servidores se llaman «BM_…». El tipo sigue siendo «MMDVM».
		grep -q 'url.c_str(), VERSION, "MMDVM")' "$DIR/DMRGateway.cpp" || { echo "DMRGateway ha cambiado: revisar el parche de DvLink"; exit 1; }
		sed -i 's/url.c_str(), VERSION, "MMDVM")/url.c_str(), name.compare(0U, 3U, "BM_") == 0 ? VERSION : "DvLink 2.0", "MMDVM")/' "$DIR/DMRGateway.cpp"
		CAMBIOS="DMRGateway.cpp, cambiado por DvLink el 22/12/2026: a las redes DMR que no son BrandMeister se presenta como «DvLink 2.0»."
		sed -i "1i // $CAMBIOS" "$DIR/DMRGateway.cpp"
		;;
	MMDVMHost)
		# En símplex, cada pasada que llega de la red mete delante el colchón entero
		# (720 ms) y ocho cabeceras, aunque la anterior siga saliendo por la antena. Con
		# pausas cortas se hace cola y el walkie acaba hasta 10 segundos por detrás
		# (visto el 31/12/2026). Aquí se cuenta lo que ya espera (DVLINK_COLA, en tramas
		# de 60 ms) y solo se completa lo que falte. En dúplex la cola se vacía en cada
		# pasada: sigue igual.
		S="$DIR/DMRSlot.cpp" M="$DIR/Modem"
		[ "$(grep -c 'for (unsigned int i = 0U; i < m_jitterSlots; i++)' "$S")" = 3 ] && [ "$(grep -c 'for (unsigned int i = 0U; i < NO_HEADERS_SIMPLEX; i++)' "$S")" = 3 ] &&
			grep -q '^#include <algorithm>' "$S" && grep -q '^const unsigned int NO_HEADERS_SIMPLEX = 8U;' "$S" &&
			grep -q '^	bool hasDMRSpace2() const;' "$M.h" && grep -q '^bool CModem::hasDMRSpace2() const' "$M.cpp" &&
			grep -q 'm_txDMRData2.freeSpace() / (DMR_FRAME_LENGTH_BYTES + 4U)' "$M.cpp" || { echo "MMDVMHost ha cambiado: revisar el parche de DvLink"; exit 1; }
		sed -i -e 's/for (unsigned int i = 0U; i < m_jitterSlots; i++)/for (unsigned int i = DVLINK_COLA; i < m_jitterSlots; i++)/' \
			-e 's/for (unsigned int i = 0U; i < NO_HEADERS_SIMPLEX; i++)/for (unsigned int i = std::min(DVLINK_COLA - std::min(DVLINK_COLA, m_jitterSlots), NO_HEADERS_SIMPLEX - 2U); i < NO_HEADERS_SIMPLEX; i++)/' \
			-e '/^const unsigned int NO_HEADERS_SIMPLEX = 8U;/a #define DVLINK_COLA (m_duplex ? 0U : m_queue.dataSize() / (DMR_FRAME_LENGTH_BYTES + 3U) + m_modem->getDMRQueue2())' "$S"
		sed -i '/^	bool hasDMRSpace2() const;/a \	unsigned int getDMRQueue2() const;' "$M.h"
		sed -i 's/^bool CModem::hasDMRSpace2() const/unsigned int CModem::getDMRQueue2() const\n{\n	return m_txDMRData2.dataSize() \/ (DMR_FRAME_LENGTH_BYTES + 5U);\n}\n\n&/' "$M.cpp"
		# Si la placa se calla a mitad de una respuesta, el programa se quedaba esperando el
		# resto para siempre: ni emitía, ni se quejaba, ni se cerraba. Ahora espera medio
		# segundo, tira ese trozo y sigue (CModem::getResponse empieza de nuevo).
		U="$DIR/UARTController.cpp"
		[ "$(grep -c 'n = ::select(m_fd + 1, &fds, nullptr, nullptr, nullptr);' "$U")" = 1 ] || { echo "MMDVMHost ha cambiado: revisar el parche de DvLink"; exit 1; }
		sed -i 's/^\t\t\tn = ::select(m_fd + 1, &fds, nullptr, nullptr, nullptr);/\t\t\tstruct timeval tv;\n\t\t\ttv.tv_sec  = 0;\n\t\t\ttv.tv_usec = 500000;\n\t\t\tn = ::select(m_fd + 1, \&fds, nullptr, nullptr, \&tv);\n\t\t\tif (n == 0) {\n\t\t\t\tLogError("The modem stopped halfway through a reply");\n\t\t\t\treturn -1;\n\t\t\t}/' "$U"
		CAMBIOS="DMRSlot.cpp, Modem.cpp/.h y UARTController.cpp, cambiados por DvLink el 31/12/2026: en símplex, una pasada que llega con la anterior aún en cola no vuelve a añadir el colchón entero, y no se queda esperando para siempre si la placa contesta a medias."
		sed -i "1i // $CAMBIOS" "$S" "$M.cpp" "$M.h" "$U"
		;;
esac

# Licencia y código.
L="$DESTINO/recursos/licencia-$FUENTE"
mkdir -p "$L" "$DESTINO/codigo"
cp "$GPL" "$L/GPL-2.0.txt"
cat > "$L/LEEME.txt" <<FIN
$FUENTE es un programa libre, con licencia GNU GPL versión 2 (GPL-2.0.txt).
Se ofrece SIN NINGUNA GARANTÍA. Puedes usarlo, estudiarlo, cambiarlo y
compartirlo como dice esa licencia.

Autor y código original: https://github.com/$REPO
Versión: $(git -C "$DIR" rev-parse HEAD)
Cambios de DvLink: $CAMBIOS

Código exacto con el que se ha compilado, gratis:
https://github.com/jackychania/DVLINK_PROGRAMAS/releases
(fichero codigo-$FUENTE-$COMMIT.tar.gz)
FIN
G="$(mktemp -d)"
C="$G/codigo-$FUENTE-$COMMIT"
mkdir "$C"
cp -r "$DIR" "$C/$FUENTE"
rm -rf "$C"/*/.git
cp "$L"/*.txt "$0" "$C/"
tar -C "$G" -czf "$DESTINO/codigo/codigo-$FUENTE-$COMMIT.tar.gz" "codigo-$FUENTE-$COMMIT"
rm -rf "$G"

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
		hacer "$DIR" DMRGateway
		cp -r "$DIR/Audio" "$DESTINO/recursos/DMRGateway-Audio"
		;;
	YSFClients)
		hacer "$DIR/YSFGateway" YSFGateway
		hacer "$DIR/DGIdGateway" DGIdGateway
		;;
	P25Clients)
		hacer "$DIR/P25Gateway" P25Gateway
		cp -r "$DIR/P25Gateway/Audio" "$DESTINO/recursos/P25Gateway-Audio"
		;;
	NXDNClients)
		hacer "$DIR/NXDNGateway" NXDNGateway
		cp -r "$DIR/NXDNGateway/Audio" "$DESTINO/recursos/NXDNGateway-Audio"
		;;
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
		# DMR2P25 y P252DMR, no: para pasar la voz llevan dentro el programa de una
		# emisora (Tytera MD-380) de licencia desconocida, y aquí no se reparte.
		;;
	*) echo "fuente desconocida: $FUENTE" >&2; exit 1 ;;
esac

# Qué versión se ha compilado (para la web de dvlink y para volver atrás).
printf '%s %s\n' "$FUENTE" "$(git -C "$DIR" log -1 --abbrev=7 --format='%h %cs')" > "$DESTINO/VERSION-$FUENTE.txt"
cat "$DESTINO/VERSION-$FUENTE.txt"
