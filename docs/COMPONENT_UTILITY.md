# Analyse de l’utilité des composants

## Architecture alpha13-dev.3

`ComponentUtilityScanner.lua` lance un relevé uniquement à l’ouverture d’une profession. Il traite au plus 32 recettes par passage différé, lit la liste de recettes du client, les informations de recette et les schémas de composants. Un relevé n’est enregistré comme complet que si chaque entrée retournée est exploitable. Le cache est lié au numéro de build et reste dans `BarbaCraftDB.componentUtility`; aucune donnée personnelle ne part vers un service externe.

`ComponentUtility.lua` construit une seule fois par session l’index inverse des composants et les dépendances de fabrication. Il fusionne les recettes positives de `Data/RecipeCatalog.lua` avec le scan local propre au build du client. L’export statique couvre 2 242 recettes dans 12 métiers (DBC 1.60.1.71346); le client installé est 1.60.1.71427. Les entrées statiques aident à trouver des recettes, mais un build antérieur ne certifie pas l’exhaustivité. Les relations positives des catalogues de quêtes, commissions et caisses sont conservées; les manques de ces sources ne créent pas un état « sans utilité ».

`ComponentUtilityPresentation.lua` ajoute une ligne d’icônes natives avec `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item)`, sans changer les lignes natives. Le hook `OnHide` ne sert qu’à réinitialiser la déduplication et son marqueur est posé après le retour de succès de `HookScript`. La fenêtre de détail reste unique et réutilise ses fenêtres, lignes et libellés entre sélections. Les réponses asynchrones d’objets sont limitées à la sélection active. Les noms et icônes viennent du client; les seuils absents restent inconnus.

Le scanner utilise `SKILL_LINES_CHANGED` pour les changements de compétence et `NEW_RECIPE_LEARNED` pour l’apprentissage des recettes; `PLAYER_SKILL_UPDATE` n’est pas pris en charge par Forever. `GLOBAL_MOUSE_UP` reste l’observateur Alt + clic gauche, sans annuler le clic natif; Alt + Maj + clic gauche est laissé au raccourci natif.

## Décision de revente

Trois états sont utilisés :

- `useful` : une relation pertinente est identifiée.
- `no_remaining_use_identified` : toutes les couvertures nécessaires sont déclarées complètes et aucune relation personnelle n’est restante.
- `indeterminate` : le cas courant, notamment si une source manque, est périmée ou partielle.

Seul `no_remaining_use_identified` peut autoriser l’icône de revente. En alpha13-dev.3, les couvertures d’apparences, de besoins personnels de quêtes, d’achats de commissions/caisses, d’accès à l’hôtel des ventes et d’inventaire complet des recettes ne sont pas certifiées. `canRecommendAuction` reste donc faux par défaut.

## Sources et limites

- Les associations d’objectifs de quête alpha12 proviennent du snapshot EG Link Efficient Games `1.60.1.71346`, sous CC BY 4.0. Leur attribution est conservée dans `docs/ALPHA12_DATA_SOURCES.md`.
- Le runtime conserve désormais les identifiants de quête et quantités positives vérifiées pour les objectifs directs classiques; le titre et le niveau sont demandés aux API du client. Les relations partielles n’inventent ni quantité ni nom absent.
- Le catalogue positif des recettes est issu de LibProfessionDB 1.10.2, licence MIT; son attribution est livrée dans `Data/LIBPROFESSIONDB-LICENSE.txt`.
- Le catalogue des commissions et caisses est réutilisé sans réactiver le collecteur automatique.
- Les réactifs appris/non appris sont interrogés depuis le client Forever au runtime. Aucun dump d’un site tiers n’est copié dans la distribution.
- Les seuils orange/jaune/vert/gris sont seulement affichés lorsqu’une source les donne explicitement. Les couleurs de difficulté seule ne sont pas transformées en nombres.
- Un snapshot de quêtes peut contenir des associations confirmées, mais son absence d’une relation ne prouve pas qu’aucune quête ne l’utilise.
- L’API du client observée pour les professions ne fournit pas nécessairement les quatre seuils et le niveau d’apprentissage pour chaque recette. Les lacunes restent marquées comme inconnues.
- Le client doit être ouvert au moins une fois sur chaque métier pour alimenter son index local. Cette collecte ne parcourt pas le site Wowhead et n’extrait aucune donnée de celui-ci.
- Le build installé au début du correctif est `1.60.1.71427` selon `.build.info`. Le dump du code Blizzard Forever consultable le plus récent est `1.60.1.71346`; il documente les API utilisées, mais n’est pas un export exact de 71427. Les deux erreurs signalées en jeu confirment les incompatibilités effectives sur 71427.

## Validation en jeu nécessaire

Après installation de dev.3, refaire les scénarios d’infobulle, d’apprentissage et de progression sur le build 71427; examiner Alt + clic dans les sacs et fenêtres contextuelles; vérifier la surveillance du taint. Jusqu’à cette validation, les analyses de vente restent expérimentales et désactivées.
