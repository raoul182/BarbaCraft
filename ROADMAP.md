# Feuille de route — analyse des composants

## Dev.15 — synthèse de progression et lisibilité

1. Alt + clic résume par défaut le potentiel confirmé des métiers pratiqués et n'ouvre les recettes détaillées qu'à la demande. Les cas indéterminés restent neutres; les professions non pratiquées ne listent pas systématiquement leurs recettes.
2. Les données de seuils de l'API du build courant priment. Les plages d'un build différent sont masquées et les mises à jour de compétence/apprentissage rafraîchissent la fenêtre.
3. Le calcul du compteur personnalisé ne sert de contrôle que pour les schémas simples compatibles; le compteur Blizzard reste l'affichage de repli. La validation d'un éventuel désaccord résiduel requiert le prochain message avec ID et valeurs.
4. Les essais visuels comparatifs, les tests de banque/sacs dans le client, le taint et l'usage Alt + clic depuis les catégories marchandes restent à valider en jeu avant installation.

## Dev.14 — interface Réputation des marchands

1. Première étape : aligner uniquement la page marchande sur les gabarits natifs et améliorer la lisibilité de son panneau de détail. Les ajouts validés pour Alt + clic ne sont pas inclus dans cette étape.
2. Étape de validation séparée : conserver les évolutions Alt + clic déjà présentes en dev.13 (synthèse du composant, progression adaptée au métier courant, détail des plages au survol, catégories repliables, défilement global et par métier, trois recettes visibles) et vérifier leur non-régression en jeu. Ne pas les mélanger aux changements graphiques de la page marchande.
3. Avant installation : comparer Réputation des marchands à Cuisine dans le build cible, tester les noms longs, les alternatives et les caisses scellées, vérifier les infobulles natives/Auctionator et consulter le journal de taint.

## Alpha13 — noyau prudent

- Indexer par composant les recettes disponibles du métier ouvert, par lots, avec conservation locale par build.
- Afficher uniquement les associations positives vérifiées dans les infobulles; ne pas transformer une absence en preuve.
- Présenter les recettes et usages connus dans une fenêtre détaillée, sans altérer les actions natives.
- Garder l’icône Hôtel des ventes désactivée tant que la couverture négative n’est pas complète.

## Couverture fonctionnelle requise avant l’indicateur de revente

- Recenser tous les métiers et toutes les recettes du build, apprises et non apprises, avec les réactifs, quantités et seuils exacts.
- Reconstituer les chaînes indirectes et leurs alternatives sans double comptage.
- Relier les objectifs de quêtes, commissions et caisses aux besoins personnels du personnage.
- Détecter les apparences non collectionnées et confirmer les règles de liaison/vente à l’hôtel des ventes.
- Activer le conseil uniquement pour un objet vendable après analyse complète; sinon garder l’état indéterminé.

## Validation interface et performances

- Vérifier sacs, banque, hôtel des ventes, marchands, butin, liens de chat, récompenses de quête et métiers.
- Confirmer Alt + clic gauche après l’action native, préserver Maj + clic, et contrôler le taint.
- Mesurer le coût d’indexation par lots sur des machines modestes; aucun scan au survol.
- Tester les catégories repliables, le défilement indépendant, la limite de trois recettes visibles et les fenêtres réutilisées.

## Cas sentinelles

- Viande de loup rouge (12203), recettes de Cuisine et seuils orange/jaune/vert/gris du build exact.
- Composant partagé par plusieurs métiers, demande de quête, commission, caisse et recette indirecte.
- Professions non pratiquées, recette non apprise, apparence non collectionnée, objet lié/non vendable et données manquantes.
