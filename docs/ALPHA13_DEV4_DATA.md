# BarbaCraft alpha13-dev.4 — compatibilité et données

## Infobulles et icônes de métier

Les objets du catalogue global n’ont pas toujours de texture de métier attachée. `C_TradeSkillUI.GetTradeSkillTexture(skillLineID)` peut renvoyer `nil`, en particulier lorsqu’un métier n’est pas appris ou n’a pas d’icône dans le client. Le code de la dev.3 n’avait alors aucune solution de repli : l’infobulle gardait ses lignes natives, mais BarbaCraft n’ajoutait aucune icône. La dev.4 privilégie la texture renvoyée par le client et emploie, si elle manque, les FileIDs classiques des icônes de métier; la texture de Dépeçage suit l’icône native de la capacité Skinning. Les icônes sont dédupliquées par texture et ajoutées dans un seul `AddLine`.

L’index tooltip utilise seulement les liens directs du catalogue inversé et des demandes directes déjà indexées. Il est mémorisé par objet et invalidé quand l’index de recettes change. Les liens indirects ne créent pas un indicateur de quête, de commission ou de caisse. Le tabard de commission vient toujours de `GetMerchantReputationFactionTabardIcon`, partagé avec l’onglet Réputation. Aucune icône d’hôtel des ventes n’est affichée tant que la couverture ne permet pas une recommandation fiable.

## Noms, textures et réponses asynchrones

Le retour `C_Item.GetItemInfo(itemID)` est interprété selon le tuple classique du client : nom, lien, qualité, puis texture au dixième retour. Une table est encore tolérée pour d’autres implémentations. Le nom est aussi demandé par `C_Item.GetItemNameByID` lorsqu’il est disponible; `RequestLoadItemDataByID` et `GET_ITEM_INFO_RECEIVED` résolvent les champs manquants.

Les requêtes partagées ne sont pas effacées à chaque sélection. Chaque callback conserve l’identifiant sélectionné et la génération de la fenêtre; une réponse d’un objet quitté ne peut donc pas repeupler le titre, la recette, l’icône ou le texte de la sélection courante. L’ordre des recettes utilise le niveau, l’objet produit et l’identifiant de recette pour rester stable même si le nom n’est pas encore chargé.

## Cuir moyen et seuils

Le composant 2319 est consommé par **89 recettes** des métiers Blacksmithing (164), Engineering (202), Leatherworking (165), Tailoring (197) et Skinning (393) dans le catalogue LibProfessionDB 1.10.2. La recette Skinning 1262985 consomme 3 cuirs moyens, 1 fil raffiné (2321) et 2 écailles de Murloc visqueuses (5784). Elle est conservée. Le fait de pouvoir obtenir le cuir par Dépeçage n’est pas à lui seul une association de recette.

Chaque recette montre séparément son intervalle orange `[orangeAt, yellowAt − 1]`, jaune `[yellowAt, greenAt − 1]`, vert `[greenAt, grayAt − 1]` et gris `[grayAt, +∞[`. Les intervalles vides sont omis; aucun trou entre plages de recettes ne reçoit une progression inventée. Les valeurs d’un même seuil comme 140/140/140/140 ne créent pas d’intervalles négatifs et n’affichent que `Gris 140+`.

## Factions et libellés

Les noms confirmés dans la localisation française sont Administration commerciale d’Azeroth et Transports logistiques Durotar; `both factions` devient « Les deux factions ». Les Serres-Rocheuses et l’Éclaireur Raroul sont localisés. Les noms propres pour lesquels la traduction française n’est pas disponible dans les sources consultées restent inchangés. Les sources de recherche consultées incluent [Wowhead Forever FR](https://www.wowhead.com/forever/fr/faction=2586/administration-commerciale-d-azeroth), [l’Éclaireur Raroul](https://www.wowhead.com/forever/fr/npc=262143/eclaireur-raroul) et [la recette Skinning](https://wowforevertalent.com/professions/skinning/).

Les tooltips joueur n’affichent plus les IDs, citations, chemins de recherche ou textes de diagnostic. Les valeurs inconnues demeurent inconnues et ne sont jamais présentées comme zéro.

## Compatibilité du client et audit

Le client installé est Forever `1.60.1.71427`, interface `16001`. Le dernier miroir public du code Blizzard Forever consulté reste `1.60.1.71346`; il ne permet pas d’affirmer que chaque détail d’API correspond exactement au build local. L’API du tooltip, le callback de texture, les seuils et textures natifs ont été comparés aux définitions publiques et aux addons déjà présents sur cette installation.

L’audit du code dev.1-dev.3 a relevé les événements de frame des composants : `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_DATA_SOURCE_CHANGED`, `TRADE_SKILL_CLOSE`, `SKILL_LINES_CHANGED`, `NEW_RECIPE_LEARNED`, `GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT`, `QUEST_LOG_UPDATE`, `QUEST_ACCEPTED`, `QUEST_REMOVED`, `QUEST_TURNED_IN`, `QUEST_DATA_LOAD_RESULT`, `QUEST_DETAIL`, `QUEST_FINISHED`, `BAG_UPDATE`, `BAG_UPDATE_DELAYED`, `PLAYERBANKSLOTS_CHANGED`, `BANK_TABS_CHANGED`, `BANKFRAME_OPENED`, `BANKFRAME_CLOSED`, `BANK_TABS_CHANGED`, `BANK_TAB_SETTINGS_UPDATED`, `BANK_BAG_SLOT_FLAGS_UPDATED`, `PLAYER_LOGIN`, `ADDON_LOADED`, `UNIT_FACTION`, `PLAYER_LEVEL_UP` et `GLOBAL_MOUSE_UP`. Les deux appels facultatifs pour `ITEM_DATA_LOAD_RESULT`/`GET_ITEM_INFO_RECEIVED` sont protégés par `pcall(RegisterEvent)` pour les clients où ces événements ne seraient pas présents; aucun événement métier inconnu n’est enregistré. `PLAYER_SKILL_UPDATE` n’est utilisé nulle part.

Les callbacks de recette restent des hooks sécurisés post-fonction. Le gestionnaire de tooltip s’ajoute à `TooltipDataProcessor.AddTooltipPostCall`; il n’écrase pas `OnTooltipSetItem` ni les scripts d’autres addons. Le seul hook de script tooltip est `OnHide`, utilisé pour réinitialiser le marqueur de déduplication, et `__BarbaCraftComponentHook` n’est positionné qu’après le retour de succès du hook. Le raccourci observe `GLOBAL_MOUSE_UP`, n’annule aucune action native, et ignore Alt+Maj afin de laisser l’insertion de lien au jeu. Les hooks de lignes et de défilement existants conservent leurs marqueurs après installation réussie; la surveillance du taint n’est pas désactivée.

## Validation et limites

Le banc utilise LuaJIT et des mocks d’API; les tests couvrent les deux erreurs rapportées, les tuples et réponses tardives, le cuir moyen et ses cinq métiers, l’affichage des textures lorsque l’API métier renvoie `nil`, le callback d’un autre addon, les sélections Alt+clic, les plages et les gabarits de vue marchands. Ils ne valident pas le rendu en jeu, les protections taint du vrai client ou les interactions réelles de souris. Une vérification en jeu reste nécessaire pour ces points, notamment les infobulles de cuir moyen, les trois lignes visibles par métier, l’Alt+clic gauche et l’onglet Réputation.

Le dump de recettes public reste au build `1.60.1.71346` alors que le jeu est en `1.60.1.71427`. Les relations présentes sont positives et testées; les changements de données postérieurs, restrictions et apprentissages propres au joueur restent hors des conclusions globales. L’indicateur hôtel des ventes reste désactivé.
