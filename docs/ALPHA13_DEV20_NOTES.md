# BarbaCraft 0.5.0-alpha13-dev.20 — état de reprise

## Référence et restauration

- Client visé : WoW Forever 1.60.1.71619.
- Base locale récupérée : dev.19, commit `547ecba688d87e74c160a16e68572ce31bdee266`.
- Branche distante observée via l’API GitHub : `codex-alpha13-dev20`, tête `dde03e4e1a2b4bb011c80367333cfcdd34e849ad`. Elle contient l’alignement de version du TOC puis de `Core.lua`.
- Point de restauration local : branche `restore-dev20-before-resume` et copie du `CHANGELOG.md` préexistant sous `.restorepoints/before-dev20-resume/`.
- La modification de fins de ligne qui existait dans le worktree source n’est pas intégrée aux changements dev.20. Le worktree original n’a pas été modifié.

## État fonctionnel

- Les postes de campement consultent d’abord `C_TradeSkillUI.GetRecipeRequirements`. Les relations statiques connues dans `CraftingStations.lua` sont explicitement limitées au build 71427. Un test ajouté vérifie qu’un besoin renvoyé en direct est utilisable sous 71619, sans réutiliser les données fixes de 71427.
- Les compteurs de fabrication et les estimations banque/sacs restent ceux de dev.19. Aucun changement de calcul n’a été apporté.
- La page Réputation des marchands et ses ancrages natifs restent ceux de dev.19. Aucun changement d’interface marchande n’a été apporté dans ce point de reprise.
- La persistance des relevés bancaires et les protections Taint n’ont pas été modifiées.

## Transmogrification — limites des sources

Le miroir public [`reckhou/WoWBlzCode`](https://github.com/reckhou/WoWBlzCode) indique dans son README que son export Forever correspond au build 1.60.1.71427 et qu’il n’est plus actualisé. Le client visé ici est 1.60.1.71619; ces deux builds ne sont donc pas confondus.

Dans `TransmogItemsDocumentation.lua` du miroir 71427, `C_TransmogCollection` documente notamment `GetAllAppearanceSources(itemAppearanceID)`, `GetAppearanceSources(appearanceID, categoryType?, transmogLocation?)`, `GetSourceInfo(sourceID)`, `GetItemInfo(itemInfo)`, `PlayerHasTransmog(itemID, itemAppearanceModID?)`, `PlayerHasTransmogByItemInfo(itemInfo)` et `PlayerHasTransmogItemModifiedAppearance(itemModifiedAppearanceID)`. Ces fonctions portent `SecretArguments = "AllowedWhenUntainted"`. La documentation fournit aussi `AccountCanCollectSource(sourceID) -> hasItemData, canCollect`, qui décrit la possibilité de collecte par le compte, mais n’établit pas à elle seule qu’une apparence est déjà collectionnée par un personnage secondaire.

Les fonctions exposent des identifiants d’apparence et de source séparés, et les informations de source peuvent distinguer l’état de collecte d’une source. Le code disponible ne suffit pas à démontrer que l’état retourné couvre les autres personnages du compte sous 71619, ni à confirmer le comportement en contexte tainté. Aucune icône de recette « apparence manquante » n’est ajoutée tant que ces points ne sont pas vérifiés dans le client cible.

## Contrôles

- Tests Lua : 28 suites réussies après l’ajout de `TestVersionConsistency.lua` et du cas dynamique 71619 dans `TestRecipeIndicators.lua`.
- Syntaxe Lua : 55 fichiers analysés avec Lua 5.1. Restent les tests en jeu des postes, des compteurs, de la page marchande et de la banque mémorisée, ainsi que le contrôle de `taint.log`.
- Le proxy local refuse le transport Git vers `github.com:443`. Pour préserver le travail, le commit WIP `134685c11bd193c22ee2cdc3e6508fa6b911d429` et l’archive WIP ont été ajoutés à `codex-alpha13-dev20`; le commit de paquet est `7a4c08d0037ce17f9faba2daca8b12de03ed829f`.
- Archive WIP : `dist/BarbaCraft_0.5.0-alpha13-dev.20-wip.zip`, 235 206 octets, SHA-256 `FA70C839AD66E14A10992D62EA59B7D1A6C53DC04CCC62D5156A98BC6FBFFFFC`. Le manifeste distant et les 28 blobs runtime correspondent aux objets locaux. Le connecteur GitHub refuse de renvoyer le contenu binaire du ZIP, donc une vérification par re-téléchargement brut n’a pas pu être faite.
- Aucun tag ni préversion GitHub n’a été créé. Les outils GitHub disponibles ne permettent pas de joindre des assets à une release et le transport Git direct est bloqué par le proxy. L’archive reste explicitement WIP; aucune installation WoW n’a été faite.

## Suite nécessaire avant une préversion complète

1. Obtenir les sources/APIs Forever exactes du build 71619 ou confirmer les différences avec 71427.
2. Valider en jeu la portée compte/personnage de la collection, les alternatives partageant une apparence, les objets non collectionnables et les appels `AllowedWhenUntainted`.
3. Implémenter et tester le comportement d’interface de transmogrification seulement après cette validation, sans modifier la banque ni les compteurs existants.
4. Compléter les modifications fonctionnelles prévues pour les fournitures de campement et l’interface marchande si de nouveaux cas d’acceptation sont requis; ce point de reprise ne les prétend pas modifiées.
5. Après la validation manquante, synchroniser le checkout local avec le commit WIP distant, puis créer le tag et la préversion avec les assets vérifiés.
