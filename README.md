# DVLINK_PROGRAMAS

Programas de radio **de terceros** que usa dvlink 2.0, compilados para cada tipo de Raspberry. Aquí no hay nada de la lógica de dvlink: solo se compila el código oficial de sus autores.

| Programa | Autor | Código | Licencia |
|---|---|---|---|
| MMDVMHost, DMRGateway, YSFClients, P25Clients, NXDNClients, DAPNETGateway, APRSGateway, Display-Driver, MMDVMCal, DStarGateway | Jonathan Naylor G4KLX (DStarGateway: Geoffrey Merck F4FXL) | https://github.com/g4klx | GPL-2.0 |
| MMDVM_CM (puentes YSF2DMR, DMR2YSF, YSF2NXDN, YSF2P25, DMR2NXDN) | Andy Uribe CA6JAU | https://github.com/juribeparada/MMDVM_CM | GPL-2.0 |

## Cómo se compila

- `construir.sh FUENTE DESTINO` compila una fuente.
- `.github/workflows/compilar.yml` lo hace en GitHub, cada fuente en su máquina, y publica una *release* con:
  - `FUENTE-armv6-trixie.tar.gz`: cada fuente por separado.
  - `programas-armv6-trixie.tar.gz`: todo junto (carpetas `programas/` y `recursos/`).
  - `SHA256SUMS` y `VERSIONES-*.txt` (versión de cada programa).
- **armv6-trixie** (Pi Zero W y Pi 1, Raspberry Pi OS de 32 bits): se imita la Raspberry con QEMU dentro de un sistema Raspbian trixie de verdad.

El código fuente de cada versión es el de su repositorio oficial en el commit que figura en `VERSIONES-*.txt`.
