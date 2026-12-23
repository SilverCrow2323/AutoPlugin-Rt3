# Vita Turbo VPN v0.1.0

## À quoi ça sert

Fait passer tout le trafic de la Vita, jeux compris, par ton serveur VPN. Ce n'est pas un VPN gratuit : il faut un profil WireGuard (.conf) de ton routeur, de ton serveur ou d'un service VPN.

## Utilisation

1. Installe le plugin avec tous ses fichiers.
2. Copie le .conf dans ux0:data/vita-turbo-vpn/profiles/
3. Dans AutoPlugin, page VPN, choisis le profil.
4. Redémarre la Vita.
5. Active VPN Enabled dans Paramètres > Réseau > VPN Settings.

## Le cadenas

| Couleur | Signification |
| --- | --- |
| Blanc | VPN actif |
| Rouge | Trafic bloqué : reconnexion ou Lockdown |
| Aucun | VPN éteint ou en pause |

## Attention

Expérimental : essayé par son auteur seulement sur le firmware 3.60. Éteint après chaque redémarrage. Pas de jeu ad hoc quand il est actif. Le .conf contient ta clé privée : ne le donne à personne.

Si la Vita ne démarre pas, allume-la en maintenant L : les plugins de config.txt sont ignorés.
