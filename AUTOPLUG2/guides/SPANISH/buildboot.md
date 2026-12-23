# Build Boot 1.0

## Para qué sirve

Mantén **X** mientras la Vita arranca. Un menú pregunta desde qué iniciar; solo salen las memorias presentes.

| Menu | |
| --- | --- |
| SD2Vita | SD2Vita pasa a ux0:, la tarjeta de Sony a uma0: |
| Tarjeta de Sony | La tarjeta pasa a ux0:, SD2Vita a uma0: |
| Memoria interna | La memoria interna pasa a ux0: |
| Recovery | PS Vita Recovery Menu si está, si no cómo abrir la de Sony |
| Zeppelin | Abre Tai Zeppelin 1.2 |
| Reiniciar, Apagar |  |

## Cómo se usa

**X** solo para este inicio, **Cuadrado** desde ahora, **Círculo** inicio normal. Sin respuesta sigue a los 30 segundos.

## Atención

No monta nada por sí mismo: escribe los ajustes de StorageMgr, que debe ir después en config.txt, o de YAMT (un reinicio más). Las burbujas de apps de la otra memoria no se abren. Sin menú en PlayStation TV. Aún no probado en consola: guarda una copia de config.txt y mantén **L** si la Vita no arranca.

## Archivos

| Archivo | Sección |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
