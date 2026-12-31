# DVLINK_PROGRAMAS

Programas de radio **de terceros** que usa dvlink 2.0, compilados para cada tipo de Raspberry. Aquí no hay nada de la lógica de dvlink.

## Licencia

Estos programas son libres, con licencia **GNU GPL versión 2** ([LICENSE](LICENSE)), igual que los guiones de este repositorio. Se ofrecen **sin ninguna garantía**. DvLink tiene su propia licencia, que no los limita.

- **Texto de la licencia**: en cada paquete, en `recursos/licencia-FUENTE/`.
- **Código exacto** con el que se compila cada uno: en la misma *release*, `codigo-FUENTE-COMMIT.tar.gz`, con nuestros cambios puestos y el guion que lo compila.

### Qué cambia DvLink

| Programa | Cambio | Desde |
|---|---|---|
| DMRGateway | Se presenta como «DvLink 2.0» a las redes DMR que no son BrandMeister | 22/12/2026 |
| MMDVMHost | En DMR, la voz guardada ya no se acumula de un cambio al siguiente | 31/12/2026 |
| MMDVMHost | Si la placa se corta a media respuesta, no se queda esperando: sigue a los 0,5 segundos | 31/12/2026 |

Los demás se compilan tal como los publica su autor. DMR2P25 y P252DMR, de MMDVM_CM, no se compilan aquí: llevan dentro el programa de una emisora de licencia desconocida.

## Programas

| Programa | Autor | Código | Licencia |
|---|---|---|---|
| MMDVMHost, DMRGateway, YSFClients, P25Clients, NXDNClients, DAPNETGateway, APRSGateway, Display-Driver, MMDVMCal, DStarGateway | Jonathan Naylor G4KLX (DStarGateway: Geoffrey Merck F4FXL) | https://github.com/g4klx | GPL-2.0 |
| MMDVM_CM (puentes YSF2DMR, DMR2YSF, YSF2NXDN, YSF2P25, DMR2NXDN, NXDN2DMR) | Andy Uribe CA6JAU | https://github.com/juribeparada/MMDVM_CM | GPL-2.0 |

## Cómo se compila

- `construir.sh FUENTE DESTINO` compila una fuente.
- `.github/workflows/compilar.yml` lo hace en GitHub, cada fuente y combinación en su máquina, y publica una *release* con:
  - `FUENTE-ARQ-SISTEMA-COMMIT.tar.gz`: cada fuente por separado (COMMIT = commit del autor, 7 letras).
  - `programas-ARQ-SISTEMA.tar.gz`: todo junto (carpetas `programas/` y `recursos/`), cuando se han compilado las 11 fuentes.
  - `codigo-FUENTE-COMMIT.tar.gz`: el código con el que se ha compilado.
  - `SHA256SUMS` y `VERSIONES-ARQ-SISTEMA.txt` (versión de cada programa).
- Cada lunes de madrugada (domingo, 23:17 UTC) mira si los autores han cambiado algo y solo compila lo nuevo. Para algo urgente, a mano cualquier día: [«Run workflow»](https://github.com/jackychania/DVLINK_PROGRAMAS/actions/workflows/compilar.yml). Ahí se puede marcar «todo» para recompilarlo todo.

| Combinación | Para qué máquina | Cómo se compila |
|---|---|---|
| `armv6-trixie`, `armv6-bookworm` | Cualquier Raspberry con Raspberry Pi OS de 32 bits (también Zero W y Pi 1) | Raspbian de verdad imitado con QEMU |
| `armv7-trixie`, `armv7-bookworm` | Otras placas con Debian de 32 bits (armhf) | Debian imitado con QEMU |
| `arm64-trixie`, `arm64-bookworm` | Raspberry Pi 3/4/5/Zero 2 con sistema de 64 bits | Máquina ARM de GitHub |
| `amd64-trixie`, `amd64-bookworm` | PC normal con Debian | Máquina normal de GitHub |

El commit de cada versión figura en `VERSIONES-*.txt`.
