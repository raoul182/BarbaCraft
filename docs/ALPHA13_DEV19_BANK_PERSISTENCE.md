# BarbaCraft 0.5.0-alpha13-dev.19 — persistance bancaire

## États d'un relevé

`Bank.lua` garde désormais deux faits séparés : `snapshotValid` indique si une lecture complète fiable existe, tandis que `sessionVerified` indique si une lecture complète a réussi dans la session Lua actuelle.

- `verified` : dernier scan complet réussi depuis la connexion ou le `/reload` actuel.
- `remembered` : dernier scan complet réussi lors d'une session précédente. Les quantités et la date restent utilisables, mais les vues les signalent comme estimées.
- `unknown` : aucun snapshot fiable. Les inventaires consommateurs ne reçoivent pas de stock bancaire.

Les événements de banque déclenchent un scan sans invalider d'abord le snapshot. Un refus d'accès, une API manquante, un onglet non déterminé ou une lecture de slot échouée ne change ni les quantités ni l'heure de la dernière lecture complète. Un scan complet avec zéro objet est, au contraire, un snapshot vide valide.

## Identité et migration

Le propriétaire est calculé à partir du nom, du royaume normalisé (avec repli sur le royaume client) et du GUID. Une partition portant une autre identité est réinitialisée; les autres clés de `BarbaCraftDB` sont conservées. Les anciennes données `known=true` migrent. Les données laissées par l'ancien invalidateur (`known=false`, table de quantités et date de vérification) sont également récupérées. Une table ancienne dont le `characterKey` contredit le personnage courant n'est pas réutilisée sans propriétaire explicite.

Les SavedVariables sont déclarées par personnage dans le TOC; l'identité inclut aussi le royaume pour se protéger d'une migration ou copie de fichier entre royaumes.

## Consommateurs et présentation

Les calculs continuent de lire les quantités via `GetVerifiedBankItemCounts`, conservé pour compatibilité interne mais désormais capable de retourner tout snapshot fiable, y compris mémorisé. La fusion sacs + banque est faite une seule fois par le plan existant. Les calculs de recettes, composants, achats fournisseur, commissions et caisses ne modifient pas les systèmes de fabrication Blizzard.

Quand une banque mémorisée augmente un potentiel de recette, l'unique compteur natif affiche `[~n]`. Le détail de composant affiche « Banque mémorisée » et « Total estimé »; le survol indique la date. Les infobulles de banque et la page marchande indiquent également l'âge du snapshot.

## Validation et limites

27 suites Lua passent, y compris les scénarios d'absence de snapshot, snapshot vide, scan réussi, fermeture, `/reload`, banque inaccessible, migration legacy, changement de personnage/royaume et compteur augmenté par le snapshot. Les 53 fichiers Lua suivis passent une vérification de syntaxe LuaJIT.

Cette validation hors ligne ne prouve pas l'absence de taint ni ne simule les délais exacts de chargement des onglets bancaires du client Forever. La classification des états, la date visible, les compteurs `[~n]`, l'actualisation après reconnexion et le journal de taint doivent être vérifiés en jeu. La dev.19 n'est pas installée.
