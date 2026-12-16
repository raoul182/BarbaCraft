# BarbaCraft 0.5.0-alpha13-dev.10

## Modulateur en cuivre

| Quête | Quantité | Conclusion |
|---|---:|---|
| 92911 · [15] La récolte des moissonneurs | 4 | Demande directe. Seule association dans le catalogue historique pour l’objet 4363. L’objectif EG Link 465798 existait déjà dans le relevé 71346 et figure dans le relevé 71427, avec deux sources contributrices. La fiche française et le recoupement Questie confirment la relation. |
| 7894 · [60] Modulateurs de cuivre | 5 | Demande directe ajoutée. Trace Forever de Questie corrélée à l’objectif 4363 de sa base et à la quantité publiée sur deux fiches Forever. Absente du relevé EG Link 71427. Sa disponibilité effective sur le build installé reste à vérifier. |
| 94229 · Commission d’artisan 264029 | — | Demande directe du produit **5507**. La recette 6458 de ce produit utilise le Modulateur 4363. BarbaCraft affiche le lien indirect dans la fenêtre de détail, sans marqueur de commission sur le Modulateur. |

[Objet 4363](https://foreverdb.net/fr/item/4363-copper-modulator) · [Quête 92911 et objectif en français](https://www.wowhead.com/forever/fr/quest=92911/la-r%C3%A9colte-des-moissonneurs) · [Niveau de 92911](https://everlookdb.com/fr/quest/92911/harvesting-the-harvesters) · [Objectif 7894](https://azeroth.wiki/fr/forever/quetes/copper-modulator) · [Niveau de 7894](https://bindonforever.com/fr/quest/7894)

Les anciennes vues lisaient le titre et le niveau immédiatement, sans demande de mise en cache par ID ni traitement du retour. Un client dont le cache ne répondait pas affichait donc un texte générique malgré une relation réelle. Ces lectures n’étaient pas une vérification d’existence. La dev.10 lance le chargement à la demande et peut afficher le titre français recoupé pour les cas documentés. Dans Alt + clic, les quantités vérifiées restent visibles. Si un nom ou un niveau reste inaccessible, le détail identifie la quête par son ID. L’infobulle générale attend d’avoir un intitulé et un niveau utilisables.

## Audit global

Le relevé `.build.info` donne **1.60.1.71427**. Le catalogue installé antérieur et le sous-ensemble historique correspondent à **3 750 associations ordinaires** sur **2 854 objets**. Le relevé EG Link 71427 contient **3 807 quêtes**, observées les 14 et 15 décembre 2026. Pour chaque relation historique, l’audit compare l’ID de quête, le type d’objectif, l’ID d’objet, la quantité et le rôle de la quête. Le rapport donne une décision pour chaque paire. Les noms et les descriptions ne servent pas à inférer des objectifs d’objet.

| Décision pour les 3 750 relations ordinaires historiques | Nombre |
|---|---:|
| Confirmées par objectif structuré du relevé 71427 | 2 537 |
| Corroborées par les traces Forever et l’objectif de Questie en plus du relevé historique | 677 |
| Quarantaine, sans recoupement suffisant pour une quête absente du relevé | 499 |
| Catégorie ordinaire invalidée, quête de test ou de remplacement | 37 |

Le catalogue d’affichage contient **3 419 relations ordinaires**, dont **2 741** directement établies par le relevé 71427, **677** corroborées hors de ce relevé et le cas documenté **7894**. Il contient **150 relations de commission** à objectif structuré. Les trois rapprochements auparavant partiels (264039, 264067 et 264098) figurent désormais avec une quantité. Les remises de caisses et de commissions sont classées sur la quête entière. Les ressources d’une caisse proviennent uniquement des lots de remplissage vérifiés dans le catalogue marchand.

Le relevé 71427 ne contient aucun doublon identique d’objectif d’objet ni nombre invalide détecté par le contrôle de type. Les 642 paires aussi référencées dans le champ `startItemId` possèdent un objectif d’objet distinct dans la structure. Ce champ seul ne permet pas de publier la relation. Les récompenses seules, les mentions seules et les ingrédients des recettes ne sont pas importés comme objectifs. Le chemin de fabrication vérifié constitue une preuve séparée d’utilisation indirecte. Un objectif avec niveau absent garde sa provenance, sans créer un faux niveau.

La quarantaine ne dit pas que les 499 quêtes sont absentes du jeu. Un fichier d’observations peut ne pas contenir un objectif valide. La validation couvre tout le catalogue local et les sources comparées. Elle ne constitue pas un inventaire exhaustif du serveur. L’export français EG Link du build ciblé n’a pas été trouvé. Les titres sont lus sur le client français à l’affichage, avec trois replis français vérifiés dans les sources. [Relevé Forever 71427](https://raw.githubusercontent.com/JIVESCORP/eg-link-output-wowf/main/data/wowf/1.60.1.71427/quests.enUS.json) · [Schéma et attribution EG Link](https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md#objectives) · [QuestieDB Forever, révision contrôlée](https://github.com/Questie/QuestieDB/tree/8495a119bb78f3eddcffe5d4557794247396566b)

## Infobulles et contrôle en jeu

Le post-traitement natif des infobulles d’objets conserve la ligne de pictogrammes existante, puis ajoute un point d’exclamation et `[Niveau] Nom` par quête vérifiée. Le point d’exclamation utilise sa texture jaune et le texte utilise `GetQuestDifficultyColor`. Les données de complétion personnelles ne sont pas consultées. Les blocs ajoutés par d’autres addons ne relancent pas notre enrichissement. Lors de `QUEST_DATA_LOAD_RESULT`, une infobulle encore ouverte sur le même objet est reconstruite par `RefreshData` pour rejouer aussi les autres callbacks. Les tests simulent ce parcours et un résultat tardif après changement d’objet. [Traitement Blizzard des infobulles](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua) · [API de chargement](https://warcraft.wiki.gg/wiki/API_C_QuestLog.RequestLoadQuestByID)

Le rendu exact doit encore être contrôlé dans les sacs, la banque, l’hôtel des ventes, le butin, les métiers et les liens du chat avec Auctionator. Les tests couvrent les surfaces qui relaient le post-traitement natif. Un addon qui dessine une infobulle entièrement indépendante peut ne pas relayer ce traitement.

## Validation et livrables

Les 23 suites LuaJIT passent. La syntaxe des 48 fichiers Lua et le contenu du paquet de 25 fichiers ont été contrôlés. Le catalogue historique reste dans le workspace pour l’audit. Le TOC charge uniquement le catalogue validé.

- [Rapport par association](research/DEV10_QUEST_AUDIT.json) et [générateur d’audit](../tools/audit-quest-demands.mjs).
- [Archive dev.10](../dist/BarbaCraft_0.5.0-alpha13-dev.10.zip) et [manifeste](../dist/BarbaCraft_0.5.0-alpha13-dev.10.sha256.json). Empreinte de l’archive `5D4AE560B3892C9814DBD17AEF62F7895A1AA04B63FD25D79F1EB2EF230A460E`.
