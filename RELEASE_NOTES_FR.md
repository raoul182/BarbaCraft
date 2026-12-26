# BarbaCraft 0.5.0-alpha13-dev.21

## Changements

- La collection d’apparences est activée par défaut uniquement sur WoW Forever 1.60.1.71619. Le marqueur se fonde d’abord sur l’apparence : une source individuelle non acquise ne déclenche pas d’alerte si l’apparence est déjà collectionnée. Les commandes `/barbacrafttransmog on` et `off` restent disponibles.
- Les caisses scellées identifiées apparaissent comme déjà remplies et indiquent le nombre possédé; aucune préparation de composants n’est calculée. Les alternatives vérifiées de la caisse « Lingots d’apprenti » sont 20 barres de cuivre, ou 20 d’étain, ou 10 de bronze.
- Ajout de l’Eau de source à la liste blanche des fournitures ordinaires à stock illimité, avec prix de référence variable. La Fiole vide reste admissible.
- L’indexeur déduplique les recettes, vérifie les enregistrements réussis et distingue les recettes apprises des fiches effectivement conservées. Les changements d’onglet ne répètent plus les diagnostics dans le chat.
- Les libellés de la page marchande s’adaptent à leur largeur; le résumé Alt + clic laisse davantage de place à « Banque mémorisée ».
- La banque mémorisée, le tracker isolé et les protections du suivi sont préservés.

## Validation

Les 29 suites Lua passent sous Lua 5.1. Le rendu dans le client et l’absence de Lua Taint restent à confirmer en jeu. Cette version n’est pas installée par cette livraison.
