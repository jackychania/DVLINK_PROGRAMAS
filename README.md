# DVLINK_PROGRAMAS

Programas de radio **de terceros** que usa dvlink 2.0, compilados para cada tipo de Raspberry. Aquí no hay nada de la lógica de dvlink: solo se compila el código oficial de sus autores.

| Programa | Autor | Código | Licencia |
|---|---|---|---|
| MMDVMHost, DMRGateway, YSFClients, P25Clients, NXDNClients, DAPNETGateway, APRSGateway, Display-Driver, MMDVMCal, DStarGateway | Jonathan Naylor G4KLX (DStarGateway: Geoffrey Merck F4FXL) | https://github.com/g4klx | GPL-2.0 |
| MMDVM_CM (puentes YSF2DMR, DMR2YSF, YSF2NXDN, YSF2P25, DMR2NXDN, NXDN2DMR; y DMR2P25 y P252DMR, que solo van en Pi 2, 3 y 4 de 32 bits; ver md380/LEEME.md) | Andy Uribe CA6JAU | https://github.com/juribeparada/MMDVM_CM | GPL-2.0 |

## Cómo se compila

- `construir.sh FUENTE DESTINO` compila una fuente.
- `.github/workflows/compilar.yml` lo hace en GitHub, cada fuente y combinación en su máquina, y publica una *release* con:
  - `FUENTE-ARQ-SISTEMA-COMMIT.tar.gz`: cada fuente por separado (COMMIT = commit del autor, 7 letras).
  - `programas-ARQ-SISTEMA.tar.gz`: todo junto (carpetas `programas/` y `recursos/`), cuando se han compilado las 11 fuentes.
  - `SHA256SUMS` y `VERSIONES-ARQ-SISTEMA.txt` (versión de cada programa).
- Cada día a las 02:17 UTC mira si los autores han cambiado algo y solo compila lo nuevo. A mano («Run workflow») se puede marcar «todo» para recompilarlo todo.

| Combinación | Para qué máquina | Cómo se compila |
|---|---|---|
| `armv6-trixie`, `armv6-bookworm` | Cualquier Raspberry con Raspberry Pi OS de 32 bits (también Zero W y Pi 1) | Raspbian de verdad imitado con QEMU |
| `armv7-trixie`, `armv7-bookworm` | Otras placas con Debian de 32 bits (armhf) | Debian imitado con QEMU |
| `arm64-trixie`, `arm64-bookworm` | Raspberry Pi 3/4/5/Zero 2 con sistema de 64 bits | Máquina ARM de GitHub |
| `amd64-trixie`, `amd64-bookworm` | PC normal con Debian | Máquina normal de GitHub |

El código fuente de cada versión es el de su repositorio oficial en el commit que figura en `VERSIONES-*.txt`.
