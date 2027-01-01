#!/bin/bash
# Compila los dos programas que hacen falta para M17 en un hotspot:
#   MMDVMHost   el programa de la placa, el mismo que lleva DvLink hoy
#               (c0fde1d, 23/12/2026) con M17 repuesto por el M17 Project
#   M17Gateway  el que lo une con las salas (reflectores) M17
#
#   bash construir-m17.sh FUENTE DESTINO
#
# Va aparte de construir.sh y de la compilación de los lunes, a propósito: la
# versión es fija y nada de lo que DvLink instala hoy cambia.
# Necesita: build-essential git libmosquitto-dev nlohmann-json3-dev.
set -euo pipefail

FUENTE="$1"
DESTINO="$2"
CODIGO="${CODIGO:-/tmp/fuentes-m17}"
GPL="${GPL:-$(cd "$(dirname "$0")" && pwd)/LICENSE}"
[ -s "$GPL" ] || { echo "falta LICENSE (texto de la GPL) junto a construir-m17.sh" >&2; exit 1; }
case "$FUENTE" in
	# El último commit del M17 Project sobre nuestro mismo c0fde1d, antes de dPMR.
	MMDVMHost) FIJO=9b0c0ec ;;
	M17Gateway) FIJO=ed1a12e ;;
	*) echo "fuente desconocida: $FUENTE" >&2; exit 1 ;;
esac
REPO="M17-Project/$FUENTE"
DIR="$CODIGO/$FUENTE"
rm -rf "$DIR"
mkdir -p "$DESTINO/programas" "$DESTINO/recursos" "$DESTINO/codigo" "$CODIGO"
git clone -q "https://github.com/$REPO" "$DIR"
git -C "$DIR" checkout -q "$FIJO"
COMPLETO="$(git -C "$DIR" rev-parse HEAD)"

CAMBIOS="Ninguno: es el código de su autor, sin cambios."
case "$FUENTE" in
	MMDVMHost)
		# Los dos cambios de construir.sh, iguales.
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

# Licencia y código exacto, como pide la GPL.
L="$DESTINO/recursos/licencia-$FUENTE-m17"
mkdir -p "$L"
cp "$GPL" "$L/GPL-2.0.txt"
cat > "$L/LEEME.txt" <<FIN
$FUENTE (con M17) es un programa libre, con licencia GNU GPL versión 2 (GPL-2.0.txt).
Se ofrece SIN NINGUNA GARANTÍA. Puedes usarlo, estudiarlo, cambiarlo y
compartirlo como dice esa licencia.

Autores: Jonathan Naylor G4KLX, el M17 Project y quienes figuran en el código.
Código original: https://github.com/$REPO
Versión: $COMPLETO
Cambios de DvLink: $CAMBIOS

El código exacto con el que se ha compilado va junto a este programa, en
codigo-$FUENTE-m17-$FIJO.tar.gz.
FIN
G="$(mktemp -d)"
C="$G/codigo-$FUENTE-m17-$FIJO"
mkdir "$C"
cp -r "$DIR" "$C/$FUENTE"
rm -rf "$C/$FUENTE/.git"
cp "$L"/*.txt "$0" "$C/"
tar -C "$G" -czf "$DESTINO/codigo/codigo-$FUENTE-m17-$FIJO.tar.gz" "codigo-$FUENTE-m17-$FIJO"
rm -rf "$G"

case "$FUENTE" in MMDVMHost) P=MMDVM-Host ;; M17Gateway) P=M17Gateway ;; esac
make -s -C "$DIR" -j"$(nproc)" "$P" >/dev/null 2>"$CODIGO/error.txt" || { cat "$CODIGO/error.txt"; exit 1; }
install -m 755 "$DIR/$P" "$DESTINO/programas/$P"
case "$FUENTE" in
	MMDVMHost) cp "$DIR/RSSI.dat" "$DESTINO/recursos/RSSI.dat" ;;
	M17Gateway) cp -r "$DIR/Audio" "$DESTINO/recursos/M17Gateway-Audio" ;;
esac
printf '%s %s\n' "$FUENTE-m17" "$FIJO" > "$DESTINO/VERSION-$FUENTE-m17.txt"
cat "$DESTINO/VERSION-$FUENTE-m17.txt"
