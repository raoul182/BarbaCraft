# BarbaCraft 0.5.0-alpha12 — validation en jeu

État rapporté le 14 décembre 2026 pour WoW Forever 1.60.1.71346. Ces résultats couvrent les scénarios essayés et ne constituent pas une validation exhaustive.

## Scénarios confirmés

- Points d’exclamation de quête, tabards de commission et icônes de caisse visibles et cumulables.
- Ordre des marqueurs après le nom de recette et le compteur de fabrications; compteurs nuls masqués.
- Recherche et défilement des recettes; fonctionnement du filtre natif dans les essais rapportés.
- Calculs de fabrications potentielles et des fournitures à acheter corrects sur les recettes testées.
- Aucun marqueur commercial dans la liste Réputation des marchands.
- Commissions et caisses détectées en banque; inventaire bancaire conservé après `/reload`.
- Après `/reload`, commissions et caisses visibles sans ouverture préalable des sacs ou de la banque.
- Sélection maintenue lors des transferts; total de caisses possédées conservé; composants alternatifs présentés correctement.

## Défaut connu

Le survol des trois marqueurs commerciaux dans la liste des recettes n’ouvre aucune infobulle.

Autres observations à suivre : textes anglais résiduels, dont « Faction : Both factions »; informations du panneau Réputation parfois trop techniques; champs de récompenses, réputation et livraison incomplets.

## Tests en jeu restants

- Actualisation après fabrication.
- Remplissage des caisses.
- Livraison des caisses et des commissions.
- Surveillance des erreurs Lua et du taint.

## Orientations envisagées pour l’alpha13

Ces décisions sont consignées pour une version ultérieure; aucun travail alpha13 n’a commencé.

- Réparer les infobulles des marqueurs.
- Pour le point d’exclamation, afficher « Objectif de : » puis chaque quête sur sa propre ligne sous la forme `[Niveau de la quête] Nom français de la quête`.
- Masquer par défaut les quêtes exclusivement réservées à la faction adverse tout en conservant les données des deux factions.
- Maintenir les marqueurs indépendants du niveau, de la classe et de l’accomplissement personnel des quêtes.
- Poursuivre l’enrichissement des commissions et des caisses détournées.
- Corriger les traductions anglaises résiduelles.

Propositions restant à discuter : option pour afficher les quêtes de la faction adverse; couleurs natives de difficulté; tri par niveau; simplification du panneau Réputation; infobulles enrichies des tabards et des caisses.

Feuille de route conservée : indicateurs de transmogrification, enrichissement des onglets natifs des métiers de récolte, infobulles intelligentes des composants.
