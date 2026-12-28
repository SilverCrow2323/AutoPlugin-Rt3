# SettingsDeploy 1.1

## À quoi ça sert

Met le menu de VitaDeploy (de SKGleba) dans les Paramètres de la Vita, en dernière entrée : **VitaDeploy**.

## Utilisation

- **Install HENkaku** ouvre le navigateur sur jailbreak.psp2.dev
- **File Manager**, **Install a Different OS**, **App Downloader** : VitaDeploy s'ouvre et fait le travail
- **Miscellaneous** : SD2Vita sur grw0:, formatage, carte mémoire interne, batterie, limite de volume, mode démo

## 1.1

- Les entrées disaient que VitaDeploy manquait même installé : les Paramètres ne peuvent pas regarder dans le dossier d'une appli. C'est maintenant le noyau qui regarde.
- Les parties noyau de VitaDeploy, de SKGleba, viennent avec le plugin : SD2Vita sur grw0:, batterie, limite de volume et formatage marchent sans l'appli. Autre firmware, App Downloader et carte interne l'ouvrent encore.
- File Manager ouvre VitaShell. Si quelque chose échoue, le message donne le numéro de la console.

Fait et testé sur PS Vita 1000 (OLED), 3.65 Ensō. Encore en développement : les nouveautés doivent encore être essayées sur la console. Si la Vita ne démarre pas, allume-la en maintenant L.

## Attention

Les parties noyau de VitaDeploy, de SKGleba, viennent avec le plugin : SD2Vita sur grw0:, batterie, limite de volume et formatage marchent sans l'appli. Autre firmware, App Downloader et carte interne l'ouvrent encore. Celles marquées **!** peuvent effacer une mémoire ou changer le firmware : elles ne marchent qu'après avoir activé *I Know What I Am Doing*. Testé et fonctionnel sur PS Vita 1000 (OLED), 3.65 Ensō. Si l'entrée n'apparaît pas : vérifiez les deux lignes dans config.txt et redémarrez la Vita.

## Fichiers

| Fichier | Section |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
