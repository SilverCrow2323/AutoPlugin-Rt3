# ARK-4's ef2uma plugin

> Cette explication est de SPDW Factory, pas de l'auteur : le README d'origine est introuvable.

## À quoi ça sert

Activation de l'ef0 (mémoire interne) de la PSP Go et redirection vers uma0:pspemu/ de la PS Vita, tout en laissant intact le mappage d'origine de ms0 vers ux0:pspemu/, permettant ainsi l'accès simultané aux deux périphériques.

## Comment l'utiliser

- Il ne vaut que pour l'app concernée, déjà choisie par AutoPlugin

## Attention

Si la Vita ne démarre pas, allume-la en maintenant L : les plugins de config.txt sont ignorés.

## Fichiers

| Fichier | Section |
| --- | --- |
| ur0:tai/ef2uma.suprx | *NPUZ01234 |
| ur0:tai/ef2uma.suprx | *SCPS10084 |
