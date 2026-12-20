# Programa de la emisora MD-380 (para los puentes DMR → P25 y P25 → DMR)

Los puentes **DMR2P25** y **P252DMR** convierten la voz usando el programa
interno de la emisora Tytera MD-380. Al compilar se descarga de:

- http://www.dudetronics.com/radio/md380fw.img
- http://www.dudetronics.com/radio/md380ram.img

**Si esa web deja de funcionar**, consigue esos dos ficheros por otro lado y
ponlos aquí, en esta carpeta `md380/`, con esos mismos nombres:

    md380/md380fw.img
    md380/md380ram.img

La compilación de GitHub los usará en lugar de descargarlos. Si no están y la
descarga falla, se compila todo lo demás y solo faltan esos dos puentes.

Solo funcionan en Raspberry Pi 2, 3 o 4 con sistema de 32 bits (no en Pi Zero
ni Pi 1).
