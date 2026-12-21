# BarbaCraft 0.5.0-alpha13-dev.17

Les trois vues de progression (synthèse du composant, ordre des recettes, détail) partagent une évaluation. Le plafond de rang appris est distingué du seuil gris de la recette : une recette apprise encore colorée au rang 225/225 apparaît « Plafond de compétence atteint », bloquée jusqu'à l'apprentissage du rang supérieur; le bandage en soie réellement gris reste « Aucun gain ». Les données contradictoires ou inconnues ne deviennent pas des absences de progression.

Les détails emploient des libellés courts et, lorsque les seuils vérifiés concordent avec la difficulté courante, indiquent le rang actuel et le seuil de couleur suivant. La plage complète reste accessible au survol. Le métier 129 est affiché comme « Secourisme ».

Dans l'onglet Réputation des marchands, la texture native `common-insideframe` est ancrée aux limites du panneau et n'utilise plus sa taille d'atlas intrinsèque non contrainte, source de débordement possible.

Contrôles hors jeu : 26 suites Lua réussies. Le rendu, les calculs en client et l'absence de taint restent à vérifier en jeu. La dev.17 n'est pas installée automatiquement.
