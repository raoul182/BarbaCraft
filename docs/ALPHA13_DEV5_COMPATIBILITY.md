# BarbaCraft 0.5.0-alpha13-dev.5 — compatibilité et données

## État

### Implémenté, tests automatisés réussis, à valider en jeu

- Reconstruction des infobulles d'objet : les icônes sont rajoutées à chaque callback natif. `TOOLTIP_DATA_UPDATE` efface les lignes puis relance les callbacks; la marque descriptive est posée après `AddLine` et ne bloque plus ces reconstructions.
- Compatibilité Forever des hooks : les appels `HookScript` problématiques `OnTooltipSetItem` / `OnTooltipCleared` ne sont pas utilisés par BarbaCraft. Le hook retenu vérifie `HasScript("OnHide")`, puis ne pose `__BarbaCraftComponentHook` que si `HookScript` retourne `true`. Aucune erreur n'est interceptée ou dissimulée.
- Raccourci Alt + clic gauche : `GLOBAL_MOUSE_UP` ne déclenche la fenêtre que si Alt est enfoncé; Alt + Maj et les clics ordinaires restent disponibles au jeu. Les tests reproduisent l'usage, mais l'absence de taint doit être vérifiée dans le client.
- Événements : les événements du contrôleur de la fenêtre sont `PLAYER_LOGIN`, `GLOBAL_MOUSE_UP`, `GET_ITEM_INFO_RECEIVED`, `PLAYER_LEVEL_UP`, `BAG_UPDATE_DELAYED`, `PLAYERBANKSLOTS_CHANGED`, `BANKFRAME_OPENED`, `BANKFRAME_CLOSED`. La suite rejette explicitement `PLAYER_SKILL_UPDATE`, qui n'existe pas dans le client Forever. Le scanner ne s'enregistre pas à cet événement.
- Métiers : `ProfessionInfo.professionID` est prioritaire sur l'enum `profession`; `GetProfessionSkillLineID` convertit l'enum en repli.
- Fenêtre Alt + clic : les icônes de métier dans ses catégories ont un survol secondaire avec nom localisé, compétence connue et nombre de recettes de l'objet. Les lignes de quête affichent `[niveau] nom`, couleur fournie par `GetQuestDifficultyColor`, sans quantité ni état personnel; elles se rafraîchissent après `PLAYER_LEVEL_UP`. Les lignes de commissions montrent les noms dorés si le sac ou une banque vérifiée contient l'objet, grises si l'absence est prouvée, et conservent l'état inconnu sinon. Un clic sur une commission possédée ouvre l'onglet BarbaCraft et navigue par `itemID`. Les caisses ont aussi un survol descriptif.
- Filtrage des matières : seules les classes/sous-classes natives Leather, Metal & Stone, Cooking, Herb sont candidates au filtre; `isCraftingReagent` ne suffit jamais à masquer un résultat fabriqué connu. Les produits des catalogues et scans sont indexés avant filtrage. Les cuirs transformés explicitement recensés restent filtrés. Les associations sous-jacentes ne sont pas supprimées.
- Indicateur Hôtel des ventes : toujours désactivé tant que la couverture de données est incomplète.

Ces points sont testés par fixtures et non par interaction réelle. Le positionnement des fenêtres, la couleur de difficulté reçue sur le build `1.60.1.71427`, l'ouverture de l'onglet de métier, le défilement, le raccourci et le taint restent à vérifier en jeu.

### Non implémenté ou bloqué par données/ressource

- **Infobulles principales avec icônes individuellement interactives** : la ligne compacte d'icônes est bien recréée, mais la transition du curseur de l'objet vers une icône superposée à `GameTooltip` n'est pas encore implémentée. Modifier le script natif de sortie ou désactiver son comportement pourrait casser le cycle d'infobulle; une implémentation qui préserve le propriétaire natif reste à établir.
- **Emblème marchand détouré natif** : l'inspection en lecture seule n'a trouvé aucune texture/atlas propre à l'Administration commerciale d'Azeroth (faction 2586) ou aux Transports logistiques Durotar (faction 2587) dans les ressources déclarées par les addons locaux et les structures API Forever consultées. `FactionData` ne déclare qu'identifiants, nom, réputation et états, sans texture. Les objets 262765/262764 fournissent des icônes de tabard carrées, non l'emblème demandé. Le cadre Réputation des marchands utilise encore l'identité d'objet déjà présente; il faudra la remplacer par une ressource appropriée. Les usages commission par commission ne doivent pas déduire la faction du joueur; les associations actuellement ambiguës restent à documenter au niveau de chaque objet.
- Proposition avant toute texture personnalisée : créer deux emblèmes originaux, transparents, sans bord d'objet ni fond, avec silhouettes distinctes ACA/DSL; décliner le même dessin aux tailles 14, 18 et portrait de fenêtre en conservant les proportions. Aucun dessin ou pack d'icônes externe n'a été ajouté. L'intégration des fichiers de texture reste suspendue à la validation de cette direction.
- **Couloir de quête / zone dans le tooltip** : le titre et le niveau viennent de l'API du client. L'index BarbaCraft ne certifie pas encore un donjon/zone pour chaque quête; aucune zone n'est inventée.
- **Banque non ouverte** : sa possession reste inconnue; le code ne traite pas cette absence de visibilité comme zéro.

## Référence visuelle observée en lecture seule

L'addon local **ForeverDungeonJournal** ajoute la ligne « Les Disques de platine — Uldaman » sous l'infobulle d'objet. Le code est dans `Systems/ItemSource.lua`, fonction `UpdateTooltip`, et utilise le callback natif `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ...)`.

Observations de présentation :

- ligne native ajoutée avec `GameTooltip:AddLine`, qui hérite de la police et de l'interligne du tooltip;
- icône du livre `Interface\\Icons\\INV_Misc_Book_09`, affichée à 14×14 avec découpe alpha/texture aux coordonnées 5–59 sur 64;
- icône de quête `Interface\\GossipFrame\\AvailableQuestIcon`, 14×14;
- titre or `RGB (1, 0.82, 0)` et zone gris-beige `#aa9f85`;
- espace séparateur entre les deux icônes et avant la zone;
- l'addon utilise le callback post-tooltip, puis mémorise l'objet; il réinitialise son état sur `OnTooltipCleared`/`OnHide`. Il ajoute aussi un bouton distinct pour sa propre infobulle ItemRef.

Cette inspection n'a modifié aucun fichier d'addon. Aucun code, tableau de données, texture ni fichier de ForeverDungeonJournal n'a été copié. Sa licence n'est pas indiquée dans son dossier installé; BarbaCraft ne dépend donc pas de sa licence et ne reprend que des chemins de textures Blizzard connus.

Les textures données par les items 262765/262764 sont des icônes d'objets tabard et ne répondent pas à la demande d'un emblème transparent. La recherche d'une ressource native propre aux deux factions n'a pas produit de ressource identifiée. Aucun atlas de faction spécifique n'est exposé par le type `C_Reputation.FactionData` de la documentation Forever consultée.

## Sources Forever

- `TooltipDataHandler.lua`, branche Forever, reconstructions et rejouement de `TooltipDataProcessor` : https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua
- `C_TradeSkillUI.GetBaseProfessionInfo()` et conversion vers ligne de compétence : API Forever 1.60.1.
- `C_Item.GetItemInfoInstant()` / `GetItemInfo()` : classe, sous-classe et `isCraftingReagent`.
- `C_Reputation.GetFactionDataByID()` / `FactionData` : noms, réputation et états; aucun champ d'icône de faction.
- Source du style observé : fichiers locaux `D:\World of Warcraft\_forever_\Interface\AddOns\ForeverDungeonJournal\Systems\ItemSource.lua` et `ItemTooltipProfessionIcons.lua`, lus sans écriture.

La version de jeu rapportée par l'état de projet est `1.60.1.71427`; les miroirs FrameXML et types publics peuvent être un build antérieur ou ultérieur. Les tests automatiques ne remplacent ni un rendu en client, ni une surveillance du taint réel.
