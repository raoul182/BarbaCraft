# BarbaCraft — état du projet

## Version actuelle

- Développement : `0.5.0-alpha13-dev.24.2`.
- Branche corrective : `codex-alpha13-dev24.2`, issue du commit publié dev.24.1 `5269bfcba22bf99e093d2b0133a7bbf3b85d72c6`.
- Compatibilité visée : WoW Forever 1.60.1.71619, interface 16001.
- La dev.24.2 n’est pas installée; la dev.24.1 reste la version active sur cet ordinateur.

## Travail de la dev.24.2

- Catalogue : les 30 caisses typées 248682–248699 et 248702–248713 sont désormais individuellement vérifiées avec niveaux, lots exclusifs, IDs et quantités. Le lot exact des 15 entrées manquantes est renseigné; les alternatives restent des bundles « OU ».
- Caisse remplie : tous les IDs scellés 248765–248779 sont traités comme déjà remplis, y compris les variantes communes, inhabituelles, rares et élite. La caisse d'expert peut donc être reconnue quelle que soit sa qualité. Aucune condition de livraison, récompense ou quantité de favor supplémentaire n'est inventée.
- Correspondance caisse vide → caisse scellée : le rang est conservé et les trois IDs de qualité scellée correspondants sont exposés comme variantes possibles; les sources disponibles ne prouvent pas quelle qualité exacte est générée pour chaque utilisation.
- Chiffres du catalogue marchand : 199 fiches indexées, 51 vérifiées, 148 candidates; 30/30 caisses vides ont un lot complet. Les 150 relations directes commission→objet sont résolues; 149 aboutissent à une recette unique et une reste ambiguë. La qualité de sortie des caisses n'est pas affirmée.
- Commissions : le résolveur direct vérifié fournit une demande effective aux calculs de préparation et d'affichage. Les quantités prêtes sont comptées séparément de l'éligibilité, plafonnées au stock de commandes et allouées sans double compte. Les enveloppes non ouvertes restent exclues.
- Titre : le code Blizzard Forever confirme que `TRADE_SKILL_NAME_UPDATE` lance `ProfessionsMixin:Refresh()`, qui réécrit le titre/portrait. Un post-hook sur `Refresh` resynchronise le header une fois après le cycle natif, seulement pendant l'affichage marchand, sans ticker.
- Les catégories marchandes demeurent Caisses détournées et Commissions d'artisanat; les calculs bancaires, les autres fonctions et les protections de taint de la base dev.24.1 sont conservés.

## Travail de la dev.24

- Retrait de l’onglet Feu de camp et de son module; les équipements de campement restent dans les catégories de recettes natives des métiers.
- Retrait du menu et des préférences de filtres d’apprentissage propres à BarbaCraft. Le fournisseur Blizzard et les autres filtres ne sont pas remplacés; les anciennes données sauvegardées ne sont ni lues, ni réécrites, ni supprimées.
- La réactivation répétée de `ShowUnlearned` est supprimée : le fournisseur Forever le réinitialise à chaque génération de liste. Les lignes non apprises que le fournisseur expose encore gardent le trait natif de BarbaCraft; l’addon ne force plus leur présence. Si le client ne fournit pas ces lignes, leur affichage et leur provenance restent limités par cette API.
- Le titre et le portrait de la réputation marchande ne sont modifiés qu’à la sélection de cette page, à son affichage alors qu’elle est déjà sélectionnée, ou au retour à une page native. Les actualisations de banque, sacs, monnaie et liste de recettes ne réécrivent plus l’en-tête.
- Les commissions sont résolues par les relations numériques directes vérifiées commission → objet → recette du catalogue Forever. Une recette unique affiche ses composants statiques même sans apprentissage observé. Les produits ou recettes ambigus restent sans composants déduits; les enveloppes non ouvertes et les caisses ne passent pas dans ce résolveur.
- La Réputation des marchands est ramenée à deux catégories : Caisses détournées et Commissions d’artisanat. Les compteurs ne s’affichent que pour les caisses vérifiées comme déjà remplies et les commissions avec une livraison immédiate calculée; les enveloppes scellées ne sont pas comptées comme prêtes.
- Les calculs communs de fabrication, sacs/banque, fournisseurs, infobulles, transmogrification, marqueurs de quête et protections hérités sont conservés.

## Validation

- Les 34 suites Lua passent sous LuaJIT compatible Lua 5.1, dont la couverture complète des 30 caisses et des 15 variantes scellées.
- Le paquet complet contient 30 fichiers : TOC, ses 26 références et les 3 ressources requises; manifeste SHA-256 et versions sont cohérents.
- La stabilité réelle du titre, les compteurs en jeu, les noms français en client et l’absence de Lua Taint restent à valider sur Forever. Les tests automatisés ne prouvent pas l’absence de taint client.

- Archive dev.24.1: `dist/BarbaCraft_0.5.0-alpha13-dev.24.1.zip`, SHA-256 `7DA51882264069572E08761DE44D853EFB1E300EC6FA291F392FF3E5E361D0C1`; package local vérifié. Branche `codex-alpha13-dev24.1`, tag `0.5.0-alpha13-dev.24.1` et préversion GitHub publiés avec ZIP et manifeste.

## Historique

### Dev.24.2

- Ajout de 15 fiches de caisses et validation explicite de tous les résultats scellés.
- Les préparations et compteurs de commissions utilisent désormais la relation directe vérifiée à la demande; l'éligibilité de remise reste une dimension séparée et l'allocation empêche le double compte.
- Le post-hook de `ProfessionsMixin:Refresh` corrige l'écrasement natif du titre/portrait après `TRADE_SKILL_NAME_UPDATE` sans rafraîchissement périodique.
- Ajout de tests de couverture, d'alternatives, de quantités, de caisses scellées, d'allocation de stock et de stabilité du titre.
- Détails des IDs, sources, lots, variantes scellées et limites : [`docs/ALPHA13_DEV24_2_NOTES.md`](docs/ALPHA13_DEV24_2_NOTES.md).

### Dev.24.1

- Suppression de l’écriture répétée du filtre natif des techniques non apprises et limitation des écritures du titre/portrait aux transitions de page.
- Résolution des demandes de commission depuis les associations numériques vérifiées; aucune correspondance par nom, recette ambiguë ou enveloppe scellée n’est acceptée.
- Tests ajoutés pour les transitions de titre, l’absence d’écriture du filtre, les relations directes et ambiguës, et la conservation des composants vérifiés des recettes non apprises.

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
