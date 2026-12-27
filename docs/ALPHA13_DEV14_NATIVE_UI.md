# BarbaCraft 0.5.0-alpha13-dev.14 — interface native des métiers

## Périmètre

Cette étape harmonise uniquement la page « Réputation des marchands » et les corrections directement associées. Elle conserve les enregistrements, inventaires, calculs de préparations, conditions de livraison, récompenses et infobulles de la dev.13. La fenêtre Alt + clic n'a pas été modifiée; ses améliorations validées restent en feuille de route et sont à tester séparément.

## Version de référence

Le code source consulté correspond au dump Forever du build 1.60.1.71427, le build installé consigné pour le projet. Le dépôt miroir confirme le build et précise que son code d'interface n'a pas changé depuis le 1.60.1.71346. Il s'agit d'une copie à titre de référence; BarbaCraft n'en redistribue aucun fichier.

- [Index du code d'interface Forever 1.60.1.71427](https://github.com/reckhou/WoWBlzCode)
- [XML de la liste des métiers](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.xml)
- [Mixin de la liste native](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua)
- [XML de la page et du panneau de schéma](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsCrafting.xml)
- [XML du panneau de schéma Camelot/Forever](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Camelot/Blizzard_ProfessionsRecipeSchematicForm.xml)
- [XML de la fenêtre de schéma et de ses emplacements](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.xml)
- [XML des composants de recette](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeReagentSlotBase.xml)
- [XML de la barre de métier](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRankBar.xml)

## Éléments réutilisés

- **Cadres et fonds** : les deux panneaux occupent les mêmes frames de la page native qu'en dev.13. Le panneau de liste conserve l'atlas Professions-background-summarylist et le style encastré NineSlice. Le panneau de détail utilise InsetFrameTemplate et l'ornement common-insideframe du SchematicForm Camelot. Le fond illustré additionnel et la plaque de couleur ajoutés par BarbaCraft ont été retirés.
- **Recherche** : SearchBoxTemplate, 20 px de haut, marge gauche de 13 px. Comme cette page n'a pas le filtre des professions, le champ se prolonge jusqu'à la marge droite native de 13 px.
- **Défilement de gauche** : WowScrollBoxList et MinimalScrollBar restent aux mêmes ancrages que RecipeListTemplate (x=8, y=-35; bord inférieur x=-20, y=5).
- **Catégories** : ProfessionsRecipeListCategoryTemplate réutilise le véritable ListHeaderVisualTemplate, son texte, son repli et ses interactions de survol. Le RankBar de catégorie est caché, car les groupes de commissions et de caisses n'ont pas de rang de métier. La méthode native Init(node) n'est pas appelée: elle attend une categoryInfo de Blizzard.
- **Lignes de gauche** : ProfessionsRecipeListRecipeTemplate conserve la hauteur native de 20 px, le texte natif, le compteur à sa position inline et les atlases de sélection et de survol. Les ancres texte/compteur ne sont plus déplacées. La méthode Init(node) n'est pas appelée: elle attend recipeInfo et prépare la sélection/favorisation native.
- **Détail** : ProfessionsOutputButtonTemplate fournit l'icône native circulaire de l'objet. Le titre utilise GameFontHighlightMed2, l'ancrage natif à droite de l'icône (+14, +17) et la largeur restante du panneau plutôt qu'une largeur fixe.
- **Composants** : ProfessionsReagentSlotBaseTemplate est conservé à sa vraie taille de 180 × 50, avec son bouton d'objet, cadre et compteur. La quantité requise est préfixée au nom; les indications de sacs, banque et fournisseur restent sous le nom. Le passage à deux colonnes n'a lieu que si les deux emplacements et leurs marges tiennent réellement.
- **Séparateurs** : Options_HorizontalDivider demeure la ressource native des sections.

## Templates volontairement non instanciés intégralement

- **ProfessionsRecipeListTemplate** : son OnLoad crée une vue arborescente et le mécanisme de sélection qui appelle le catalogue, les filtres et C_TradeSkillUI. Le modèle complet n'est donc pas approprié à deux catégories issues du catalogue BarbaCraft. Ses fonds, gabarits de catégorie, gabarits de ligne, champ de recherche et géométrie des barres sont réutilisés séparément.
- **SchematicFormCraftingTemplate / ProfessionsRecipeSchematicFormTemplate** : son mixin traite les recettes, les réactifs facultatifs, la transaction et les actions de fabrication. Le créer pour une commission ou une caisse pourrait réutiliser ou modifier l'état de fabrication natif. Seuls son cadre visuel et les gabarits statiques OutputButton/ReagentSlotBase sont repris.
- **ProfessionsRankBarTemplate** : le gabarit complet s'abonne à SKILL_LINES_CHANGED/TRIAL_STATUS_UPDATE, lit le métier sélectionné, installe une flèche de changement d'extension et anime un atlas métier. Ces effets n'ont pas de sens pour une réputation. Le cadre de progression de réputation conserve la géométrie, le fond, l'encadrement et le texte de la jauge natifs; sa barre de remplissage reste un StatusBar non-métier.

Ces choix empêchent la page personnalisée de lancer les actions sécurisées de fabrication ni de remplacer l'état d'une recette native. Aucun hook Blizzard, événement de métier ou routine protégée n'a été ajouté pour cette refonte.

## Ajustements de données et de lisibilité

- Le résumé affiche les quantités possédées et les préparations; le détail de livraison n'est plus répété dans le résumé.
- Les données de banque/sacs non vérifiées et les explications de calcul restent dans l'infobulle privée de l'objet.
- Le niveau requis apparaît une seule fois.
- Une caisse scellée affiche « Déjà remplie » en vert, sans composants ni nombre de préparations indéterminé. L'admissibilité de livraison apparaît séparément.
- Les livraisons prêtes ou préparables restent dans la section Livraison. Les récompenses d'objet gardent leurs infobulles natives.
- Les lignes d'objets longues utilisent un retour à la ligne et une hauteur mesurée; elles ne restent plus bloquées à 20 px.
- Les alternatives de remplissage restent séparées par « ou ». Le nombre de colonnes respecte les dimensions des vrais emplacements.

## Tests et limites

Les 24 suites Lua passent sous LuaJIT, avec des assertions nouvelles sur les templates, les marges, les ancrages du titre, la largeur de recherche, les emplacements de 180 px, les alternatives, la suppression des doublons et l'état des caisses scellées.

Ces tests ne rendent pas les frames et ne prouvent pas que le résultat est visuellement indiscernable dans le client. Aucune capture de la dev.14 n'a été prise en jeu et le taint ne peut pas être certifié hors client. Le test visuel comparatif à Cuisine, l'ouverture/fermeture de chaque catégorie et le journal de taint restent nécessaires avant installation.
