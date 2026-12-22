# Tai Zeppelin v1.1 beta

## Para qué sirve

Un menú que se abre antes que los demás plugins y un registro de lo que se carga en cada inicio.

## Cómo se usa

Mantén Cuadrado (texto) o R + Cuadrado (gráficos) mientras la Vita se inicia. Desde el menú puedes iniciar sin plugins, omitir uno, apagarlo en config.txt, elegir qué va en ux0: en ese inicio, leer los registros, reiniciar o apagar.

Si un plugin detiene el inicio, la próxima vez el menú se abre solo y a los 20 segundos sigue sin ese plugin. En la app los registros están en la página de config.txt.

## Atención

Probado en una PS Vita 1000, 3.65 Ensō. Solo ve los plugins de config.txt que van después de él, no los de boot_config.txt. L también lo omite. En PlayStation TV no hay menú: solo omite el plugin que detuvo el último inicio.

Si la Vita no arranca, enciéndela manteniendo L: se saltan los plugins de config.txt.

## Archivos

| Archivos | Sección |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
