# Fournitures ordinaires de métier (0.4.2-alpha5)

## Règle de validation

`VendorSupplies.lua` est une liste blanche statique. Un item n'est exposé par `NS.GetVendorSupply` que si ses champs `verified`, `ordinary` et `stock = "unlimited"` sont tous validés dans cette liste. Le fait qu'un objet soit vendable ou qu'un marchand quelconque le propose ne suffit pas.

Une entrée retenue doit être un composant courant, vendu contre de l'argent, sans condition d'accès spéciale et par au moins un fournisseur ordinaire accessible avec un stock illimité. Les sources réservées à un marchand spécial, itinérant, caché ou conditionnel ne servent jamais à elles seules de justification. Un vendeur ordinaire supplémentaire, confirmé pour le même item, peut justifier l'entrée.

Le catalogue ne contient que les fournitures où ces critères sont documentés. Les catégories viennent des titres de fournisseurs relevés dans Forever; elles ne sont pas déduites du métier consommant le composant. Si le métier ouvert correspond à une catégorie attestée, celle-ci est affichée en priorité. Sinon les catégories attestées sont présentées, y compris « marchand généraliste » lorsqu'il est confirmé.

## Provenance et limites

- Les données de vendeurs sont consultées dans le catalogue [WoW Forever Vendors](https://wow-forever.gg/vendors/). Sa mise à jour actuelle couvre les observations en jeu des builds 1.60.1.69913 à 1.60.1.71346; elle indique les vendeurs, leurs prix et leurs stocks observés.
- Pour les composants dont la donnée existe, les pages ForeverDB donnent les vendeurs, les prix observés, le build client de provenance et distinguent les données vues dans Forever des listes Classic. Exemples : [Bobine de fil grossier, ID 2320](https://foreverdb.net/fr/item/2320-coarse-thread), [Fine Thread, ID 2321](https://foreverdb.net/item/2321-fine-thread), [Rune Thread, ID 14341](https://foreverdb.net/item/14341-rune-thread), [Weak Flux, ID 2880](https://foreverdb.net/item/2880-weak-flux).
- Ces sites sont des sources communautaires alimentées par des observations de joueurs; elles ne constituent pas une garantie officielle Blizzard et ne couvrent que les vendeurs visités. Les prix intégrés sont des références d'un vendeur ordinaire observé, pas un devis garanti au personnage. WoW Forever Vendors précise que les stocks affichés sont ceux vus lors de la dernière visite et que les prix correspondent au personnage qui a ouvert le marchand.
- Catalogue consulté le 26 décembre 2026. L'eau de source (objet 159) est affichée par Endgame Tools à partir du client 1.60.1.71619 chez des vendeurs ordinaires de cuisine, à 23 ou 25 cuivre; WarcraftForever Wiki indique un stock illimité. L'addon retient 25 cuivre comme prix de référence variable.
- La fiole vide (objet 3371) est vendue en lot de cinq à stock illimité dans Forever Wiki; BarbaCraft conserve le prix unitaire de référence de 4 cuivre issu du relevé vendeur existant.
- Aucune API de marchand n'est interrogée par l'addon. Toute entrée incertaine doit être retirée de la liste blanche jusqu'à vérification.

## Catalogue intégré

Les prix ci-dessous sont des prix de référence unitaires en cuivre, convertis dans l'interface en icônes de pièces. Une différence de prix entre fournisseurs est marquée « variable ». Les lots sont enregistrés séparément (`lotSize`, `lotPriceCopper`). Si le lot ne donne pas un prix unitaire entier fiable en cuivre, l'interface n'affiche aucun prix.

| ItemID | Composant | Catégories de fournisseurs confirmées | Prix de référence / lot |
| ---: | --- | --- | ---: |
| 2320 | Coarse Thread | couture, travail du cuir, marchand généraliste | 10 c, variable |
| 2321 | Fine Thread | couture, travail du cuir, marchand généraliste | 1 s, variable |
| 4291 | Silken Thread | couture, travail du cuir, marchand généraliste | 5 s, variable |
| 14341 | Rune Thread | couture, travail du cuir | 50 s, variable |
| 8343 | Heavy Silken Thread | couture, marchand généraliste | 20 s |
| 2324 | Bleach | couture, marchand généraliste | 25 c |
| 2604 | Red Dye | couture, travail du cuir, marchand généraliste | 50 c |
| 2605 | Green Dye | couture, travail du cuir, marchand généraliste | 1 s, variable |
| 2325 | Black Dye | couture, travail du cuir, marchand généraliste | 10 s |
| 4340 | Gray Dye | couture, travail du cuir, marchand généraliste | 3 s 50 c, variable |
| 4341 | Yellow Dye | couture, travail du cuir, marchand généraliste | 5 s, variable |
| 4342 | Purple Dye | couture, travail du cuir, marchand généraliste | 25 s, variable |
| 6260 | Blue Dye | couture, travail du cuir, marchand généraliste | 50 c, variable |
| 6261 | Orange Dye | couture, travail du cuir | 10 s, variable |
| 10290 | Pink Dye | couture, travail du cuir | 25 s, variable |
| 2880 | Weak Flux | forge, ingénierie, minage, marchand généraliste | 1 s, variable |
| 3466 | Strong Flux | forge, ingénierie, minage, marchand généraliste | 20 s, variable |
| 18567 | Elemental Flux | forge | 15 g, variable |
| 3857 | Coal | forge, minage, marchand généraliste | 5 s, variable |
| 4289 | Salt | travail du cuir, marchand généraliste | 50 c, variable |
| 4399 | Wooden Stock | ingénierie, marchand généraliste | 2 s |
| 4400 | Heavy Stock | ingénierie, marchand généraliste | 20 s |
| 10647 | Engineer's Ink | ingénierie | 20 s |
| 10648 | Blank Parchment | ingénierie | 5 s |
| 2678 | Mild Spices | cuisine, marchand généraliste | 2 c par unité; lot de 5 à 10 c |
| 2692 | Hot Spices | cuisine, marchand généraliste | 40 c, variable |
| 3713 | Soothing Spices | cuisine, marchand généraliste | 1 s 60 c, variable |
| 10284 | Simple Flour | cuisine, marchand généraliste | 2 s, variable |
| 159 | Refreshing Spring Water (Eau de source) | cuisine | 25 c, variable |
| 3371 | Empty Vial | alchimie, marchand généraliste | 4 c par unité; lot de 5 à 20 c, variable |
| 3372 | Leaded Vial | alchimie, marchand généraliste | 40 c par unité; lot de 5 à 2 s, variable |
| 8925 | Crystal Vial | alchimie, marchand généraliste | 5 s par unité; lot de 5 à 25 s, variable |
| 18256 | Imbued Vial | alchimie | 54 s par unité; lot de 5 à 2 g 70 s, variable |

## Éléments écartés

- **Rough Blasting Powder** et **Coarse Blasting Powder** : les observations Forever consultées indiquent des stocks limités; aucun contournement du compteur de possession.
- **Tout objet visible uniquement chez Reagent Bot, Repair Bot, Vendor-Tron, ou un fournisseur particulier/conditionnel** : exclu tant qu'un fournisseur ordinaire accessible à stock illimité n'est pas lui-même confirmé.
- **Objets vendus contre réputation, monnaie spéciale, objet d'échange, quête ou déblocage** : exclus. Le cas d'un composant également vendu par un fournisseur ordinaire ne peut être retenu que sur la preuve indépendante de ce vendeur ordinaire.
- **Composants de pêche et d'enchantement sans fournisseur ordinaire de métier confirmé dans les relevés examinés** : non ajoutés. Une eau consommée par le Secourisme n'est classée que sur les vendeurs de cuisine réellement identifiés; la catégorie n'est pas déduite du métier consommateur.

La page WoW Forever comporte des erreurs de vendeurs signalées par des joueurs pour certains composants, par exemple Crystal Vial. L'entrée 8925 n'est retenue que sur les observations d'un fournisseur d'alchimie et de marchands généralistes; aucun vendeur contesté n'est utilisé comme preuve.

## Prix et interface

Les catégories françaises sont des traductions fonctionnelles des titres de vendeurs observés (Tailoring Supplies, Leatherworking Supplies, Blacksmithing Supplies, Engineering Supplies, Alchemy Supplies et Cooking Supplies). La table n'affirme pas que tous les intitulés français exacts du client sont identiques; vérifier les libellés en jeu.

Les pièces utilisent les textures natives `Interface\\MoneyFrame\\UI-GoldIcon`, `UI-SilverIcon` et `UI-CopperIcon`. La ligne de composant reste distincte des quantités réellement possédées. Si le prix unitaire n'est pas entier ou fiable, seule la disponibilité et la catégorie réellement confirmée sont indiquées.

## Calcul et vérifications

Le calcul natif sac seul continue de servir de contrôle avant application de BarbaCraft. Le calcul virtuel traite uniquement les IDs retournés par la liste blanche comme capacité infinie; cette capacité est bornée à la demande du flot, jamais par un grand nombre arbitraire. Les autres composants continuent de borner le résultat par les quantités vérifiées des sacs, du sac de composants et de la banque.

L'icône fournisseur de la liste des recettes affiche le total des unités encore à acheter pour atteindre le maximum de fabrications permis par les autres composants. Son infobulle détaille chaque item. Un flot de coût minimal répartit les composants alternatifs et les stocks possédés sans double comptage. L'icône est masquée si aucun achat n'est requis. Une recette entièrement constituée de fournitures illimitées affiche `∞` comme potentiel de fabrication; son icône d'achat est masquée puisqu'aucun objectif fini d'achat ne peut être déduit des autres composants.

Le résumé du suivi « Métier » affiche maintenant le même potentiel sacs + sac de composants + banque vérifiée + fournitures éligibles. Ses lignes de composants continuent d'indiquer les quantités réellement possédées et l'état d'accomplissement natif de Blizzard reste inchangé.

Les tests hors jeu sont lancés par `lua tests\\TestVendorSupplies.lua`; la syntaxe est contrôlée par `luac -p` sur les modules et le script de test. L'interface, le rechargement lors d'un changement de recette et les noms de catégorie nécessitent une validation en jeu sur le build 1.60.1.71346.
