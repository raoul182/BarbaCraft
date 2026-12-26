# BarbaCraft 0.5.0-alpha13-dev.20 — livraison à valider en jeu

## Reprise
Base distante vérifiée : `d9d6166183da0d63acc64e286d8cae5dd39cf789`, sur `codex-alpha13-dev20`. Restauration distante : `codex/restore-dev20-before-20261226` au même commit. Le checkout isolé a été reconstitué en vérifiant les 107 blobs Git. Le poste Windows, ses fichiers non publiés, WoW et les SavedVariables ne sont pas accessibles depuis ce checkout : aucun changement sur le poste, aucune prétention de sauvegarde de travaux privés. L'ancien ZIP WIP est conservé.

## Fournitures et compteurs
- Bois simple 4470 : fournisseurs observés dans [Zephras Forever](https://zephras.com/forever/enUS/item/4470/) et stock illimité indiqué par [Forever Goldcraft](https://forevergoldcraft.com/items/4470-simple-wood). Prix divergent, donc laissé inconnu. Ne généralise pas les achats illimités aux autres articles.
- Feu de camp basique 1229737 : un bois, attesté par [ForeverCampfire](https://forevercampfire.com/recipe/1229737-basic-campfire). Potentiel illimité en matières achetables, pas une promesse de fabrication immédiate : outils/conditions et prix non calculés. Affiche l'achat pour une fabrication seulement.
- Râtelier de tannage 1263031 : le catalogue hérité documente 5 cuirs moyens, 3 fils raffinés, 2 bois simples. Avec 6 cuirs dans les sacs et 3 en banque vérifiée, une fabrication potentielle et 3 fils/2 bois à acheter si absents. Tests des vrais planificateurs et des lignes pour ces recettes. Le rapprochement avec le compteur natif est maintenu; si le client réel diverge, le compteur natif reste prioritaire.
- La banque mémorisée et le tracker indépendant ne changent pas. Les tests de banque et d'isolement passent.

## Page des marchands
- La largeur des colonnes utilise la largeur mesurée; l'indicateur de stock et le nom conservent leur ordre, les sources sont sous le nom, les hauteurs sont recalculées, le titre multiligne part du haut de l'icône. Les prix indicatifs ne surchargent plus la ligne; date de banque mémorisée abrégée.
- Commission de la Ceinture de l'étoile (264109) : la recette 3864 / objet 4329 est confirmée par [Wowhead Forever](https://www.wowhead.com/forever/spell=3864/star-belt) et le catalogue hérité. Uniquement les commissions possédées dont la relation a été vérifiée peuvent interroger la recette correspondante. Le gestionnaire existant exige appris=true et un schéma complet avant tout calcul. Les achats non réalisés ne sont jamais considérés en stock.
- Les caisses scellées restent séparées des préparations et de l'éligibilité de remise. Les ancrages et les tests hors jeu ne certifient pas le rendu final.

## Collection de transmogrification (expérimental)
Documentation exacte du client [C_TransmogCollection, build 71619](https://wowaddons.gg/forever-api/C_TransmogCollection.md) : GetItemInfo renvoie l'identifiant d'apparence et de source; GetAppearanceInfoBySource distingue apparence collectée, source collectée, permanente, conditionnelle, et utilisabilité; AccountCanCollectSource distingue données présentes et possibilité de collecte. Les règles compte/personnage et les tests réels ne sont pas établis. Les restrictions AllowedWhenUntainted figurent dans le miroir 71427; pas d'assimilation à une garantie du build réel.
- Désactivé par défaut; test délibéré sur 71619 seulement : `/barbacrafttransmog on`; recharger ou `/barbacrafttransmog off` pour désactiver. Aucun réglage sauvegardé.
- Lecture des recettes visibles uniquement. Lien exact du résultat lorsque l'API le fournit et qu'il correspond à l'objet attendu; sinon ID de l'objet. Une même apparence déjà collectionnée via une autre source masque le marqueur. Si une source est conditionnelle, permanente, collectée ou ambiguë, aucun signal de nouvelle apparence. Un objet inaccessible au compte, une donnée absente, une erreur API ou un secret restent sans marqueur. Pas d'assimilation de l'utilisabilité du personnage à la collecte du compte.
- Atlas natif candidat `lootroll-rollicon-yourolled-transmog` (utilisé par [le code UI natif moderne](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_FrameXML/Mainline/LootHistory.lua)), vérifié par C_Texture.GetAtlasInfo au moment de l'affichage, sans inventer ni intégrer de texture. S'il est absent aucun marqueur; l'illustration et l'événement réel nécessitent vérification dans Forever.
- Evénements de collection et de données d'objets, désinscription à la désactivation, cache résolu borné à 128, requêtes d'objet dédupliquées; les mises à jour utilisent le rafraîchissement coalescent sans rebuild natif. Aucun appel de mutation de collection.
- En jeu : comparer deux objets distincts qui partagent réellement le même appearanceID (ne pas déduire d'un modèle ressemblant), source manquante mais apparence connue via un autre personnage, apparence inconnue, objet jamais possédé, source conditionnelle, changement de personnage, collecte pendant session, recyclage des lignes, survol et absence de taint. La portée du compte et les textes natifs FR restent à valider; les tests simulés ne prouvent pas le comportement serveur.

## Contrôles et livraison
29 suites Lua passent; syntaxe 57 fichiers Lua avec liblua5.4 locale et compatibilité `unpack` pour les harnais historiques. Pas de Lua 5.1/PowerShell disponible dans cet environnement; les tests ne remplacent pas le client Forever Lua 5.1. `git diff --check` propre. Les scripts historiques PowerShell inchangés hors compteur de suites; pas d'exécution sous Windows. ZIP et manifeste dédiés, générés depuis le TOC et les trois ressources accompagnant le paquet précédent; la version TOC/Core est dev.20. Pas d'installation, pas de fermeture de WoW.

---

## Historique du point de reprise WIP (conservé)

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
