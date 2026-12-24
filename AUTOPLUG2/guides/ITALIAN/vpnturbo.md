# Vita Turbo VPN v0.1.0

## A cosa serve

Fa passare tutta la rete della Vita, giochi compresi, da un tuo server VPN. Non dà una VPN gratis: serve un profilo WireGuard (.conf) del tuo router, del tuo server o di un servizio VPN.

## Come si usa

1. Installa il plugin con tutti i suoi file.
2. Copia il .conf in ux0:data/vita-turbo-vpn/profiles/
3. In AutoPlugin: Rt:Vita Toolset > VPN, scegli il profilo.
4. Riavvia la Vita.
5. Accendi VPN Enabled in Impostazioni > Rete > VPN Settings.

## Lucchetto in alto

| Colore | Significato |
| --- | --- |
| Bianco | VPN attiva |
| Rosso | Traffico fermo: la VPN si sta ricollegando, o c'è il Lockdown |
| Nessuno | VPN spenta o in pausa |

## Attenzione

Sperimentale: provata dal suo autore solo su firmware 3.60. Dopo ogni riavvio è spenta. Niente gioco ad hoc mentre è accesa. Se la rete non va più: Rt:Vita Toolset > VPN > La rete non va più. Il .conf contiene la tua chiave privata: non darlo a nessuno.

Se la Vita non si avvia, accendila tenendo premuto L: i plugin di config.txt vengono saltati.
