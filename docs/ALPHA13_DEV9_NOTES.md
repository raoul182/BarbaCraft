# BarbaCraft 0.5.0-alpha13-dev.9

## Marqueurs

Le point d’exclamation de quête conserve `Interface/GossipFrame/AvailableQuestIcon`. Les marqueurs essaient les atlas natifs `poi-workorders` (commandes d’artisanat) et `ui_icon_chest_npcreward` (coffre de récompense). Ce sont des pictogrammes d’interface génériques. Aucune variante transparente dédiée aux deux objets Forever n’a été confirmée. Quand un atlas est indisponible, le client fournit l’icône des objets 264127 (commission) ou 248684 (caisse). Ce repli conserve leur fond d’inventaire. Aucun visuel du jeu n’est exporté ni redistribué. Les références aux emblèmes de faction restent historiques. [Atlas des commandes](https://github.com/Resike/BlizzardInterfaceResources/blob/master/Resources/Data/AtlasInfo.lua) · [Atlas de coffre dans les templates métiers](https://raw.githubusercontent.com/reckhou/WoWBlzCode/main/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsTemplates.xml)

Les trois vues utilisent la même définition et une taille maximale de 16 px. Les textures conservent leurs proportions et les listes de métiers réservent un intervalle de 5 px. Les catégories restent distinctes. Les filtres natifs des métiers et la Faveur marchande 3402 restent inchangés. Le rendu des atlas et leur disponibilité sur le client Forever installé restent à vérifier.

## Préparations et livraison

La liste affiche uniquement des badges positifs `[n]` bornés par les possessions vérifiées. Les caisses scellées ont déjà été remplies. Pour chaque référence de caisse à remplir, le calcul combine les stocks vérifiés des sacs et de la banque, répartit les exemplaires entre les lots complets et réserve les ingrédients partagés entre les groupes. Deux moitiés de lots différents ne valent pas un lot complet. Les résultats s’entendent par ligne et ne constituent pas une réservation simultanée de stock entre plusieurs références.

Pour les commissions, le calcul utilise les produits déjà possédés et les fabrications appuyées par des recettes apprises et leurs schémas observés. Les fournitures achetables ne comptent que si elles figurent déjà dans l’inventaire. La recherche de fabrication reste bornée et peut donc prouver un minimum inférieur au maximum réel. Une banque inconnue n’empêche pas de prouver un minimum positif à partir des sacs seuls. Le panneau de droite distingue le stock observé, les informations manquantes et l’éligibilité à la livraison.

## Données natives

La caisse « textiles d’apprenti » **248684** exige le niveau 10 et un lot de **40 étoffes de lin (2589)** ou **20 cuirs légers (2318)**. Les deux options et le niveau sont confirmés par le signalement en jeu et recoupés avec les fiches françaises. Le sort de remplissage 1316591 relie la caisse à l’action. La description du sort contient aussi la liste des lots, alors qu’un coût unique exposé dans ses effets ne suffit pas à déduire toutes les alternatives. [Objet 248684](https://foreverdb.net/fr/item/248684-waylaid-crate-apprentice-textiles) · [Sort de remplissage](https://www.wowhead.com/forever/fr/spell=1316591/remplir-la-caisse)

`C_Item.GetItemInfo` expose le niveau minimal et la description, et `C_Item.GetItemSpell` donne le sort associé. `C_TooltipInfo.GetItemByID` expose les lignes d’infobulle, avec des descriptions localisées. Les API consultées n’exposent pas de tableau général des lots alternatifs. Pour les commissions, `C_QuestLog.GetQuestObjectives` peut recouper le type et le nombre d’un objectif si la quête est connue, mais sa description ne donne pas une clé d’objet stable pour tous les objectifs. `C_TradeSkillUI.GetRecipeSchematic` fournit les composants structurés une fois l’objet demandé et sa recette identifiés. La fiche validée stocke donc les identifiants et quantités plutôt que d’interpréter les lignes françaises à l’exécution. Une extension du catalogue doit recouper les lots complets, la quantité et l’ID par version. Aucun collecteur automatique ni analyseur d’infobulles n’a été réactivé. [C_Item](https://wowaddons.gg/forever-api/C_Item) · [C_TooltipInfo](https://wowaddons.gg/forever-api/C_TooltipInfo) · [C_QuestLog](https://wowaddons.gg/forever-api/C_QuestLog)

## Fichiers

Les 23 suites LuaJIT passent, dont les cas de lots mixtes, d’ingrédients communs, de banque non vérifiée, de produits finis et de fabrications partielles. Les 46 fichiers Lua passent le contrôle de syntaxe. Les 24 entrées du ZIP correspondent aux empreintes individuelles du manifeste. SHA-256 de l’archive `3E1E4EBB9D85951420481980977A39B53C980F8201B8868A01E1721112E6B833`.

- [Archive dev.9](../dist/BarbaCraft_0.5.0-alpha13-dev.9.zip) et [manifeste SHA-256](../dist/BarbaCraft_0.5.0-alpha13-dev.9.sha256.json).
- [Point de restauration dev.8](../dist/BarbaCraft_dev8_restore_20261215_115032.zip), SHA-256 `CC873063D31CAF36C3350414C7828F4053E278A6A4FE2531D87FBFF2D6117418`.
