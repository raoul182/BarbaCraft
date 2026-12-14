# Données de demande d’objets — alpha12

## Index d’objectifs de quêtes

L’index global des objectifs d’objets a été construit à partir du fichier public EG Link `wowf/1.60.1.71346/quests.enUS.json`, révision `e71b7c8871241cdbdfca149fbffeb488b1cb8dfc`, lu en une seule requête le 14 décembre 2026. La référence du fichier est le dépôt [EG Link output: WoW Forever](https://github.com/JIVESCORP/eg-link-output-wowf), sous licence CC BY 4.0. Son [schéma des objectifs](https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md#objectives) précise les champs de type, d’objet et de quantité; les [quêtes localisées](https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md#quests-locale) donnent les relations objectives structurées.

Le snapshot indique le build Forever 1.60.1.71346 et contient 5 188 fiches de quêtes. Il fournit 4 052 objectifs de type objet avec un `objectId` et une quantité positive. Cela comprend 294 lignes d’objectifs appartenant à 147 commissions et 8 objectifs de remise de caisses scellées. Après exclusion de ces objectifs, 3 750 relations ordinaires concernent 2 854 identifiants d’objets distincts. Ces valeurs décrivent la couverture du snapshot, pas la totalité garantie des quêtes existantes sur le serveur.

Les lignes normalisées, avec la quête, l’objet, la quantité, le nombre de sources contributrices et la classe de demande, sont conservées dans `docs/research/alpha12-eglink-item-objectives.jsonl`. En alpha13-dev.3, le runtime conserve pour les objectifs directs de quête classique les identifiants et quantités positives vérifiées, afin d’afficher un détail concret; le nom et le niveau sont demandés aux API du client. Il n’inclut ni descriptions de quêtes ni données de récompense, et n’extrapole pas la couverture absente du snapshot.

La relation inverse demandée pour la validation est confirmée dans ce build : l’objet 3719, **Hillman's Cloak / Cape d’homme des collines**, est l’objectif objet 380660 de la quête 565, **Bartolo’s Yeti Fur Cloak**, quantité 1. EG Link indique quatre sources contributrices. La rubrique « Objectif de (1) » visible sur la fiche Wowhead Forever constitue un indice de navigation utile, mais n’a pas été extraite automatiquement. L’endpoint JSON Foreverhead testé pour l’objet 3719 ne renvoie pas cette relation; le jeu de données EG Link au build exact fournit la preuve structurée. La cape reçoit donc le point d’exclamation dans une recette qui la fabrique. Cette relation ne dépend pas du journal, du niveau, de la faction, des sacs ou du nombre fabriqué.

Foreverhead propose `get_item`/`GET /api/v1/item/{id}` et indique que ses fiches d’objet peuvent contenir les quêtes qui demandent un objet. Cependant, son endpoint JSON ne fournit pas de route de liste/inversion globale documentée; le schéma OpenAPI ne décrit que `item`, `spell` et `search`. Ses consignes limitent la cadence à environ une requête par seconde et interdisent de parcourir le site comme un miroir. L’API n’a donc pas été appelée objet par objet. Le dépôt EG Link expose au contraire une seule extraction de toutes les quêtes observées pour un build, avec objectifs structurés, ce qui permet une inversion déterministe locale sans crawling.

Le snapshot EG Link regroupe des observations de joueurs et peut rester partiel. Une relation présente est exploitable avec sa provenance; l’absence d’une relation n’établit pas qu’aucune quête ne demande l’objet. La page Foreverhead confirme elle-même que l’absence d’une quête dans les données enregistrées n’est pas une preuve d’absence. Les données provenant du site et de l’API Foreverhead doivent rester attribuées au site et à EG Link selon chaque champ.

## Séparation des trois catégories

- `classicQuestItems` : objectifs d’objets ordinaires issus du snapshot de quêtes; ces objectifs alimentent le point d’exclamation jaune.
- `commissions` : 147 commissions ont une relation directe dans les objectifs EG Link : l’objectif donne l’ID de la commission, l’ID du produit et la quantité demandée. Trois autres liens de produit (264039→5958, 264067→9144, 264098→7391) sont des rapprochements partiels : le texte de quête Foreverhead, le nom exact d’un objet client et une recette client unique concordent, mais leur objectif item et quantité sont absents du snapshot. Ils sont distingués dans le fichier de recherche et leur quantité reste inconnue. Les 150 associations alimentent le tabard avec ce niveau de provenance conservé. Les IDs 264078, 264089 et 264116 sont confirmés directement par les objectifs item; la commission 264011 est aussi corroborée par le catalogue alpha10.
- Ressources de caisses : elles sont indexées seulement depuis les exigences vérifiées des enregistrements `category = crates` de `MerchantReputationData.lua`; elles alimentent exclusivement l’icône de caisse.

Les objectifs item de 147 commissions et les 8 quêtes de caisses scellées ont été exclus de l’index jaune. Les trois commissions sans objectifs dans le snapshot ne sont pas incluses comme quêtes classiques non plus. Ils ne sont jamais reclassés en quête classique sur la base de leur seul type d’objectif. Les catégories restent cumulables lorsqu’un même objet possède plusieurs relations indépendamment établies.

La cape ID 3719 est classée comme objectif classique de quête 565, et non comme objet demandé par une commission ou une caisse. Les Gants d’homme des collines en cuir (ID 4247) ne sont pas le cas de test. L’absence de lien de quête dans certaines pages tierces pour l’ID 4247 n’est pas interprétée comme une preuve négative.

## Attribution et limites d’utilisation

Attribution à conserver pour les relations de quête dérivées : **« Data from Efficient Games, licensed CC BY 4.0. »** Le sous-ensemble BarbaCraft est filtré, regroupé et classé à partir du fichier source; il ne reproduit pas l’ensemble de la base EG Link. Le contenu de jeu, les noms, icônes et textes restent la propriété de Blizzard Entertainment. La licence CC BY 4.0 couvre les contributions propres à Efficient Games et ne concède pas de droits supplémentaires sur le contenu Blizzard.

Foreverhead précise un maximum de 120 appels API par minute, conseille environ un appel par seconde pour les pages, et demande de ne pas copier le site en miroir. La présente extraction n’a utilisé aucune boucle sur les fiches item Foreverhead et aucune automatisation Wowhead. La fiche Wowhead Forever de l’objet 3719 a été consultée comme cas manuel de validation; aucune donnée Wowhead n’a été extraite ou intégrée au catalogue. Pour établir un index inverse global, le snapshot structuré EG Link est donc la source exploitable retenue; sa couverture observée reste incomplète et une absence n’est pas une preuve d’absence.

## Références

- [Foreverhead — guide agent et API](https://foreverhead.com/agents)
- [Foreverhead — conditions](https://foreverhead.com/terms)
- [EG Link — fichier des quêtes au commit publié](https://raw.githubusercontent.com/JIVESCORP/eg-link-output-wowf/e71b7c8871241cdbdfca149fbffeb488b1cb8dfc/data/wowf/1.60.1.71346/quests.enUS.json)
- [EG Link — schémas de données et licence](https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md)
- [Foreverhead — fiche de la cape 3719](https://foreverhead.com/item/3719/hillmans-cloak)
- [Wowhead Classic — quête de Bartolo, utilisée comme piste de validation uniquement](https://www.wowhead.com/classic/quest=565/bartolos-yeti-fur-cloak)
