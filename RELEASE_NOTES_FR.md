# BarbaCraft 0.5.0-alpha5 - version de test

- Catalogue enrichi avec 12 identifiants individuellement documentés sur les 196 candidats ; les composants restent séparés en alternatives lorsqu'ils sont exclusifs.
- Ajout de huit fiches avec exigences connues et d'une commande d'artisan reliée à sa quête. Les restrictions de livraison non vérifiées gardent l'état `?`.
- Les caisses scellées sont traitées comme des remises directes, sans composants de remplissage inventés.
- Le planificateur récursif peut calculer le remplissage et les ressources, sans annoncer une livraison possible si les limites de quête restent inconnues.
- L'enquête taint ne conclut pas sur le changement de couche ni sur `RecipeTracker` : le journal disponible est antérieur à l'incident.
- Tests automatisés étendus. Installation de test en jeu nécessaire pour confirmer présentation, transitions de zone et absence de taint.

Compatibilité visée : WoW Forever 1.60.1.71346.

# BarbaCraft 0.5.0-alpha4.1 - correctif de test

Ce correctif initialise le sixième onglet à l’ouverture de la fenêtre des métiers à partir des événements de cycle de vie de l’interface. Il rétablit l’espacement intérieur de l’alpha3, ajoute un en-tête Réputation des marchands appartenant à BarbaCraft et ajuste la largeur du contenu défilant à l’espace disponible.

Les détails techniques d’identification et de provenance sont disponibles au survol de l’en-tête de la fiche. Les descriptions anglaises connues ont une traduction française ; les données de livraison qui ne sont pas vérifiées restent inconnues.

Les fonctionnalités de l’alpha4 sont conservées : planification récursive prudente, calculs d’achat, détection des objets possédés et icône fournisseur native. Aucun compteur Blizzard n’est remplacé, aucune fabrication/achat/livraison n’est automatisé, et aucune erreur n’est masquée.

Compatibilité visée : WoW Forever 1.60.1.71346. Version destinée à une validation visuelle progressive en jeu.
