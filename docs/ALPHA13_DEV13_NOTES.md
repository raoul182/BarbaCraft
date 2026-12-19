# BarbaCraft 0.5.0-alpha13-dev.13

## Changements repris

- La fenêtre Alt + clic affiche aux métiers pratiqués une indication de progression calculée avec le rang courant et les seuils de la recette. Les quatre seuils orange, jaune, vert et gris restent détaillés au survol. Les métiers non pratiqués gardent leur plage de compétence.
- Le panneau de droite dispose d'une barre Blizzard native. Les catégories longues se parcourent à la molette ou avec les flèches internes montrées au survol; trois recettes restent visibles par métier. Les barres inutiles se masquent quand le contenu tient dans la zone.
- La page Réputation des marchands occupe les véritables zones de la page Cuisine native : liste, recherche, défilement et panneau de détail. Elle réutilise les cadres et éléments visuels des métiers tout en gardant la Faveur marchande, la progression, les catégories, les compteurs, les données de livraison et les incertitudes.
- La page marchande ouvre les infobulles natives des objets par ID sur les lignes, icônes et composants identifiés. Les informations privées BarbaCraft sont ajoutées par `TooltipDataProcessor` après le rendu natif; la vue ne reconstruit pas les données Auctionator et ne dépend pas de cet addon. Les récompenses identifiées avec certitude sont elles aussi survolables.
- Les identifiants d’énumération de métiers sont convertis en skill-line IDs Forever avant stockage et fusion. Les relevés stables sont prioritaires sur les anciens alias. La fusion s’appuie sur `(skillLineID, recipeID)`, jamais sur le nom localisé.
- Les tests de la vue marchande vérifient maintenant ces ancrages natifs et les gabarits de recette et de composant, au lieu de supposer l'ancien panneau autonome.

## Audit global recettes et composants

- Script reproductible : `luajit tools/audit-recipe-component-duplicates.lua`.
- Catalogue 1.60.1.71346 : 12 métiers, 2 242 recettes, 7 358 liens vers 537 composants distincts. Doublons statiques : 0 identifiant de métier, 0 identité `(métier, recette)`, 0 ID de recette répété entre métiers, 0 lien composant-recette répété.
- Cause reproduite : un ancien relevé peut être conservé sous l’identifiant `Enum.Profession` (ex. `2`) tandis que le catalogue et les nouveaux relevés utilisent l’ID stable `TradeSkillLine` (ex. `165` pour Travail du cuir). La fusion par clé brute produisait deux groupes et deux copies de la recette 9070 pour le composant 7286. Le client Forever fournit la correspondance par `C_TradeSkillUI.GetProfessionSkillLineID`; le code canonise et regroupe avant indexation, puis conserve le relevé stable s’il existe.
- Comptage du cas démontré : 1 composant (`7286`), 1 paire d’identifiants de métier fusionnée (`2`/`165`) et 1 recette répétée dans l’index avant correction (`9070`). Après correction, une seule ligne métier et une seule recette apparaissent. Le snapshot SavedVariables consulté pour ce travail ne contenait aucun relevé de recettes, donc le nombre historique total de composants touchés dans cette session ne peut pas être reconstitué; l’audit statique couvre les 537 composants.
- Les recettes de noms identiques mais d’IDs distincts restent séparées. La présentation regroupe les recettes par ID stable; les infobulles classiques dédupliquent les icônes de métiers et regroupent les quêtes par nom/niveau sans supprimer les relations internes. Ces chemins sont couverts par les tests.
- Cas restant : les noms français ne figurent pas dans le catalogue statique; leur équivalence ne peut donc pas servir de clé d’audit. Les libellés et la progression client restent soumis à validation sur le client Forever.

## Contrôles effectués hors jeu

- Les 24 suites Lua passent sous LuaJIT.
- `RecipeTracker.lua` est identique à la référence publiée dev.12. Dans `Core.lua`, le seul changement par rapport à cette référence est la chaîne de version. Ces deux fichiers conservent le correctif de taint de la dev.10-taint.1.
- L’archive ZIP inclut 24 fichiers TOC, le TOC lui-même, la licence du catalogue et les deux fichiers Barlow Italic (police et OFL), soit 28 fichiers. Chaque entrée a été comparée au manifeste après compression.
- SHA-256 de l’archive : `3B3BD3589A03EF9F0E0369C6BB6B4B0AB7D265A535E6A794C60F6EEE0D0D5AB0`.

## À valider dans WoW Forever

- La mise en page de Réputation des marchands doit encore être comparée visuellement à Cuisine, notamment les dimensions, les séparateurs, les zones de recherche, les barres et le panneau de détail.
- Tester Alt + clic, le changement de métier et d'objet, le défilement global et par catégorie, les noms longs, les commandes au survol et l'affichage des plages de progression.
- En jeu, survoler une commission, une caisse, un composant alternatif et une récompense identifiée dans l’onglet marchand; vérifier l’actualisation asynchrone, l’enrichissement Auctionator sans duplication et la fermeture du tooltip au déplacement du curseur.
- Sur plusieurs objets utilisés par recettes, vérifier que les métiers pratiqués n’apparaissent qu’une fois et que des recettes distinctes de même nom restent listées séparément.
- Vérifier le journal de taint après les changements de niveau, de groupe, de quête et l'actualisation du suivi des objectifs. Les tests Lua ne prouvent pas l'absence de taint client.
- Les aperçus détourés des textures de commission et de caisse restent une amélioration graphique non intégrée. Les illustrations natives gardent leur fond et leur cadre.

## Déploiement

La dev.12 reste installée. Cette archive dev.13 est préparée localement pour les essais; elle n'est ni installée ni publiée.
