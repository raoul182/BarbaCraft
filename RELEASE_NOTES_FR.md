# BarbaCraft 0.5.0-alpha13-dev.24.5

Préversion de développement. Validation en jeu en attente.

- Recettes non apprises : insertion d'identifiants confirmés dans les catégories natives, y compris les catégories absentes, avec nom barré. Les recettes sans données natives suffisantes restent exclues. Les filtres restrictifs, la recherche, le combat et les listes externes ne sont pas enrichis.
- Compteurs : [n] immédiat, (n) total potentiel après récupération ou achat, sans double comptage. Le suivi indépendant suit la même convention.
- Commissions : composants et fabrications masqués quand le métier est confirmé non pratiqué. Les objets demandés et les livraisons restent visibles.
- Pêche : bouchon exclu, banc 572928 et prise 251524 corroborés, aucun taux ajouté. Les autres bancs restent à documenter.
- 36 suites Lua réussies. Vérifier en jeu la sélection, la provenance, l'apprentissage, les stocks, les commissions, les infobulles et le Lua Taint.
# BarbaCraft 0.5.0-alpha13-dev.24.4

### Corrections

- Les noms de recettes et d'entrées marchandes ne déclenchent plus de tooltip personnalisé au survol; l'interface native et ses clics restent prioritaires.
- Les recettes apprises relevées par un scan complet peuvent compléter le graphe des fabrications intermédiaires quand rendement et composants sont connus. Les alternatives sont conservées et toute donnée manquante reste incertaine.
- Une première observation de pêche Forever documentée affiche les prises de l'objet 35591 à Hurlevent, sans présenter les fréquences observées comme des probabilités.

### Limites

- Forever/Camelot réinitialise son filtre natif des recettes non apprises pendant la construction des listes. BarbaCraft ne force pas ce filtre; une ligne non apprise reste barrée quand le fournisseur natif l'expose.
- Les observations de pêche concernent un seul objet, une seule zone et trois prises; les taux, autres bancs et autres zones ne sont pas établis.
- Les 35 suites Lua réussissent. Le rendu, les tooltips en jeu et l'absence de Lua Taint doivent encore être validés dans le client.

# BarbaCraft 0.5.0-alpha13-dev.23

## Correctifs et compléments

- Ajout de cases « connus / non appris » au menu Filtrer Blizzard et mémorisation par personnage et contexte; le reset du constructeur Camelot est contrecarré après la construction de liste sans remplacer les fonctions Blizzard.
- Catalogue du Feu de camp étendu aux 12 métiers, aux rangs documentés, aux postes de cuisine indépendants, au tri décroissant des rangs, à la recherche, aux catégories repliables et au chargement différé des noms d’objets.
- Correction de l’icône latérale du Feu de camp et suppression de l’ajout en double du texte de provenance.
- Les caisses scellées confirmées n’affichent plus d’exigences de remplissage.
- Les catégories marchandes vides sont masquées et leurs titres s’adaptent à leur largeur. Les quatre variantes scellées confirmées sont routées à la livraison; une quantité détenue en banque est signalée comme à récupérer.
- La Ceinture de l’étoile distingue une recette explicitement non apprise d’une réponse de recette indisponible.
- Le mécanisme de création du paquet vérifie toujours la présence du TOC, de ses références et des ressources requises; TOC/Core.lua sont synchronisés sur dev.23.

## Validation

Les 32 suites Lua passent, ainsi que le test obligatoire de structure du paquet, les contrôles de syntaxe Lua 5.1 et `git diff --check`. Les interactions de menu, la persistance après reload, les noms de recettes, la navigation et les dimensions restent à confirmer sur le client Forever 1.60.1.71619. L’absence de Lua Taint n’est pas déclarée avant ce test.
# BarbaCraft 0.5.0-alpha13-dev.24.3

## Correctifs et compléments

- Corrige le composant Textile d’expert : 40 Étoffes de laine (4338) ou 20 Cuirs lourds (4234).
- Ajoute les infobulles natives aux lignes de recettes qui exposent un objet de sortie, avec un repli explicite pour les techniques sans sortie connue.
- Rend les marqueurs marchands navigables vers les entrées possédées, avec sélection si plusieurs entrées correspondent; les infobulles affichent uniquement les noms.
- Préserve les interactions de lien et de prévisualisation de WoW dans les lignes marchandes et conserve Alt + clic gauche pour les détails BarbaCraft.
- Supprime les détails répétés des infobulles de composants marchands au profit des infobulles natives enrichies par les addons compatibles.
- Agrandit le marqueur de transmogrification à 150 % dans l’espace vertical existant et affiche les quantités à stock bancaire mémorisé sous la forme `(n)`. Les quantités confirmées restent `[n]`.

## Validation

Les 34 suites Lua et la syntaxe des 26 fichiers Lua passent sous LuaJIT compatible Lua 5.1. Le paquet contient 30 entrées validées et son manifeste SHA-256 est cohérent. Les infobulles natives, les états visuels, les interactions avec les autres addons et l’absence de Lua Taint restent à confirmer en jeu.

---

# BarbaCraft 0.5.0-alpha13-dev.24.2

## Correctifs

- Complète les 30 caisses Forever avec leurs alternatives exclusives et leurs quantités. La correspondance avec le rang scellé est conservée; la qualité exacte du résultat reste inconnue quand elle n'est pas établie.
- Reconnaît les 15 variantes scellées comme déjà remplies et sans composants à afficher, avec la destination confirmée « représentant commercial de votre faction ».
- Fait utiliser aux calculs de commissions la même relation numérique vérifiée que l'affichage des composants. Les objets demandés disponibles alimentent un compteur matériel distinct de l'éligibilité à la livraison; aucune enveloppe non ouverte n'est comptée.
- Corrige la remise à jour du titre par le `Refresh()` natif après `TRADE_SKILL_NAME_UPDATE`, avec un unique post-hook conditionnel et sans polling.
- Raccourcit les indications d'incertitude sans confondre stock, préparation et livraison.

## Validation

34 suites Lua, syntaxe Lua 5.1, structure de paquet, cohérence TOC/Core et empreintes SHA-256 vérifiés. L'affichage réel et l'absence de Lua Taint restent à valider en jeu.

---

# BarbaCraft 0.5.0-alpha13-dev.24.1

## Correctifs

- Supprime la réactivation répétée du filtre natif « techniques non apprises », qui était réinitialisé par Forever à chaque génération de liste. Le trait de réutilisation reste appliqué aux lignes non apprises exposées par l’API; si le fournisseur ne les expose pas, BarbaCraft ne force plus leur apparition.
- Limite l’écriture du titre et du portrait aux transitions réelles entre la Réputation des marchands et une page native; les actualisations de stock et de recettes n’interviennent plus.
- Résout les commissions via leurs identifiants directs vérifiés, l’objet demandé et une recette unique du catalogue. Les composants restent accessibles même si la recette n’est pas apprise. Les cas ambigus restent inconnus.
- Garde les enveloppes non ouvertes et les caisses scellées hors de cette résolution.

## Validation

Les suites automatisées vérifient les filtres, les transitions, la sélection native et la résolution de relations. Le rendu, la stabilité des clics et le contrôle du Lua Taint nécessitent toujours une validation dans WoW Forever.

---

# BarbaCraft 0.5.0-alpha13-dev.24

- Retire la page Feu de camp et les préférences BarbaCraft des filtres d’apprentissage. Les équipements de campement restent dans les catégories natives de métiers.
- Affiche les techniques non apprises par le fournisseur natif des métiers et barre leur nom dans la ligne native. Le tri, la sélection et la fabricabilité restent contrôlés par Blizzard.
- Regroupe la réputation marchande en deux catégories. Les compteurs ne marquent que les caisses vérifiées comme déjà remplies et les commissions dont les objets demandés sont immédiatement disponibles.
- Une enveloppe de commission non ouverte n’est pas comptée comme prête à livrer. La Caisse d’expert scellée (248777) et les autres variantes vérifiées restent marquées comme déjà remplies.
- La validation visuelle et le contrôle du taint sur le client Forever restent à effectuer en jeu.
