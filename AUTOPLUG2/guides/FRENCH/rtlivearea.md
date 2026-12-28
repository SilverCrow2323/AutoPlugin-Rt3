# RtLiveArea 2.2

## À quoi ça sert

Change tout l'écran d'accueil. Choisis un style ; chacun a ses propres options, dans les Paramètres de la Vita : **Thème et arrière-plan > Home Screen**. Pas besoin de redémarrer.

## Les styles

| Style | Description |
| --- | --- |
| Original | Celui de la Vita, intact |
| Android | Tableaux de bord avec widgets et tiroir d'apps |
| VitaFlix | Rangées d'apps, grande image et description |
| PSVBBN | Chaînes : jeux, films, musique, photos, internet, homebrew, système |
| OSDPS2 | D'après le menu de la PS2 : Browser, puis cartes mémoire et disques par type d'appli |
| Custom LiveArea | Une appli à toi s'ouvre à la place de l'accueil |

## Commandes

| Où | Touches | Effet |
| --- | --- | --- |
| Accueil | SELECT + droite / gauche | Style suivant ou précédent |
| Accueil | SELECT + Bas, ou doigt depuis le bord haut | Panneau rapide |
| Accueil | SELECT + Haut | Actualités (Vita Discover) |
| Android | Carré, ou appui long | Menu : apps, widgets, pages |
| Android | L / R | Change de page |
| VitaFlix | Flèches, X | Choisir et lancer. L et R sautent sept apps |
| PSVBBN | X / Rond | Entrer dans la chaîne, revenir |
| PSVBBN | L / R | Autre chaîne |
| OSDPS2 | X / Rond | Entrer et revenir |
| Custom LiveArea | L, maintenu en revenant | L'accueil de la Vita revient |
| En jeu | Maintenir PS, puis SELECT | Panneau rapide |
| Menu rapide | Toucher Style ou Panel | À gauche de la liste |
| Panneau | Sticks | Gauche luminosité, droit volume |
| Panneau | Carré sur une app | En mettre une autre |

## Animation et son de démarrage

Android, VitaFlix, PSVBBN et OSDPS2 ont les leurs, une seule fois après le démarrage. Une touche les arrête. À couper dans *Start, Panel and Buttons*.

## Descriptions et actualités

Dans les Paramètres de la Vita : **Thème et arrière-plan > Home Screen > Downloads**. *Automatic* : AutoPlugin Rt récupère les actualités et les descriptions en arrière-plan quand il est ouvert. *Now* : l'interrupteur ouvre AutoPlugin Rt, qui les télécharge aussitôt. Même sans iTLS-Enso.

Dans les Paramètres de la Vita : Thème et arrière-plan > Home Screen > Vita Discover. Les 14 sources sont toujours là ; en dessous, six places pour les tiennes. Saisis l'adresse d'un flux RSS ou Atom. Pour en retirer une, efface le texte.

## 2.2

- Les icônes des applications sont dessinées autrement, comme dans les autres plugins d'accueil, et Préférences dit combien sont prêtes.
- Dans les Paramètres de la Vita, les options sont en sections, chacune avec son icône : Change Layout, LiveArea Widgets, Quick Panel, System Applications, Vita Discover, Preferences. Dans Preferences, chaque partie s'active ou se coupe.
- Widgets sur l'accueil de la Vita : horloge, jour, batterie ou espace libre, un par coin.
- Le Quick Panel suit le doigt : fais-le glisser du bord haut, et vers le haut pour le fermer. En maintenant PS, il y a aussi trois interrupteurs : layouts, widgets, applis cachées.
- Les applis cachées ne laissent pas de trou : les autres bulles se rapprochent. Pas besoin de dossiers.

Fait et testé sur PS Vita 1000 (OLED), 3.65 Ensō. Encore en développement : les nouveautés doivent encore être essayées sur la console. Si la Vita ne démarre pas, allume-la en maintenant L.

## Attention

Firmware 3.65 uniquement. Avec Android, VitaFlix et PSVBBN, Engram se met en pause sur l'accueil. Après deux démarrages inachevés le plugin se désactive. Si la Vita ne démarre pas, maintiens **L** à l'allumage.

Depuis la 2.0, les styles ont leur propre page (bêta, pas encore confirmée sur console). Pour les dossiers, et pour déplacer ou supprimer des applis, choisissez *Original*.
