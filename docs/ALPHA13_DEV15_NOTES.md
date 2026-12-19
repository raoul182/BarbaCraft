# BarbaCraft 0.5.0-alpha13-dev.15 — progression utile et lisibilité

## Base et sauvegarde

- La dev.14 active a été vérifiée avant édition : les 28 fichiers correspondaient au manifeste local dev.14.
- Point de restauration créé à partir de cette installation, sans changer les fichiers actifs : [archive dev.14](../dist/BarbaCraft_dev14_restore_before_dev15_20261218_124632_365.zip), SHA-256 `947D80465A1A59A1E8A26572EE159FACC2375F206BAC571AE80D1D88A864BE5D`, [manifeste de sauvegarde](../dist/BarbaCraft_dev14_restore_before_dev15_20261218_124632_365.zip.sha256.json).
- WoW n'était pas en cours d'exécution lors du contrôle initial. Aucun fichier actif n'a été changé dans cette étape.

## Synthèse Alt + clic

- La fenêtre ouvre désormais les métiers pratiqués en mode synthèse. Une phrase colorée indique le meilleur potentiel confirmé du composant. « Afficher les précisions » ouvre ensuite les recettes existantes; « Masquer les précisions » les replie. Le choix reste ouvert lors des actualisations et se réinitialise au changement de composant.
- Les niveaux de difficulté orange, jaune, vert et gris sont calculés à partir des seuils de la recette, du niveau réel dans le métier et du plafond actuel renvoyé par `GetProfessionInfo`.
- Seules les recettes confirmées comme apprises et accessibles alimentent une affirmation de progression. Un apprentissage ou des seuils inconnus rendent le résumé indéterminé. Les recettes non apprises et celles sous leur niveau requis sont séparées dans les précisions. Le tri privilégie le potentiel, puis l'accessibilité et le plus petit nombre d'unités.
- Les professions non pratiquées n'affichent plus un long catalogue de recettes. Le résumé indique simplement que le métier utilise le composant : le catalogue ne contient pas une table vérifiée des noms de rangs de compétence pour chaque métier et chaque extension, donc aucun rang n'est inventé.
- Un scan complet de la version courante remplace aussi les seuils statiques quand l'API renvoie `nil`; il ne conserve pas silencieusement les seuils du catalogue statique plus ancien. Les détails de seuils sont masqués si leur source correspond à un autre build. L'interface se rafraîchit après `SKILL_LINES_CHANGED`, `NEW_RECIPE_LEARNED` et la fin du scan asynchrone.

## Compteur natif et calcul des sacs

- Le message historique était déclenché dans `RecipeRows.lua` après deux lectures où le calcul BarbaCraft ne correspondait toujours pas à `C_TradeSkillUI.GetCraftableCount`. Le code gardait alors le compteur natif. L'ancien message n'enregistrait ni l'identifiant de recette, ni le nombre calculé, ni le nombre natif; les journaux fournis ne permettent donc pas d'attribuer cet incident à une recette précise.
- La cause de comparaison trop large a été corrigée : le calcul personnalisé ne se compare au client que pour les schémas simples pris en charge par `GetBagRecipePlan` (un objet unique par emplacement, quantité fixe). Les alternatives, quantités variables et schémas non pris en charge conservent le compteur natif sans déclencher un faux diagnostic. Un désaccord persistant sur un plan simple garde le compteur natif et rapporte maintenant l'ID et les deux valeurs.
- La correction ne peut pas prouver hors jeu que tout éventuel désaccord simple a disparu. Le prochain essai en jeu permettrait d'identifier précisément une anomalie résiduelle grâce au nouveau détail du message.

## Page Réputation des marchands

- Les gabarits natifs documentés en dev.14 restent utilisés pour les catégories, les lignes, la recherche, le défilement, l'icône de sortie et les emplacements de composants. Le mixin de fabrication Blizzard reste volontairement non instancié.
- Les quantités disponibles et requises apparaissent maintenant dans la colonne de nom sous la forme `disponible / requis × nom`; l'overlay numérique de l'icône de composant est masqué afin de laisser l'illustration native visible. Les marqueurs sacs, banque et fournisseur restent sous le nom.
- « À vérifier » a été remplacé par des descriptions précises des données manquantes : sacs, banque, composants ou conditions de livraison non confirmés.
- La maquette et l'absence de rupture visuelle ne peuvent pas être déclarées validées sans capture en jeu. Le rendu de cette version reste à vérifier dans Forever.

## Préservation, validation et limites

- `RecipeTracker.lua` n'a pas été modifié; le correctif de taint de la dev.10-taint.1 reste en place. Aucun `pcall` de masquage d'erreur ni changement Blizzard supplémentaire n'a été ajouté.
- Les 24 suites Lua passent sous LuaJIT. La vérification syntaxique porte sur tous les fichiers Lua distribués. `git diff --check` passe.
- Les tests vérifient les quatre niveaux de potentiel, le plafond, données d'apprentissage et seuils manquants, recettes inaccessibles/non apprises, tri, rafraîchissement, options de détail, structures à alternatives, et conservation du compteur natif.
- L'absence de taint réel et l'identité visuelle native restent à vérifier dans le client.
- Archive complète (28 fichiers), SHA-256 `DA04F97F8840F3FC40338ADCF5A19F60456817DC74B18599B5CC85531396C14C` : `dist/BarbaCraft_0.5.0-alpha13-dev.15.zip` et `dist/BarbaCraft_0.5.0-alpha13-dev.15.sha256.json`.
- Dev.15 préparée localement uniquement : aucune installation et aucune publication GitHub.
