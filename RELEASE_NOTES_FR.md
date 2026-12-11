# BarbaCraft 0.5.0-alpha4 — préversion de test

Cette préversion regroupe des corrections de présentation du sixième onglet, améliore l'actualisation des comptes de sacs, intègre l'icône native d'achat marchand et ajoute une première planification de fabrications intermédiaires à partir des recettes apprises que le client expose effectivement.

Les données de commandes et caisses restent limitées aux fiches vérifiées. Le catalogue des recettes observées est volontairement incomplet : si une recette, une exigence ou une source d'inventaire n'est pas vérifiée, BarbaCraft affiche un état inconnu plutôt que de conclure à tort qu'une livraison est impossible.

La planification ne fabrique, n'achète et ne livre rien. Elle ne modifie pas les fichiers natifs de Blizzard et ne remplace jamais le compteur natif. Aucun correctif de Lua Taint n'est inclus, faute de cause démontrée.

Compatibilité visée : WoW Forever 1.60.1.71346. Les vérifications d'apparence et de comportement restent à effectuer en jeu avant toute installation.
