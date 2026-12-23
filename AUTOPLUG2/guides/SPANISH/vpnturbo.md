# Vita Turbo VPN v0.1.0

## Para qué sirve

Hace pasar todo el tráfico de la Vita, juegos incluidos, por tu servidor VPN. No es una VPN gratis: necesitas un perfil WireGuard (.conf) de tu router, tu servidor o un servicio VPN.

## Cómo se usa

1. Instala el plugin con todos sus archivos.
2. Copia el .conf en ux0:data/vita-turbo-vpn/profiles/
3. En AutoPlugin, página VPN, elige el perfil.
4. Reinicia la Vita.
5. Activa VPN Enabled en Ajustes > Red > VPN Settings.

## El candado

| Color | Significado |
| --- | --- |
| Blanco | VPN activa |
| Rojo | Tráfico detenido: reconexión o Lockdown |
| Ninguno | VPN apagada o en pausa |

## Atención

Experimental: su autor solo la probó en el firmware 3.60. Se apaga en cada reinicio. Sin juego ad hoc mientras está activa. El .conf contiene tu clave privada: no se lo des a nadie.

Si la Vita no arranca, enciéndela manteniendo L: se saltan los plugins de config.txt.
