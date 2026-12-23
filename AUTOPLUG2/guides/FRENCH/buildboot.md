# Build Boot 1.0

## À quoi ça sert

Maintiens **X** pendant le démarrage. Un menu demande sur quoi démarrer ; seules les mémoires présentes sont listées.

| Menu | |
| --- | --- |
| SD2Vita | SD2Vita devient ux0:, la carte Sony uma0: |
| Carte mémoire Sony | La carte devient ux0:, SD2Vita uma0: |
| Mémoire interne | La mémoire interne devient ux0: |
| Recovery | PS Vita Recovery Menu s'il est installé, sinon comment ouvrir celui de Sony |
| Zeppelin | Ouvre Tai Zeppelin 1.2 |
| Redémarrer, Éteindre |  |

## Utilisation

**X** pour ce démarrage seulement, **Carré** désormais, **Rond** démarrage normal. Sans réponse, il continue après 30 secondes.

## Attention

Il ne monte rien lui-même : il écrit les réglages de StorageMgr, qui doit venir après lui dans config.txt, ou de YAMT (un redémarrage de plus). Les bulles des applis de l'autre mémoire ne s'ouvrent pas. Pas de menu sur PlayStation TV. Pas encore essayé sur console : garde une copie de config.txt, et maintiens **L** si la Vita ne démarre pas.

## Fichiers

| Fichier | Section |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
