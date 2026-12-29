# Esplora Risorse (Explorateur de fichiers) 1.0 bêta

## À quoi ça sert

Ouvre les dossiers de la Vita depuis les Paramètres, avec des pages dans le style de Sony. C'est la dernière entrée des Paramètres, **Explorateur de fichiers**.

## Comment l'utiliser

Choisissez *Toutes les mémoires*, ou allez droit à `ux0:data` ou `ur0:tai`. *Afficher les partitions système* ajoute celles de Sony, en lecture seule.

| Touche | Effet |
| --- | --- |
| X | Ouvrir |
| □ | Sélectionner : les appuis suivants sélectionnent aussi |
| △ | Menu : copier, couper, coller, supprimer, renommer, détails, nouveau dossier, trier |
| O | Retour ; avec une sélection, désélectionne |
| L / R | Premier et dernier |

## Ce qu'il ne fait pas

Il ouvre dossiers et textes. Pour images, musique, vidéos, archives et VPK, utilisez l'appli File Manager ou VitaShell. Pas de FTP. Les fichiers des jeux restent chiffrés.

## Attention

Il n'y a pas de corbeille. `ur0:tai`, `ux0:app` et les autres dossiers nécessaires à la console ne peuvent être ni supprimés, ni déplacés, ni renommés ; leur contenu, si, après une question. Rien n'est écrasé : une seconde copie devient *nom (2)*. **Bêta : essayé seulement sur PC, jamais sur une console. Gardez une copie de ce qui compte.** En cas de problème, le rapport est dans `ur0:data/rtexplorer/log.txt`.

## Fichiers

| Fichier | Où |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
