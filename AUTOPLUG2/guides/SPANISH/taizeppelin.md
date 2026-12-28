# Tai Zeppelin 2.0

## Para qué sirve

Un menú que se abre antes que los demás plugins y un registro de lo que se carga en cada inicio.

## Cómo se usa

Mantén Cuadrado (gráficos) o R + Cuadrado (texto) mientras la Vita se inicia para abrirlo. Desde el menú puedes iniciar sin plugins, omitir uno, apagarlo en config.txt, elegir qué va en ux0: en ese inicio, leer los registros, reiniciar o apagar.

Si un plugin detiene el inicio, la próxima vez el menú se abre solo y a los 20 segundos sigue sin ese plugin. En la app los registros están en la página de config.txt.

## 2.0

- Al arrancar la Vita mantén Cuadrado para el menú gráfico o R + Cuadrado para el de texto. En Opciones, o en AutoPlugin, elige otros botones o apaga uno de los dos.
- Gestor de archivos antes de los plugins: copiar, mover, renombrar, borrar, nueva carpeta, leer un texto. Izquierda y derecha saltan una página en cada lista.
- Memoria y SD hace lo que hacía EmergencyMount: las memorias como USB en el PC. Además revisa la SD que la Vita quiere formatear y puede mantenerla como ux0: en cada inicio.
- El informe de cada inicio, TAI ZEPPELIN FRONTBERICHT, lleva fecha y hora, número, hora al segundo y ruta de cada plugin, y el motivo debajo de los que fallaron.
- Busca plugins que no deberían ir juntos. henkaku ya no se puede apagar por error.

Hecho y probado en una PS Vita 1000 (OLED), 3.65 Ensō. Sigue en desarrollo: las novedades aún deben probarse en la consola. Si la Vita no arranca, enciéndela manteniendo L.

## Atención

Probado en una PS Vita 1000, 3.65 Ensō. Solo ve los plugins de config.txt que van después de él, no los de boot_config.txt. L también lo omite. En PlayStation TV no hay menú: solo omite el plugin que detuvo el último inicio.

Si la Vita no arranca, enciéndela manteniendo L: se saltan los plugins de config.txt.

## Archivos

| Archivos | Sección |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
