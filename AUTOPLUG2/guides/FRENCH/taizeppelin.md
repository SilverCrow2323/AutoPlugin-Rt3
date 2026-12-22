# Tai Zeppelin v1.1 beta

## À quoi il sert

Un menu qui s'ouvre avant les autres plugins, et un journal de ce qui est chargé à chaque démarrage.

## Utilisation

Maintiens Carré (texte) ou R + Carré (graphique) pendant le démarrage. Le menu permet de démarrer sans plugins, d'ignorer un plugin, de le couper dans config.txt, de choisir quoi monter sur ux0: pour ce démarrage, de lire les journaux, de redémarrer ou d'éteindre.

Si un plugin bloque le démarrage, le menu s'ouvre seul la fois suivante et continue sans ce plugin après 20 secondes. Dans l'appli, les journaux sont dans la page de config.txt.

## Attention

Essayé sur une PS Vita 1000, 3.65 Ensō. Il ne voit que les plugins de config.txt placés après lui, pas ceux de boot_config.txt. L l'ignore aussi. Sur PlayStation TV il n'y a pas de menu : il ignore seulement le plugin qui a arrêté le dernier démarrage.

Si la Vita ne démarre pas, allume-la en maintenant L : les plugins de config.txt sont ignorés.

## Fichiers

| Fichiers | Section |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
