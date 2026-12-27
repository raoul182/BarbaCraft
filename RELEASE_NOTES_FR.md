# BarbaCraft 0.5.0-alpha13-dev.22

## Changements

- Le menu Filtrer conserve les cases natives Forever des techniques connues et non apprises. Les choix explicites sont mémorisés dans `BarbaCraftDB` par personnage, métier et onglet; sans préférence, les deux ensembles restent visibles.
- Les recettes non apprises apparaissent en gris avec une ligne de rayure, gardent leur nom natif et laissent les catégories et le tri Blizzard en place. La provenance du panneau natif est la source de référence; si Forever ne renvoie pas de texte, BarbaCraft affiche « Provenance inconnue » dans Feu de camp.
- Ajout d’un onglet Feu de camp. Il ne propose que les métiers pratiqués et les 13 candidats actuellement présents dans le catalogue; chaque candidat est vérifié à l’exécution avec `C_TradeSkillUI.GetRecipeInfo`. L’accès à une recette connue est une action explicite qui ouvre la recette native, sans fabriquer automatiquement.
- L’onglet marchand suit désormais l’ordre « Caisses détournées à remplir », « Caisses scellées à livrer », « Commissions d’artisan à réaliser », « Commissions d’artisan à livrer ». Le stock est réservé une seule fois entre commissions. Les objets uniquement présents dans la banque sont signalés « À récupérer en banque ».
- Ajout des candidats d’enveloppes scellées 262888, 262889 et 262890 à la catégorie de préparation. Elles ne s’ouvrent jamais automatiquement; leur contenu n’est pas deviné.
- La banque mémorisée, les calculs, les fournitures et l’expérience de transmogrification dev.21 sont conservés.

- La collection d’apparences est activée par défaut uniquement sur WoW Forever 1.60.1.71619. Le marqueur se fonde d’abord sur l’apparence : une source individuelle non acquise ne déclenche pas d’alerte si l’apparence est déjà collectionnée. Les commandes `/barbacrafttransmog on` et `off` restent disponibles.
- Les caisses scellées identifiées apparaissent comme déjà remplies et indiquent le nombre possédé; aucune préparation de composants n’est calculée. Les alternatives vérifiées de la caisse « Lingots d’apprenti » sont 20 barres de cuivre, ou 20 d’étain, ou 10 de bronze.
- Ajout de l’Eau de source à la liste blanche des fournitures ordinaires à stock illimité, avec prix de référence variable. La Fiole vide reste admissible.
- L’indexeur déduplique les recettes, vérifie les enregistrements réussis et distingue les recettes apprises des fiches effectivement conservées. Les changements d’onglet ne répètent plus les diagnostics dans le chat.
- Les libellés de la page marchande s’adaptent à leur largeur; le résumé Alt + clic laisse davantage de place à « Banque mémorisée ».
- La banque mémorisée, le tracker isolé et les protections du suivi sont préservés.

## Validation

32 suites Lua et la syntaxe Lua 5.1 passent hors jeu. L’archive contient uniquement les 31 fichiers d’exécution et de ressource requis. Le rendu des lignes barrées, la persistance des filtres, la navigation Feu de camp, la présentation marchande, les calculs en client et l’absence de Lua Taint restent à confirmer en jeu. Cette version n’est pas installée par cette livraison.
