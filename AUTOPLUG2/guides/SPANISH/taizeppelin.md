# Tai Zeppelin 3.0

## Para qué sirve

Un menú que se abre antes que los demás plugins y un registro de lo que se carga en cada inicio.

## Cómo se usa

Mantén Cuadrado (gráficos) o R + Cuadrado (texto) mientras la Vita se inicia para abrirlo. Desde el menú puedes iniciar sin plugins, omitir uno, apagarlo en config.txt, elegir qué va en ux0: en ese inicio, leer los registros, reiniciar o apagar.

Si un plugin detiene el inicio, la próxima vez el menú se abre solo y a los 20 segundos sigue sin ese plugin. En la app los registros están en la página de config.txt.

## 3.0

- El menú tiene secciones: Inicio, Diagnóstico, Plugins, config.txt y boot_config.txt, Archivos, Memoria y SD, Opciones.
- De cada problema dice qué falla, por qué pasó y qué hace el arreglo: archivo que falta, plugin necesario apagado, orden equivocado, conflicto, otro firmware, plugin nuevo desde el último buen inicio.
- Sabe lo que sabe AutoPlugin: nombres, descripciones, conflictos con su motivo, orden. AutoPlugin lo escribe cada vez que se abre.
- Se abre solo tras un inicio detenido por un plugin, con la pantalla quieta, sin terminar dos veces o con errores nuevos.
- Si nadie responde repara config.txt donde es seguro, y un plugin que detuvo dos inicios se apaga. Siempre con copia. Se desactiva en Opciones.
- Triángulo sobre un plugin lo mueve con arriba y abajo. Igual en AutoPlugin, en la gestión de plugins.
- Cuadrado abre config.txt, Triángulo boot_config.txt, y se editan línea a línea. En boot_config.txt las líneas del sistema están bloqueadas.
- Tras cada buen inicio queda una copia de config.txt: una opción la repone, otra deshace el último cambio.
- Buscar el plugin culpable: la mitad de los plugins en cada inicio, hasta que tiene nombre.
- Gestor de archivos antes de los plugins: copiar, mover, renombrar, borrar, nueva carpeta, leer un texto. Izquierda y derecha saltan una página en cada lista.
- Memoria y SD hace lo que hacía EmergencyMount: las memorias como USB en el PC. Además revisa la SD que la Vita quiere formatear y puede mantenerla como ux0: en cada inicio.

Hecho y probado en una PS Vita 1000 (OLED), 3.65 Enso. Sigue en desarrollo: las novedades aún deben probarse en la consola. Si la Vita no arranca, enciéndela manteniendo L.

## Atención

Probado en una PS Vita 1000, 3.65 Enso. Solo ve los plugins de config.txt que van después de él, no los de boot_config.txt. L también lo omite. En PlayStation TV no hay menú: solo omite el plugin que detuvo el último inicio.

Si la Vita no arranca, enciéndela manteniendo L: se saltan los plugins de config.txt.

## Archivos

| Archivos | Sección |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
