# Changelog / Historique

## 0.5.0-alpha1

- Ajout d'une page de réputation des marchands isolée dans la fenêtre Forever.
- Ajout d'un résolveur conservateur qui maintient les disponibilités inconnues à l'état inconnu.
- Catalogue de production laissé vide jusqu'à vérification des objets, quêtes, récompenses et noms Forever.
- Ajout de tests sur le catalogue vérifié et les plafonds de livraison.

## 0.4.2-alpha5

- Amélioration de la disposition des composants dans la fenêtre des métiers.
- Ajustement des textes multilignes et des espacements de la grille.
- Préservation des quantités natives et des indicateurs BarbaCraft.

## 0.4.2-alpha4

- Restauration du libellé natif des quantités de composants.
- Résolution des noms destinés aux infobulles sans altérer le texte natif.

## 0.4.2-alpha3

- Nettoyage des préfixes numériques dans les noms d'infobulle.
- Ajustement de la largeur des indicateurs de composants.

## 0.4.2-alpha2

- Utilisation des noms localisés des objets dans les infobulles.
- Agrandissement des indicateurs de sac, banque et fournisseur.

## 0.4.2-alpha1

- Ajout des fournitures ordinaires confirmées via une liste blanche.
- Calcul des fabrications potentielles avec les inventaires vérifiés et protection des composants limitants.
## 0.5.0-alpha2

- Ajout du catalogue Forever des caisses de ravitaillement et des commandes d'artisan identifiées par leur ID.
- Récupération des noms localisés et des icônes depuis le client Forever.
- Maintien à l'état inconnu des exigences, plafonds, récompenses, factions et PNJ non vérifiés individuellement.
- Séparation des caisses à remplir, scellées et d'état générique inconnu.
- Réutilisation des lecteurs existants des sacs et de la banque vérifiée, avec actualisation sur les événements d'inventaire.
- Ajout de tests sur les plages d'ID, leurs lacunes, les variantes, les noms localisés et les données de banque inconnues.


## 0.5.0-alpha3

- Séparation stricte des 5 identifiants individuellement documentés et des 191 candidats de plage encore à vérifier.
- Ajout des exigences et alternatives sourcées pour les caisses 248682 et 248683 ; les autres conditions, récompenses et restrictions restent inconnues.
- Ajout du détail des composants dans la page autonome, avec alternatives exclusives, quantités sacs/banque/fournisseur, manque, prix vérifié et infobulles.
- Ajout d'un planificateur conservateur avec allocation sans double comptage ; aucune fabrication récursive en alpha3.
- Ajout d'un collecteur optionnel, inactif par défaut, à une requête d'objet à la fois, avec provenance, niveau de confiance et stockage séparé dans les SavedVariables.
- Ajout de tests sur la collecte asynchrone, la pause, les alternatives, les ressources partagées et les états inconnus.
