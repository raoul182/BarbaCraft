# BarbaCraft 0.5.0-alpha13-dev.24.2

## Données de caisses

Les 30 caisses typées sont couvertes, avec le niveau requis, chaque lot alternatif complet et les quantités. Les alternatives restent des choix « OU » :

| Rang | Matières premières | Fabrications |
| --- | --- | --- |
| Apprenti | 248682–248685 | 248702–248704 |
| Compagnon | 248686–248689 | 248705–248707 |
| Expert | 248690–248694 | 248708–248710 |
| Artisan | 248695–248699 | 248711–248713 |

Les identifiants 248700–248701 restent des trous et ne sont pas inventés. Le 248549 générique conserve son état non classé, car aucune relation fiable ne le rattache à une de ces 30 fiches.

Les 15 objets 248765–248779 sont tous reconnus comme caisses scellées et « Déjà remplie » : apprenti, compagnon, expert, artisan et élite dans les qualités commune, inhabituelle et rare. L'infobulle confirme la destination au représentant commercial de la faction. Aucun niveau, récompense ou autre condition n'est déduit.

Les sources relient le résultat rempli au même rang. La qualité exacte générée par l'utilisation d'une caisse vide n'est pas établie; le modèle expose donc les trois variantes scellées du rang sans en choisir une. Sans relevé de l'objet observé par le joueur, le spécifique ID de sa « Caisse d'expert scellée » ne peut pas être distingué entre 248767, 248772 et 248777; les trois sont désormais classés correctement.

La caisse « Textiles de compagnon » 248688 est un conflit vérifié : ForeverDB et ForeverChanges pour le client 1.60.1.71542 donnent 20 étoffes de laine, 40 étoffes de soie ou 20 cuirs moyens; un ancien relevé local était à 40 étoffes de laine. La version actuelle suit les données du client recoupées.

## Commissions

Le catalogue des relations directes contient 150 commissions distinctes. Les 150 relations mènent à un produit demandé unique. 149 se résolvent aussi vers une recette Forever unique; une relation demeure ambiguë entre plusieurs recettes et n'obtient aucun composant conjectural.

Les composants d'affichage et l'estimation de préparation partagent le résolveur commission → produit → recette. Le badge de commission utilise une autre mesure explicite : quantité du produit demandé déjà disponible dans les sacs et la banque vérifiée, réservée entre commandes pour éviter qu'un même stock compte deux fois. Il est plafonné au nombre de commissions possédées et ne prouve pas l'éligibilité de quête. Les recettes non apprises ne sont pas réputées fabricables. Une enveloppe scellée non ouverte n'est jamais comptée.

## Titre natif

Le miroir public du code Blizzard Forever `Gethe/wow-ui-source`, branche `forever`, montre dans `Blizzard_ProfessionsFrame.lua` que `TRADE_SKILL_NAME_UPDATE` appelle `ProfessionsMixin:Refresh()`, que les changements de liste passent aussi par `SetProfessionInfo()` puis `Refresh()`, et que `Refresh()` écrit le titre et le portrait de métier. BarbaCraft applique donc un post-hook unique à `Refresh()` et rétablit l'identité marchande uniquement tant que sa page est affichée. Aucun ticker, `OnUpdate` ou boucle n'est utilisé.

## Sources et limites

- [ForeverDB — Merchant's Favor, toutes les caisses et leurs lots](https://foreverdb.net/merchants-favor), relevé du client et des fournitures Forever. Les lignes 85–114 listent les 30 caisses, niveaux et quantités.
- [TheWoWDB — guide Merchant's Favor](https://thewowdb.com/wow-forever/guides/merchants-favor/), recoupement complet des catégories et lots. La valeur de laine pour 248688 a été écartée au profit de l'enregistrement client plus récent.
- [ForeverDB — caisse Textiles de compagnon 248688](https://foreverdb.net/item/248688-waylaid-crate-journeyman-textiles), données du client 1.60.1.71542.
- [Forever Guide — Textiles d'expert 248693](https://guide.wow4ever.se/en/items/248693), recoupement de l'ID, du niveau et des alternatives.
- [Method — guide des caisses et de la Faveur marchande](https://www.method.gg/wow-forever/how-to-get-waylaid-crates-and-merchants-favor-in-wow-forever), fonctionnement par lot unique et remise.
- [Blizzard Interface Code — ProfessionsFrame.lua, miroir Forever](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsFrame.lua).

Les guides établissent des faits catalogue mais ne remplacent pas le client pour un résultat de qualité précis. Les tests Lua ne valident pas le rendu, la sélection en jeu, ni l'absence de taint réelle.
