# BarbaCraft — état du projet

## Version

- Développement : `0.5.0-alpha13-dev.23`.
- Branche : `codex-alpha13-dev23`.
- Base : dev.22.1, commit `6290c18f496baf576c780489c2619d91019699f0`.
- Compatibilité visée : WoW Forever 1.60.1.71619, interface 16001.
- La dev.23 n’a pas été installée dans le jeu; rendu, comportement réel et absence de Lua Taint restent à confirmer en jeu.

## Travail de la dev.23

- Ajout post-hook de deux cases d’apprentissage dans le menu Filtrer Blizzard. L’état reste contrôlé par les API natives de métiers; les filtres de progression, de composants, d’emplacements et autres filtres Blizzard sont conservés.
- Préférences d’apprentissage mémorisées dans les SavedVariables par personnage, métier, ligne et onglet. Le reset « Par défaut » de Blizzard mémorise de nouveau les deux choix visibles. Un post-hook réapplique la préférence après le reset non appris de la variante Camelot.
- Catalogue du Feu de camp porté à 38 entrées : les trois rangs des 12 métiers plus les deux équipements de cuisine indépendants. Les rangs confirmés sont affichés du plus élevé au plus élémentaire.
- Les noms et les icônes de recettes de campement ont un repli lisible pendant le chargement des données d’objets. Les états appris, non appris et inconnus restent distincts.
- La page Feu de camp a un onglet avec icône, une recherche, un menu Filtrer, des catégories natives repliables, des lignes sélectionnables à hauteur variable et un panneau de détails déroulant. La provenance du plan non appris n’est ajoutée qu’une fois.
- Les catégories marchandes vides sont masquées; leurs en-têtes s’adaptent au retour à la ligne. Les quatre variantes de caisses scellées confirmées (248765, 248775, 248776, 248777) vont à la livraison et n’affichent ni préparations ni exigences de remplissage. Les unités prouvées en banque sont signalées comme à récupérer.
- La préparation d’une commission distingue une recette explicitement non apprise d’une réponse API indisponible. Pour la Ceinture de l’étoile (objet 4329, recette 3864, quête 94309), le nombre reste non vérifiable tant que l’état réel de la recette et les matériaux ne sont pas observés dans le client.

## Sources et limites

- Le comportement natif des métiers a été étudié dans le miroir Forever de Gethe/wow-ui-source, branche `forever`, commit `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`, build 1.60.1.71619.
- Le fichier Camelot remplace `Professions.SetupFilterMenu` sans appeler les deux filtres d’apprentissage du constructeur générique. Il appelle également `SetShowUnlearned(false)` à chaque génération de liste. Les hooks BarbaCraft sont post-appel et ne modifient pas les fonctions Blizzard.
- Les relations numériques des recettes de campement proviennent du catalogue Forever `1.60.1.71346` inclus au projet et sont recoupées avec les pages Forever de Wowhead. Le catalogue source est antérieur au build cible; l’API du client et les sorties locales doivent encore être vérifiées en jeu.
- Les sources de recettes, composants, rangs et conditions d’apprentissage restent incomplètes pour plusieurs entrées. Les inconnues ne sont pas remplacées par des faits supposés.
- Pour les commissions, une recette non apprise, une réponse API absente et un schéma incomplet ne sont pas équivalents; le cas de la Ceinture de l’étoile (objet 4329, recette 3864, quête 94309) reste à vérifier dans le client.
- Transmogrification, banque mémorisée, indicateurs, calculs et protections Taint restent hérités des versions précédentes; aucune validation nouvelle en jeu n’est affirmée.

## Tests

- Les 32 suites Lua passent avec Lua 5.1, y compris les contrôles d’empaquetage, filtres, caisses scellées, état d’apprentissage et distinction des erreurs de données de recette.
- La syntaxe des scripts Lua, les versions TOC/Core.lua et les empreintes des fichiers du paquet ont été vérifiées; `git diff --check` est propre.
- Les tests simulés ne valident pas la mise en page réelle ni l’absence de Taint dans WoW.

## Reprise du développement

1. Récupérer la branche `codex-alpha13-dev23` depuis GitHub.
2. Lire ce fichier, `docs/ALPHA13_DEV23_NOTES.md` et `CHANGELOG.md`.
3. Exécuter les suites Lua et la validation d’empaquetage avant tout commit ou paquet.
4. Conserver une référence Git identifiable pour chaque version; archiver le ZIP et le manifeste dans la préversion correspondante.
5. Ne pas traiter une préversion comme validée en jeu avant que le rendu, les calculs et l’absence de Taint aient été observés dans Forever.
