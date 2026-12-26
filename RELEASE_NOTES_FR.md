# BarbaCraft 0.5.0-alpha13-dev.20
- Bois simple fourni par marchand généraliste et indication d'achat pour une fabrication lorsque les fournitures sont illimitées.
- Correction du rattachement de la Ceinture de l'étoile à sa recette; meilleure présentation des composants et de la banque mémorisée dans le panneau marchand.
- Collection d'apparences du compte : module expérimental **désactivé par défaut**; activation volontaire sur Forever 71619 uniquement via `/barbacrafttransmog on`. Aucun marqueur si données ambiguës, source collectée ou apparence déjà connue. Contrôle en jeu nécessaire.
- Banque mémorisée et isolement du tracker préservés.
29 suites Lua et syntaxe 57 Lua vérifiées sous Lua 5.4 hors jeu. Le rendu, les API de collection et le taint ne sont pas validés en jeu.

---

# BarbaCraft 0.5.0-alpha13-dev.20 — point de reprise

Le numéro de version est cohérent entre le fichier TOC et `Core.lua`. Les tests couvrent désormais cette cohérence et le recours aux exigences de postes de campement dynamiques sur le build Forever 1.60.1.71619. Les données statiques du build 1.60.1.71427 ne servent pas de repli sur le build 71619.

Les compteurs, l’interface des marchands, la persistance bancaire et les protections contre le Lua Taint restent inchangés par ce point de reprise. Les appels de collection d’apparences documentés dans le miroir Forever sont `AllowedWhenUntainted`; ce miroir correspond au build 1.60.1.71427 et ne permet pas de confirmer la portée compte/personnage sur le build 71619. Aucun état de transmogrification n’est encore présenté comme fiable. Validation en jeu nécessaire.

# BarbaCraft 0.5.0-alpha13-dev.17

Les trois vues de progression (synthèse du composant, ordre des recettes, détail) partagent une évaluation. Le plafond de rang appris est distingué du seuil gris de la recette : une recette apprise encore colorée au rang 225/225 apparaît « Plafond de compétence atteint », bloquée jusqu'à l'apprentissage du rang supérieur; le bandage en soie réellement gris reste « Aucun gain ». Les données contradictoires ou inconnues ne deviennent pas des absences de progression.

Les détails emploient des libellés courts et, lorsque les seuils vérifiés concordent avec la difficulté courante, indiquent le rang actuel et le seuil de couleur suivant. La plage complète reste accessible au survol. Le métier 129 est affiché comme « Secourisme ».

Dans l'onglet Réputation des marchands, la texture native `common-insideframe` est ancrée aux limites du panneau et n'utilise plus sa taille d'atlas intrinsèque non contrainte, source de débordement possible.

Contrôles hors jeu : 26 suites Lua réussies. Le rendu, les calculs en client et l'absence de taint restent à vérifier en jeu. La dev.17 n'est pas installée automatiquement.
# BarbaCraft 0.5.0-alpha13-dev.18

La page Réputation des marchands reprend le niveau de cadre et l'ornement `common-insideframe` du panneau natif. Ses panneaux gauche et droit sont ancrés explicitement dans la page et s'adaptent aux modes compact et développé sans agrandir la fenêtre. La liste se rétrécit en mode compact; le panneau droit conserve la marge réservée aux onglets natifs. Les fonds génériques noirs sont masqués et les deux panneaux sont alignés en bas. Aucun mixin de transaction ni contrôle de fabrication natif n'est instancié.

Le scan complet du personnage observé dans le client build 1.60.1.71542 contenait `learned`, `relativeDifficulty`, `canSkillUp` et `maxTrivialLevel`, mais pas les seuils orange, jaune et vert. La cause des progressions « indéterminées » était le traitement de `canSkillUp=true` comme une contradiction avec une difficulté recette grise. Forever expose ces deux informations séparément; la difficulté native de la recette fait foi. Les recettes connues qui sont grises sont désormais classées grises à 181/225.

Le catalogue statique reste issu du build 1.60.1.71346 et n'est pas présenté comme exact pour 71542. Les plages complètes orange, jaune et verte demeurent indisponibles lorsque le scan du client ne les fournit pas. Le Râtelier de tannage (recette 1263031, produit 279941) est bien indexé comme recette directe du Travail du cuir utilisant cinq Cuirs moyens.

Les formulations de métiers emploient désormais les identifiants de skill-line stables : 185 = Cuisine, 186 = Minage. La Cuisine ne peut plus être décrite comme du minage.

Vérifications hors jeu : 26 suites Lua, syntaxe Lua et intégrité du paquet. Le rendu effectif et le taint restent à vérifier dans le client.

Complément dev.18 : les caisses scellées d'apprenti (objet 248775) et d'expert (248777) sont classées « Déjà remplie » et indiquent le représentant de la faction, sans composants, préparations ou récompenses supposés. Pour la commission des Épaulières en cuir sauvage (264096), l'indétermination est distinguée d'un stock bancaire inconnu : la recette 10529 doit avoir été observée comme apprise pour certifier la fabrication. Les ancrages se recalculent aussi lors des changements de taille, de visibilité du schematic et de la liste native. Les anciens seuils de la Barre de cuivre (recette 2657) du build 71346 restent écartés sur le build 71542.
