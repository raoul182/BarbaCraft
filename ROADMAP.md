# Feuille de route — analyse des composants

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
