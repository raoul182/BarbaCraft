# Analyse de l’utilité des composants

## Architecture alpha13-dev.1

`ComponentUtilityScanner.lua` lance un relevé uniquement à l’ouverture d’une profession. Il traite au plus 32 recettes par passage différé, lit la liste de recettes du client, les informations de recette et les schémas de composants. Un relevé n’est enregistré comme complet que si chaque entrée retournée est exploitable. Le cache est lié au numéro de build et reste dans `BarbaCraftDB.componentUtility`; aucune donnée personnelle ne part vers un service externe.

`ComponentUtility.lua` construit une seule fois par session l’index inverse des composants et les dépendances de fabrication. Il distingue les métiers informatifs des métiers pratiqués dans l’évaluation de la progression. Les relations positives des catalogues de quêtes, commissions et caisses sont conservées; les manques de ces sources ne créent pas un état « sans utilité ».

`ComponentUtilityPresentation.lua` ajoute une ligne d’icônes natives à GameTooltip et ItemRefTooltip sans changer leurs lignes existantes. L’état d’item évite les doublons lors des rafraîchissements. La fenêtre détaillée peut rester ouverte, affiche jusqu’à trois recettes par métier avec défilement local et propose un défilement général.

## Décision de revente

Trois états sont utilisés :

- `useful` : une relation pertinente est identifiée.
- `no_remaining_use_identified` : toutes les couvertures nécessaires sont déclarées complètes et aucune relation personnelle n’est restante.
- `indeterminate` : le cas courant, notamment si une source manque, est périmée ou partielle.

Seul `no_remaining_use_identified` peut autoriser l’icône de revente. En alpha13-dev.1, les couvertures d’apparences, de besoins personnels de quêtes, d’achats de commissions/caisses, d’accès à l’hôtel des ventes et d’inventaire complet des recettes ne sont pas certifiées. `canRecommendAuction` reste donc faux par défaut.

## Sources et limites

- Les associations d’objectifs de quête alpha12 proviennent du snapshot EG Link Efficient Games `1.60.1.71346`, sous CC BY 4.0. Leur attribution est conservée dans `docs/ALPHA12_DATA_SOURCES.md`.
- Le catalogue des commissions et caisses est réutilisé sans réactiver le collecteur automatique.
- Les réactifs appris/non appris sont interrogés depuis le client Forever au runtime. Aucun dump d’un site tiers n’est copié dans la distribution.
- Les seuils orange/jaune/vert/gris sont seulement affichés lorsqu’une source les donne explicitement. Les couleurs de difficulté seule ne sont pas transformées en nombres.
- Un snapshot de quêtes peut contenir des associations confirmées, mais son absence d’une relation ne prouve pas qu’aucune quête ne l’utilise.
- L’API du client observée pour les professions ne fournit pas nécessairement les quatre seuils et le niveau d’apprentissage pour chaque recette. Les lacunes restent marquées comme inconnues.
- Le client doit être ouvert au moins une fois sur chaque métier pour alimenter son index local. Cette collecte ne parcourt pas le site Wowhead et n’extrait aucune donnée de celui-ci.

## Validation en jeu nécessaire

Confirmer sur Forever `1.60.1.71346` que `GetAllRecipeIDs` comprend les recettes non apprises et n’est pas restreint par les filtres visuels; vérifier les champs de schéma pour les alternatives; tester l’actualisation après progression et apprentissage; examiner la capture de clic Alt dans les sacs et fenêtres contextuelles; vérifier les infobulles et la surveillance du taint. Jusqu’à cette validation, les analyses de vente restent expérimentales et désactivées.
