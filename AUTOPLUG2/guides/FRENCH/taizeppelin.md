# Tai Zeppelin 2.0

## À quoi il sert

Un menu qui s'ouvre avant les autres plugins, et un journal de ce qui est chargé à chaque démarrage.

## Utilisation

Maintiens Carré (graphique) ou R + Carré (texte) pendant le démarrage de la Vita pour l'ouvrir. Le menu permet de démarrer sans plugins, d'ignorer un plugin, de le couper dans config.txt, de choisir quoi monter sur ux0: pour ce démarrage, de lire les journaux, de redémarrer ou d'éteindre.

Si un plugin bloque le démarrage, le menu s'ouvre seul la fois suivante et continue sans ce plugin après 20 secondes. Dans l'appli, les journaux sont dans la page de config.txt.

## 2.0

- Au démarrage, maintiens Carré pour le menu graphique ou R + Carré pour le menu texte. Dans Options, ou dans AutoPlugin, choisis d'autres touches ou coupe l'un des deux.
- Gestionnaire de fichiers avant les plugins : copier, déplacer, renommer, supprimer, nouveau dossier, lire un texte. Gauche et droite sautent une page.
- Mémoire et SD fait ce que faisait EmergencyMount : les mémoires en clé USB sur le PC. Il contrôle aussi la SD que la Vita veut formater et peut la garder comme ux0: à chaque démarrage.
- Le rapport de chaque démarrage, TAI ZEPPELIN FRONTBERICHT, donne date et heure, un numéro, l'heure à la seconde et le chemin de chaque plugin, et la raison sous ceux qui ont échoué.
- Il cherche les plugins qui ne devraient pas aller ensemble. henkaku ne peut plus être coupé par erreur.

Fait et testé sur PS Vita 1000 (OLED), 3.65 Ensō. Encore en développement : les nouveautés doivent encore être essayées sur la console. Si la Vita ne démarre pas, allume-la en maintenant L.

## Attention

Essayé sur une PS Vita 1000, 3.65 Ensō. Il ne voit que les plugins de config.txt placés après lui, pas ceux de boot_config.txt. L l'ignore aussi. Sur PlayStation TV il n'y a pas de menu : il ignore seulement le plugin qui a arrêté le dernier démarrage.

Si la Vita ne démarre pas, allume-la en maintenant L : les plugins de config.txt sont ignorés.

## Fichiers

| Fichiers | Section |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
