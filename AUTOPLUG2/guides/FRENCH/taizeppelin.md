# Tai Zeppelin 3.0

## À quoi il sert

Un menu qui s'ouvre avant les autres plugins, et un journal de ce qui est chargé à chaque démarrage.

## Utilisation

Maintiens Carré (graphique) ou R + Carré (texte) pendant le démarrage de la Vita pour l'ouvrir. Le menu permet de démarrer sans plugins, d'ignorer un plugin, de le couper dans config.txt, de choisir quoi monter sur ux0: pour ce démarrage, de lire les journaux, de redémarrer ou d'éteindre.

Si un plugin bloque le démarrage, le menu s'ouvre seul la fois suivante et continue sans ce plugin après 20 secondes. Dans l'appli, les journaux sont dans la page de config.txt.

## 3.0

- Le menu a des sections : Démarrage, Diagnostic, Plugins, config.txt et boot_config.txt, Fichiers, Mémoire et SD, Options.
- Pour chaque problème il dit ce qui ne va pas, pourquoi et ce que fait la réparation : fichier absent, plugin nécessaire coupé, mauvais ordre, conflit, autre firmware, plugin nouveau depuis le dernier bon démarrage.
- Il sait ce que sait AutoPlugin : noms, descriptions, conflits avec leur raison, ordre. AutoPlugin l'écrit à chaque ouverture.
- Il s'ouvre seul après un démarrage arrêté par un plugin, figé, inachevé deux fois ou avec de nouvelles erreurs.
- Sans réponse il répare config.txt là où c'est sûr, et un plugin qui a arrêté deux démarrages est coupé. Toujours avec une copie. À désactiver dans Options.
- Triangle sur un plugin le déplace avec haut et bas. Pareil dans AutoPlugin, dans la gestion des plugins.
- Carré ouvre config.txt, Triangle boot_config.txt, modifiables ligne par ligne. Dans boot_config.txt les lignes du système sont verrouillées.
- Après chaque bon démarrage une copie de config.txt est gardée : une ligne la remet, une autre annule la dernière modification.
- Trouver le plugin fautif : la moitié des plugins à chaque démarrage, jusqu'à son nom.
- Gestionnaire de fichiers avant les plugins : copier, déplacer, renommer, supprimer, nouveau dossier, lire un texte. Gauche et droite sautent une page.
- Mémoire et SD fait ce que faisait EmergencyMount : les mémoires en clé USB sur le PC. Il contrôle aussi la SD que la Vita veut formater et peut la garder comme ux0: à chaque démarrage.

Fait et testé sur PS Vita 1000 (OLED), 3.65 Enso. Encore en développement : les nouveautés doivent encore être essayées sur la console. Si la Vita ne démarre pas, allume-la en maintenant L.

## Attention

Essayé sur une PS Vita 1000, 3.65 Enso. Il ne voit que les plugins de config.txt placés après lui, pas ceux de boot_config.txt. L l'ignore aussi. Sur PlayStation TV il n'y a pas de menu : il ignore seulement le plugin qui a arrêté le dernier démarrage.

Si la Vita ne démarre pas, allume-la en maintenant L : les plugins de config.txt sont ignorés.

## Fichiers

| Fichiers | Section |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
