# BarbaCraft 0.5.0-alpha13-dev.18 — diagnostic et corrections

## Point de restauration

La base est la dev.17 publiée, commit `8a928a25ee5259093af7e009c0ca7fee9b8af7a4`. Le ZIP local vérifié est `dist/BarbaCraft_dev17_restore_before_dev18_20261221_195345_297.zip`, SHA-256 `9847BB86A23EF291525508D0F9C24DB5F162EDFDBBB397C369E90274CA635720`.

## Cause du chevauchement

La page BarbaCraft était placée à `native:GetFrameLevel() + 4`, son panneau gauche était attaché à la liste native et son panneau droit suivait `native.SchematicForm` par `SetAllPoints`. Dans Forever, le mode compact masque `RecipeList`, place `SchematicForm` au coin supérieur gauche et règle sa largeur à 395 px. La page personnalisée gardait en même temps sa liste de 274 px : son panneau droit repartait donc de la gauche et se superposait à la liste. Le niveau de cadre supérieur pouvait également dessiner par-dessus les onglets latéraux.

Le panneau droit conservait le fond générique d'`InsetFrameTemplate`, tandis que le template natif du schematic masque ses fonds `Background` et `MinimalBackground`. Cette différence produisait le fond noir marbré. L'explication antérieure attribuant le défaut à la taille de l'atlas seule était insuffisante; le test en jeu de la dev.17 l'avait déjà invalidée.

La correction ancre les deux panneaux à la page et au bord du schematic natif. En mode développé, elle conserve la largeur de la liste de 274 px et la marge native à droite du schematic. En mode compact, elle réduit la liste à environ 40 % de la zone disponible et positionne le panneau droit après celle-ci, à l'intérieur de la page. Les bas des deux panneaux sont alignés. Leur niveau suit celui des cadres natifs. Les fonds génériques sont masqués; l'ornement natif `common-insideframe` couvre le panneau droit. Aucun clipping n'est utilisé et le cadre principal n'est pas agrandi.

Le template natif `SchematicFormCraftingTemplate` fixe un formulaire de 493 × 484 px; le `RecipeList` natif mesure 274 px. Son template de liste utilise une zone de défilement ancrée à 8 px à gauche, 35 px sous le haut et 20 px avant le bord droit. BarbaCraft réutilise le fond, les templates de lignes et ces espacements, sans instancier le mixin des transactions ou de fabrication.

## Cause des progressions indéterminées

Le SavedVariables du personnage a été lu sans modification. Il contient un scan complet du Travail du cuir, build `1.60.1.71542`, niveau `181/225` et 594 recettes. Pour plusieurs recettes rapportées, le scan conserve `learned=true`, `relativeDifficulty="gray"`, `canSkillUp=true` et un `maxTrivialLevel` inférieur à 181. L'ancien code traitait le booléen comme une contradiction et remplaçait la difficulté grise par « unknown ». La difficulté native reste la propriété par recette et est maintenant prioritaire; le booléen seul ne la remplace pas.

Le catalogue statique reste issu du build `1.60.1.71346`, donc ses seuils ne sont pas utilisés pour affirmer des plages exactes en `71542`. Le scan courant fournit le seuil gris, mais pas tous les seuils orange, jaune et vert. Les messages courts de difficulté restent disponibles; les plages complètes restent absentes lorsqu'elles ne sont pas vérifiées. Aucune valeur n'est transposée d'un build différent.

La recette `1263031` produit le Râtelier de tannage `279941` et consomme cinq Cuirs moyens. Elle figure dans le catalogue comme usage direct du Travail du cuir.

## Identifiants de métiers

Les skill-lines Forever sont corrigées dans les formulations françaises : `185` Cuisine, `186` Minage. La Cuisine ne peut plus être décrite comme du minage; les formulations emploient des minuscules naturelles dans les phrases.

## Complément : caisses, commission, reflow et Barre de cuivre

- Les entrées scellées distinctes de la build 1.60.1.71542 sont `248775` (Caisse d'apprenti scellée) et `248777` (Caisse d'expert scellée). `248776` reste classée comme caisse scellée distincte (compagnon/journeyman). L'état rempli et la consigne générique de remise sont confirmés; l'interface montre « Déjà remplie » et le représentant commercial de la faction. Les composants, préparations, conditions de livraison et récompenses non vérifiés ne sont pas ajoutés.
- Pour la commission `264096`, l'objet demandé est `8210` (Épaulières en cuir sauvage), recette `10529`. Quand les sacs et la banque sont des instantanés vérifiés, mais que l'objet n'est pas directement en stock et que cette recette n'a pas été observée comme apprise dans le client, le calcul ne peut pas prouver une préparation. C'est une lacune de connaissance de recette, pas une banque non vérifiée. Le résultat reste indéterminé; l'interface en nomme maintenant la cause. Après observation d'une recette apprise et d'un stock suffisant, le test donne une préparation. Les données de seuils de la recette venant du build 71346 ne suffisent pas à certifier son apprentissage ou son seuil dans le build 71542.
- Le panneau est recalculé aux changements de taille du cadre, de la page, de la liste native et à l'affichage/masquage du schematic. Les tests répètent le passage entre 942 px et 404 px et vérifient les limites et ancrages. La banque ne change pas la géométrie native du cadre; son ouverture et sa fermeture actualisent les données, pas les ancrages. Le caractère intermittent du rendu devra toujours être contrôlé en jeu.
- La Barre de cuivre reste recette `2657`, sortie `2840`, minerai `2770`. Ses seuils orange/jaune/vert/gris présents dans le catalogue proviennent du build 71346. Ils sont retirés au build 71542, comme les autres seuils statiques d'un build différent. Le niveau de difficulté fourni par un scan live du build courant reste utilisable; si la recette n'est pas observée ou si le scan n'en fournit pas, la progression demeure indéterminée au lieu de reprendre silencieusement les anciens seuils.
- Les tests existants couvrent aussi les stocks sac+banque (3 fabrications depuis 2 cuirs en sacs + 14 en banque pour 5 par fabrication), les copies en banque conservées après fermeture, et l'accès Alt+clic depuis la banque. Ils restent passés.

Références des objets scellés dans le relevé Forever 1.60.1.71542 : [Caisse d'apprenti 248775](https://foreverchanges.pro/item/248775/sealed-apprentice-crate), [Caisse d'expert 248777](https://foreverchanges.pro/item/248777/sealed-expert-crate).

## Références natives

- [Forever — page de fabrication](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsCrafting.lua) : changement d'ancrage en mode compact/développé, largeur désirée, masquage de la liste et largeur compacte de 395 px.
- [Forever — XML de la page de fabrication](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsCrafting.xml) : liste native de 274 px, ancrages et template schematic.
- [Forever — template schematic](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Camelot/Blizzard_ProfessionsRecipeSchematicForm.xml) : taille 493 × 484 px et atlas `common-insideframe`.
- [Forever — API des recettes](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/TradeSkillUITypesDocumentation.lua) et [rendu natif des difficultés](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua) : `relativeDifficulty`, `maxTrivialLevel` et `canSkillUp` sont des champs séparés.

## Validation et limites

Tests automatisés à jour : 26 suites Lua. La syntaxe et les empreintes des fichiers préparés sont contrôlées avant publication. Aucun test automatisé ne prouve le rendu final ni l'absence de taint dans le client. WoW est resté ouvert; l'installation active et les SavedVariables n'ont pas été modifiés.
