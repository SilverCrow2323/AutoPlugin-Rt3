# ARK-4's ef2xmc plugin

> Esta explicación es de SPDW Factory, no del autor: el README original no se encuentra.

## Para qué sirve

Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's xmc0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both devices to be accessed at the same time.

## Cómo se usa

- Vale solo para la app que lo necesita, ya elegida por AutoPlugin

## Atención

Si la Vita no arranca, enciéndela manteniendo L: se omiten los plugins de config.txt.

## Archivos

| Archivo | Sección |
| --- | --- |
| ur0:tai/ef2xmc.suprx | *NPUZ01234 |
| ur0:tai/ef2xmc.suprx | *SCPS10084 |
