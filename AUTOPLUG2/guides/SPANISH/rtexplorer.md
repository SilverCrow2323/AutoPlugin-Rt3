# Esplora Risorse (Explorador de archivos) 1.0 beta

## Para qué sirve

Abre las carpetas de la Vita desde los Ajustes, con páginas al estilo de Sony. Es la última entrada de los Ajustes, **Explorador de archivos**.

## Cómo se usa

Elige *Todas las memorias*, o ve directo a `ux0:data` o `ur0:tai`. *Mostrar las particiones del sistema* añade las de Sony, solo para leer.

| Botón | Qué hace |
| --- | --- |
| X | Abrir |
| □ | Seleccionar: después, tocar también selecciona |
| △ | Menú: copiar, cortar, pegar, eliminar, renombrar, detalles, nueva carpeta, ordenar |
| O | Atrás; con algo seleccionado, quita la selección |
| L / R | Primero y último |

## Lo que no hace

Abre carpetas y textos. Para imágenes, música, vídeos, comprimidos y VPK usa la app File Manager o VitaShell. No hay FTP. Los archivos de los juegos siguen cifrados.

## Cuidado

No hay papelera. `ur0:tai`, `ux0:app` y las demás carpetas que la consola necesita no se pueden eliminar, mover ni renombrar; lo que hay dentro sí, tras una pregunta. Nada se sobrescribe: una segunda copia pasa a ser *nombre (2)*. **Beta: solo ha pasado pruebas en PC, nunca en una consola. Guarda copia de lo importante.** Si algo falla, el informe está en `ur0:data/rtexplorer/log.txt`.

## Archivos

| Archivo | Dónde |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
