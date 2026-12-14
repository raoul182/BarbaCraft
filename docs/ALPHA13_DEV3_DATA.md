# BarbaCraft alpha13-dev.3 — catalogue et compatibilité

## Catalogue statique des recettes

`Data/RecipeCatalog.lua` est un export numérique compact construit depuis les fichiers Forever de LibProfessionDB 1.10.2. La licence MIT est conservée dans `Data/LIBPROFESSIONDB-LICENSE.txt`. Le générateur `tools/build-recipe-catalog.lua` prend en entrée les fichiers `_core` Forever de la bibliothèque; il filtre les sorts signalés comme recettes jamais disponibles par le client.

Le catalogue intègre 2 242 relations recette/métier dans 12 métiers, 7 358 liens composant-recette et 537 composants distincts. Il provient du build DBC 1.60.1.71346, le dernier build public présent dans cette publication au moment de la génération. Le PC utilise 1.60.1.71427. Les entrées du catalogue sont donc des correspondances positives vérifiables, mais la différence de build empêche de considérer le catalogue exhaustif pour 71427.

Les quatre seuils orange, jaune, vert et gris sont renseignés dans 2 242/2 242 entrées source. La compétence requise est présente dans 2 189/2 242 entrées. L’absence d’un champ reste `nil` et n’est pas transformée en zéro. Les sorties qui n’ont pas d’objet fabriqué documenté gardent `outputItemID = nil` et `outputStatus = "unknown"`. Les restrictions propres au personnage et les méthodes d’apprentissage ne sont pas couvertes par cet export et restent inconnues.

Les relations de matériaux sont numériques; les noms de métiers, sorts et objets restent résolus par les API du client lorsqu’elles les fournissent. Les champs empruntés au jeu Classique pour la compétence requise sont marqués `skillRequiredSource = "Classic fallback"`; le reste provient des tables Forever publiées. Aucune valeur manquante n’est extrapolée.

Le scan local déclenché par l’ouverture d’un métier reste actif. Ses données issues du build courant complètent ou remplacent les champs connus du catalogue. Ce scan reste limité aux métiers que le personnage peut ouvrir; il ne prouve pas une couverture générale. L’indicateur Hôtel des ventes reste désactivé.

## API et événements

Le PC indique le build Forever 1.60.1.71427 (`Interface: 16001`). Les définitions Blizzard générées disponibles dans le miroir Forever documentent `C_TradeSkillUI.GetAllProfessionTradeSkillLines`, `GetBaseProfessionInfo`, `GetRecipeInfo`, `GetRecipeSchematic` et `GetTradeSkillDisplayName`. Le dernier export public consulté dans le miroir est 1.60.1.71346; il n’est pas présenté comme le code exact du build installé.

Le scanner continue d’écouter `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_DATA_SOURCE_CHANGED`, `TRADE_SKILL_CLOSE`, `SKILL_LINES_CHANGED` et `NEW_RECIPE_LEARNED`. Il n’enregistre pas `PLAYER_SKILL_UPDATE`. Les infobulles passent par `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item)`; aucun script `OnTooltipSetItem` ou `OnTooltipCleared` n’est utilisé. La fenêtre observe `GLOBAL_MOUSE_UP`, ignore Maj + clic gauche et n’annule pas l’action native. L’événement `GET_ITEM_INFO_RECEIVED` ne rafraîchit que les régions qui attendent encore des données de l’objet sélectionné.

Les API de tooltip, objets et métier sont aussi présentes dans plusieurs addons réellement installés dans le dossier Forever, ce qui vérifie leur disponibilité sur cette installation, sans remplacer un essai en jeu.

## Demandes d’objets et tabard

Les icônes de quête, commission et caisse de l’infobulle ne sont affichées que pour une demande directe. Les relations indirectes de fabrication restent visibles comme usages de composants et ne deviennent pas des demandes directes. Le tabard est obtenu par `NS.GetMerchantReputationFactionTabardIcon`, la même fonction que l’onglet Réputation; aucun tabard générique distinct n’est utilisé.

Le jeu ne fournit pas une API globale complète des objectifs de quête, commissions et caisses. Les index existants issus de sources partielles restent attribués à leurs sources et leur couverture n’est pas extrapolée. Les associations sans nom ou quantité vérifiés restent génériques ou inconnues.

## Limitations à valider

- 1.60.1.71427 est plus récent que le dernier dump Blizzard public (1.60.1.71346) et le dump de recettes publié.
- Les données de compétences et les infobulles localisées nécessitent une validation effective en jeu français.
- Les seuils de la source ne garantissent pas qu’ils n’ont pas été ajustés par un hotfix postérieur au build 71346.
- Les tests automatisés de frames ne simulent ni le rendu réel ni les protections/taint du client.
- Les données de source, de restrictions, de quêtes détaillées, d’apparences et d’utilité personnelle restent incomplètes; l’icône Hôtel des ventes est maintenue désactivée.
