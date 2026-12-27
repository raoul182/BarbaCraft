# BarbaCraft alpha13 dev.22 — décisions et limites

## Référence Forever

Le miroir de code Blizzard Forever examiné est `Gethe/wow-ui-source`, branche `forever`, commit `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`; sa métadonnée de branche identifie Forever 1.60.1 (71619), interface 16001. Sources utiles :

- [`Blizzard_Professions.lua`](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_Professions.lua)
- [`Blizzard_ProfessionsRecipeList.lua`](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua)
- [`Blizzard_ProfessionsRecipeSchematicForm.lua`](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua)
- Index d’API Forever 1.60.1.71619 : [`C_TradeSkillUI`](https://wowaddons.gg/forever-api/C_TradeSkillUI.md)

`Professions.InitLearnedFilters` ajoute déjà `PROFESSION_RECIPES_SHOW_LEARNED` et `PROFESSION_RECIPES_SHOW_UNLEARNED` au menu natif. `GenerateCraftingDataProvider` construit des arbres de catégories distincts pour les recettes apprises et non apprises. Le tri est natif : ordre de catégorie puis difficulté, niveau maximal trivial décroissant, niveau d’objet décroissant et nom. BarbaCraft ne recrée pas ce menu, n’en remplace pas le fournisseur arborescent et n’ajoute pas de filtre concurrent.

L’API documente `GetShowLearned`, `SetShowLearned`, `GetShowUnlearned`, `SetShowUnlearned`, `GetRecipeInfo` et `GetRecipeSourceText`. Le code natif du panneau appelle `GetRecipeSourceText(recipeID)` seulement quand la technique est non apprise, puis présente ce texte dans le bouton de provenance natif. Le miroir confirme `recipeInfo.learned` comme booléen, et le modèle de ligne Blizzard passe déjà les techniques non apprises à `DISABLED_FONT_COLOR`.

## Mémorisation et lignes non apprises

`ProfessionFilters.lua` observe après coup les deux setters natifs avec `hooksecurefunc`. Le stockage se trouve dans une nouvelle sous-table `BarbaCraftDB.professionFilterPreferences`; il ne réécrit pas les anciens relevés de banque ni les autres clés. La clé associe l’ID de profession, l’ID de skill-line et l’ID numérique de l’onglet natif. Sans entrée sauvegardée, BarbaCraft ne force aucune valeur et le défaut de la variante mainline Forever garde les deux ensembles visibles. Une réinitialisation native enregistre le nouvel état observé.

La ligne barrée est une texture fine créée et réutilisée sur la ligne de recette après le rendu natif. `row.learned == false` est le seul état barré; `nil` ou une valeur manquante reste indéterminée. La sélection, le nom natif et les actions de fabrication ne sont pas remplacés. Forever garde la responsabilité de désactiver son bouton de fabrication pour une technique non apprise. La manipulation visuelle de lignes natives et le taint doivent encore être testés sur le client.

## Onglet Feu de camp

La source numérique locale des recettes est encore le snapshot Forever 1.60.1.71346 (LibProfessionDB 1.10.2), donc elle ne prouve pas seule la présence d’un candidat dans 71619. La page affiche seulement un candidat si `C_TradeSkillUI.GetRecipeInfo(recipeID)` renvoie effectivement une fiche au client courant et si la liste des skill-lines du personnage contient le métier avec un niveau positif. Un état `learned` absent reste indéterminé. La provenance d’une recette non apprise utilise `C_TradeSkillUI.GetRecipeSourceText`; absence de réponse donne « Provenance inconnue ».

Les 13 candidats présents actuellement couvrent neuf métiers : alchimie, forge, enchantement, ingénierie, herboristerie, travail du cuir, minage, couture et cuisine. Secourisme, dépeçage et pêche n’ont pas encore de relation recette/objet confirmée dans ce catalogue. Les relations d’amélioration ne sont ordonnées que pour la paire machine à coudre / râtelier de tannage, conformément à l’exemple explicite du brief; les autres candidats d’un même métier restent dans un ordre déterministe d’identifiant sans prétendre former une chaîne d’évolution. Les tentes, robots, hutte, fermenter, puits de mana, luth et autres équipements listés à étudier restent à recenser.

Le bouton « Ouvrir dans le métier » appelle `C_TradeSkillUI.OpenRecipe` uniquement après un clic explicite du joueur, et uniquement lorsque le client signale la technique connue. Il ne déclenche pas de fabrication. Les données de composants et les compteurs réutilisent les fonctions existantes de BarbaCraft; une donnée absente reste inconnue.

## Catégories marchandes

Les caisses scellées identifiées gardent l’état « déjà remplie » indépendamment de l’éligibilité de livraison. Les caisses restantes ne sont pas déclarées scellées par simple appartenance à une plage d’IDs. Les commissions passent dans « à livrer » uniquement si les restrictions sont vérifiées, si le calcul actuel dit immédiat et si une quantité est disponible. La fonction d’allocation réserve le stock une seule fois par objet demandé; une quantité issue uniquement d’une banque mémorisée est marquée « À récupérer en banque ».

Les enveloppes 262888/262889/262890 sont gardées en candidates, sur la base de l’identité fournie dans le brief dev.22, non recoupée dans le snapshot local. Leur existence visible dépend d’un objet effectivement détecté dans les sacs/la banque. Elles sont présentées dans la catégorie de préparation avec une seule instruction d’ouverture manuelle; aucun contenu, destinataire ou composant n’est inventé.

## Tests et validation en jeu

32 suites Lua passent avec Lua 5.1. Les tests couvrent les préférences apprises/non apprises, les états inconnus, les filtres Feu de camp, l’ordre explicitement confirmé, les quatre groupes marchands, la déduplication d’un stock partagé et les candidats d’enveloppes.

Restent à vérifier dans le client Forever : libellés natifs français exacts, sauvegarde/restauration après changement de profession/onglet/rechargement, couverture des métiers pratiqués, dimensions et tri dans l’onglet Feu de camp, accès à `OpenRecipe`, mises à jour d’inventaire et de banque, listes de commissions partagées, transmogrification héritée et absence de Lua Taint. La version est une préversion de développement.
