# BarbaCraft 0.5.0-alpha13-dev.22.1

## Correctif d’empaquetage

- Le générateur inclut `BarbaCraft.toc` dans le dossier racine `BarbaCraft`, avec tous les fichiers qu’il référence et les trois ressources nécessaires.
- Un contrôle obligatoire vérifie les versions TOC/Core.lua, les chemins et la présence de chaque entrée du paquet; le manifeste et les empreintes des fichiers sont ensuite validés.
- Aucune fonctionnalité de l’addon n’est modifiée dans cette corrective.

## Validation

32 suites Lua, le test obligatoire de structure du paquet et la syntaxe Lua 5.1 passent hors jeu. L’archive corrective contient 32 fichiers, dont le TOC, 28 fichiers Lua et trois ressources. La validation graphique et l’absence de Lua Taint restent à confirmer en jeu.
