# BarbaCraft 0.5.0-alpha13-dev.11

## Comparaison avec la maquette

Le gabarit à portrait de Forever fournit le cadre et la fermeture. La colonne de gauche résume l’objet, les stocks connus, les métiers et les autres usages. La colonne de droite présente les recettes et les autres usages en catégories repliables. Les recettes ont leur icône, leur nom et leur quantité à gauche, avec les véritables seuils de progression alignés à droite. Les valeurs illustratives de la maquette sont remplacées par les données du client et du catalogue vérifié.

Les panneaux sont dimensionnés en unités d’interface. Le rendu des bordures, des couleurs et des proportions reste à comparer en jeu. La ligne « Alt + clic gauche : plus d'infos. » est grise et précédée d’un espace. Elle utilise la police normale de l’infobulle. L’API d’ajout de ligne native consultée ne fournit ni police ni taille par ligne. [API GameTooltip:AddLine](https://warcraft.wiki.gg/wiki/API_GameTooltip_AddLine)

Les quantités et l’état d’apprentissage connus sont consultables au survol des recettes. Les noms de quête sont groupés par niveau et titre localisé. Une quête dont le titre est en chargement rejoint sa catégorie lorsqu’il est disponible. L’affichage regroupe les caisses par identifiant et conserve leurs quantités distinctes au survol. Le total de gauche est une borne inférieure si une source de stock reste inconnue.

## Postes et marqueurs de recette

Les postes suivent le compteur de recette. Les marqueurs d’utilisation sont regroupés à droite et la place est réservée avant de mesurer le nom. Le survol d’un poste montre son nom et son icône natifs. L’état `met` ne décide pas de son affichage.

Les 409 relations statiques du build 71427 proviennent de `SpellCastingRequirements.RequiresSpellFocus`. Les noms sont vérifiés dans `SpellFocusObject`, les icônes des objets dans `Item` et celles du feu de camp dans `SpellMisc`. Les exigences de type `SpellFocus` fournies par le client priment lorsqu’elles sont présentes. Les noms partagés par plusieurs types de poste, comme « Métier à tisser », demandent un identifiant confirmé. [Préconditions de sort](https://wago.tools/db2/SpellCastingRequirements?build=1.60.1.71427) · [API de Forever](https://wowaddons.gg/forever-api/C_TradeSkillUI)

Les illustrations du parchemin et de la caisse restent les textures natives appelées en jeu. Un fichier TGA 32 bits permettrait un détourage avec transparence, mais les conditions consultées ne donnent pas d’autorisation explicite de modifier et redistribuer ces ressources dans l’addon. Les aperçus détourés et leur intégration attendent cette autorisation. [Format TGA](https://warcraft.wiki.gg/wiki/TGA_files) · [Conditions Blizzard](https://www.blizzard.com/en-gb/legal/08b946df-660a-40e4-a072-1fbde65173b1/blizzard-end-user-license-agreement)

## Validation locale

Les 24 suites Lua passent. Le paquet vérifié contient 26 fichiers. Le suivi des recettes détaché d’ObjectiveTracker et le code des lignes de la dev.10-taint.1 ont les mêmes empreintes. Dans `Core.lua`, seul le numéro de version diffère. L’absence de taint, le défilement dans le client et le rendu final restent à valider en jeu.
