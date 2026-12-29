# BarbaCraft — état du projet

## Version actuelle

- Développement : `0.5.0-alpha13-dev.24.4` (préparation locale; non installée).
- Branche publiée : `codex-alpha13-dev24.4`, commit de code `adf814b0294ecbac5f6e0c17c7d7a638952672f9`, basé sur `b754b16a7f5dd11b264976103f963ba6d7fc9a53`.
- Compatibilité visée : WoW Forever 1.60.1.71619, interface 16001.
- Le ZIP source fourni a été vérifié byte à byte contre 125 objets Git du commit de base. Les travaux restent dans un espace isolé; l'installation active n'a pas été modifiée.

## Travail de la dev.24.4

- Retrait des tooltips BarbaCraft au survol du nom d'une recette ou d'une ligne marchande. Les clics, les tooltips natifs des composants/icônes et les marqueurs vérifiés sont conservés.
- Les scans complets de profession préservent les rendements connus. Les recettes explicitement apprises et disposant d'un schéma complet alimentent le graphe de fabrication intermédiaire des commissions. Les alternatives restent distinctes; les recettes non apprises et les rendements/schémas incomplets restent inconnus.
- Après `/reload`, un snapshot de profession complet, par personnage et pour le build courant, peut réamorcer ce graphe sans attendre qu'une ligne soit visible.
- Ajout d'observations de pêche limitées à l'objet 35591 à Hurlevent et aux trois prises attestées (6289, 6308, 6291). Les noms viennent du client et sont chargés de façon asynchrone; aucune probabilité n'est affichée.
- Aucun mécanisme ne force `SetShowUnlearned`. Le fournisseur Camelot de Forever réinitialise ce filtre pendant la construction de ses listes; BarbaCraft conserve le nom barré si une ligne non apprise est effectivement fournie, sans imposer de boucle de reconstruction.
- Détails, provenance et limites : [`docs/ALPHA13_DEV24_4_NOTES.md`](docs/ALPHA13_DEV24_4_NOTES.md).

## Validation de la dev.24.4

- 35 suites Lua réussies sous LuaJIT compatible Lua 5.1.
- Les contrôles de paquet, références TOC, ressources, versions, ZIP et manifeste sont exécutés avant publication; rendu, comportement réel et absence de Lua Taint restent à vérifier en jeu.
- ZIP local : `dist/BarbaCraft_0.5.0-alpha13-dev.24.4.zip`, SHA-256 `571FEE7B344D90238B57BEC08CAFED7208C83847A26035A1EC42514D47276E1A`, 31 fichiers; son manifeste couvre et vérifie chaque fichier.
- Publication GitHub terminée : [préversion 0.5.0-alpha13-dev.24.4](https://github.com/raoul182/BarbaCraft/releases/tag/0.5.0-alpha13-dev.24.4), tag pointant vers `64116949aa4c65dd4f8a03a4c908e3fc217fe638` sur `codex-alpha13-dev24.4`. Le commit de code `adf814b0294ecbac5f6e0c17c7d7a638952672f9` est son parent.
- Les deux assets de distribution sont publiés : ZIP SHA-256 `571FEE7B344D90238B57BEC08CAFED7208C83847A26035A1EC42514D47276E1A`; manifeste SHA-256 `0555788B36166D5428F272F72E463C4F535299A6E97E7B70B8482BD72C2D286B`. L'API GitHub confirme les mêmes digests. Aucune installation WoW effectuée.

## Source de départ isolée

- Archive source téléchargée par l'utilisateur : `BarbaCraft-codex-alpha13-dev24.3.zip`; SHA-256 `48B4D615633F272CD5FF455F3F1FC6FB40AC2C18F04413AA85668423545FAA52`.
- Les 125 fichiers contenus concordent avec les 125 Git blobs du commit de base; aucune source ni documentation n'a été reconstituée à la main.
- Le snapshot de distribution dev.24.3 conservé ailleurs avait 28/30 fichiers identiques; les deux fichiers de licence ne diffèrent que par les fins de ligne CRLF/LF.

## Historique antérieur

## Dev.24.3 précédente

- Développement : `0.5.0-alpha13-dev.24.3`.
- Branche de travail : `codex-alpha13-dev24.3`, basée sur la dev.24.2 publiée (`7f23de0c189262c7d48312431ef9e2f4038117a2`).
- Compatibilité visée : WoW Forever 1.60.1.71619, interface 16001.
- La dev.24.3 est installée dans `D:\World of Warcraft\_forever_\Interface\AddOns\BarbaCraft`; l’installation et la préservation des données sont vérifiées.

## Travail de la dev.24.3

- Corrige la caisse de textiles d’expert 248693 : 40 Étoffes de laine (4338), ou 20 Cuirs lourds (4234). L’ID 4339 correspond à une forme transformée et ne satisfait pas le lot documenté.
- Ajoute le survol des lignes de recettes avec l’infobulle native de l’objet produit, quand l’ID de sortie est connu. Les lignes sans sortie utilisable gardent un repli nom/état appris sans prétendre fournir une infobulle d’objet.
- Les marqueurs de commission et de caisse ouvrent les entrées possédées correspondantes; plusieurs résultats ouvrent un sélecteur. Les états de possession inconnus restent non cliquables et les infobulles n’ajoutent que les noms.
- Les lignes d’objets marchands conservent les interactions natives de liens et de prévisualisation; Alt + clic gauche reste associé aux détails BarbaCraft.
- Les infobulles des composants marchands utilisent le tooltip natif sans dupliquer les quantités, stocks, données de fournisseur ou date du relevé.
- Le marqueur de transmogrification est demandé à 150 % de sa taille antérieure, limité par la hauteur disponible; aucune hauteur de ligne n’est changée et la largeur réelle est réservée.
- Les compteurs de recette gardent leurs calculs et leur style : `[n]` reste confirmé, `(n)` désigne le potentiel reposant sur le relevé bancaire mémorisé. Les compteurs de livraison marchande ne changent pas.

## Validation

- Les 34 suites Lua, la syntaxe des 26 fichiers Lua, le paquet de 30 fichiers et le manifeste SHA-256 passent sous LuaJIT compatible Lua 5.1.
- L’exécutable Lua 5.1 natif n’a pas démarré sur cet hôte à cause d’un refus de repositionnement d’une DLL système; LuaJIT a été utilisé pour l’exécution compatible 5.1.
- Les 34 suites Lua passent sous LuaJIT compatible Lua 5.1; la syntaxe des 26 fichiers Lua est vérifiée. Le paquet de 30 fichiers passe les contrôles TOC, références, ressources et manifeste. La validation en jeu des infobulles, des clics modifiés, du rendu et de l’absence de Lua Taint reste nécessaire.
- Le mécanisme natif ne reçoit aucun timer de rafraîchissement ajouté; les changements de recette sont traités par les hooks de lignes et le cycle natif.

## Rapport de livraison et d’installation de la dev.24.3

- Branche publiée : `codex-alpha13-dev24.3`; commit de code vérifié avant ce relevé : `cc08dc071918c0dfbd13e2765368aaf70d86a40a`.
- ZIP local vérifié : `BarbaCraft_0.5.0-alpha13-dev.24.3.zip`; SHA-256 `D8353FE4FAA7F47ADD1BCD5E32D40074EF9A6B8E36FCB2CF26CD5FCF76F8D7CE`. Le manifeste couvre exactement 30 fichiers.
- Installation effectuée après confirmation de fermeture de WoW dans `D:\World of Warcraft\_forever_\Interface\AddOns\BarbaCraft`. TOC et Core.lua indiquent tous deux `0.5.0-alpha13-dev.24.3`; les 30 empreintes installées concordent avec le manifeste.
- Sauvegarde restaurable de la dev.24.2 : `D:\World of Warcraft\_forever_\BarbaCraft_Backups\dev24.2_before_dev24.3_install_20261229_003843`. Elle comprend l’addon, tout le dossier WTF (SavedVariables et Config.wtf), Logs et Errors. Les fichiers de sauvegarde ont été comparés par SHA-256.
- Aucun autre addon n’a été modifié. La préversion GitHub, le tag et les assets ne sont pas publiés. Le code est présent sur la branche; la publication des assets reste bloquée dans le formulaire GitHub.
- Les tests automatisés sont réussis. L’affichage réel, les interactions et l’absence de Lua Taint restent à valider en jeu; l’installation ne vaut pas validation en jeu.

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

