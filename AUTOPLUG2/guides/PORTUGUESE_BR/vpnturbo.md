# Vita Turbo VPN v0.1.0

## Para que serve

Faz todo o tráfego do Vita, jogos incluídos, passar pelo seu servidor VPN. Não é uma VPN grátis: é preciso um perfil WireGuard (.conf) do seu roteador, servidor ou serviço de VPN.

## Como usar

1. Instale o plugin com todos os arquivos.
2. Copie o .conf para ux0:data/vita-turbo-vpn/profiles/
3. No AutoPlugin, página VPN, escolha o perfil.
4. Reinicie o Vita.
5. Ligue VPN Enabled em Configurações > Rede > VPN Settings.

## O cadeado

| Cor | Significado |
| --- | --- |
| Branco | VPN ligada |
| Vermelho | Tráfego parado: reconexão ou Lockdown |
| Nenhum | VPN desligada ou em pausa |

## Atenção

Experimental: o autor testou só no firmware 3.60. Fica desligada a cada reinício. Sem jogo ad hoc enquanto está ligada. O .conf contém sua chave privada: não dê a ninguém.

Se o Vita não iniciar, ligue segurando L: os plugins do config.txt são ignorados.
