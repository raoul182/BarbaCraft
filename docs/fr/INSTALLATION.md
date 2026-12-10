# Installation — français

## Prérequis

- World of Warcraft Forever, client 1.60.1.71346 (interface 16001).
- Aucune bibliothèque externe.

## Installation manuelle

1. Fermez le jeu.
2. Décompressez l'archive de la version : elle contient le dossier `BarbaCraft` à sa racine.
3. Copiez ce dossier dans le répertoire `Interface/AddOns` de votre client Forever.
4. Vérifiez que `Interface/AddOns/BarbaCraft/BarbaCraft.toc` existe et qu'il n'y a pas de dossier `BarbaCraft/BarbaCraft/` supplémentaire.
5. Relancez le jeu. Si le client était déjà ouvert, utilisez `/reload`.
6. Dans la liste des addons, vérifiez que BarbaCraft est activé.

## Données de personnage

WoW gère les données de BarbaCraft dans ses fichiers SavedVariables. Ces données restent locales au client et ne sont pas incluses dans l'archive. Pour déplacer ou sauvegarder ces données, fermez d'abord le jeu et utilisez les procédures de sauvegarde habituelles de votre installation.

## Dépannage

- Vérifiez le chemin et le nom du dossier `BarbaCraft`.
- Vérifiez que les addons sont activés et que la version du client est bien celle ciblée.
- Supprimez tout ancien dossier BarbaCraft en doublon uniquement après en avoir fait une sauvegarde.
- Pour signaler une anomalie, indiquez la version du client, la version de l'addon et les étapes de reproduction. N'incluez pas vos SavedVariables ni de données de compte.
