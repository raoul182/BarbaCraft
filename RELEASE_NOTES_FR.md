# BarbaCraft 0.5.0-alpha13-dev.23

## Correctifs et compléments

- Ajout de cases « connus / non appris » au menu Filtrer Blizzard et mémorisation par personnage et contexte; le reset du constructeur Camelot est contrecarré après la construction de liste sans remplacer les fonctions Blizzard.
- Catalogue du Feu de camp étendu aux 12 métiers, aux rangs documentés, aux postes de cuisine indépendants, au tri décroissant des rangs, à la recherche, aux catégories repliables et au chargement différé des noms d’objets.
- Correction de l’icône latérale du Feu de camp et suppression de l’ajout en double du texte de provenance.
- Les caisses scellées confirmées n’affichent plus d’exigences de remplissage.
- Les catégories marchandes vides sont masquées et leurs titres s’adaptent à leur largeur. Les quatre variantes scellées confirmées sont routées à la livraison; une quantité détenue en banque est signalée comme à récupérer.
- La Ceinture de l’étoile distingue une recette explicitement non apprise d’une réponse de recette indisponible.
- Le mécanisme de création du paquet vérifie toujours la présence du TOC, de ses références et des ressources requises; TOC/Core.lua sont synchronisés sur dev.23.

## Validation

Les 32 suites Lua passent, ainsi que le test obligatoire de structure du paquet, les contrôles de syntaxe Lua 5.1 et `git diff --check`. Les interactions de menu, la persistance après reload, les noms de recettes, la navigation et les dimensions restent à confirmer sur le client Forever 1.60.1.71619. L’absence de Lua Taint n’est pas déclarée avant ce test.
