# Vita Turbo VPN v0.1.0

## What it is for

It sends all the traffic of the Vita, games too, through a VPN server of yours. It is not a free VPN: you need a WireGuard profile (.conf) from your router, your server or a VPN service.

## How to use it

1. Install the plugin with all its files.
2. Copy the .conf to ux0:data/vita-turbo-vpn/profiles/
3. In AutoPlugin: Rt:Vita Toolset > VPN, choose the profile.
4. Restart the Vita.
5. Turn on VPN Enabled in Settings > Network > VPN Settings.

## The padlock

| Colour | Meaning |
| --- | --- |
| White | VPN on |
| Red | Traffic held: the VPN is reconnecting, or Lockdown is on |
| None | VPN off or paused |

## Careful

Experimental: its author tried it on firmware 3.60 only. It is off after every restart. No ad hoc play while it is on. If the network no longer works: Rt:Vita Toolset > VPN > The network no longer works. The .conf holds your private key: give it to nobody.

If the Vita does not start, turn it on holding L: the plugins in config.txt are skipped.
