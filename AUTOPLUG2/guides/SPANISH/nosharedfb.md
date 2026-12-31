# NoSharedFb

> Esta explicación es de SPDW Factory: el README original existe, pero dice poco o nada.

## Para qué sirve

Permite evitar los problemas de framebuffer compartido en homebrew que corre en modo sistema, pero ocupa la implementación estandar de framebuffer, despues de un ciclo de suspender-resumir (3.60-3.68)

## Cómo se usa

- Instálalo y reinicia la consola: a partir de ahí funciona solo

## Atención

Si la Vita no arranca, enciéndela manteniendo L: se omiten los plugins de config.txt.

## Archivos

| Archivo | Sección |
| --- | --- |
| ur0:tai/NoSharedFb.suprx | *main |
