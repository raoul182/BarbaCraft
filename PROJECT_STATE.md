# BarbaCraft — état du projet

## Livraison dev.24.5 et reprise sur un autre ordinateur

- Version `0.5.0-alpha13-dev.24.5`, branche publiée `codex-alpha13-dev24.5`, commit de code et tag `238b2aacd0ad340f4ac17c90ec14bccee3b5c1eb`, parent Git vérifié `1783c3e81dc5d18520758b9ce11f1df73e15ae5b` (état publié dev.24.4). L'arbre de 130 fichiers a été contrôlé contre le parent et les 24 fichiers modifiés ou ajoutés.
- Paquet de distribution : 32 fichiers, 28 références Lua, trois ressources et TOC. Les 36 suites Lua, la syntaxe des 28 fichiers runtime et la vérification intégrale du ZIP et du manifeste sont réussies.
- SHA-256 ZIP `FAE85E749E1F26C0E4D8BAA4FF0815B78078D254ED811FF5C799A86C78F5A9F7`. SHA-256 manifeste `6D8903F0AFA95E413338E28430D7807944FF1F47FFE958C93A31A5DA76A3F132`.
- [Préversion publiée](https://github.com/raoul182/BarbaCraft/releases/tag/0.5.0-alpha13-dev.24.5) avec les deux véritables assets. Le tag et les digests ont été vérifiés via l'API GitHub. Les deux fichiers ont été retéléchargés, leurs empreintes sont identiques aux originaux et la vérification des 32 fichiers contre le manifeste retéléchargé a réussi.
- Test prioritaire en jeu : ouvrir Travail du cuir, vérifier les recettes manquantes et catégories, sélectionner plusieurs recettes non apprises et consulter composants, résultat et provenance, apprendre une recette et constater l'actualisation. Vérifier la stabilité en défilement, changement de métier, filtres et combat. Si le client ne fournit pas les informations d'une technique absente, celle-ci reste exclue. L'extension du catalogue et des provenances via les sources externes reste à examiner si une lacune est identifiée.
- Vérifier ensuite les compteurs sacs/banque/fournisseur, les commissions pour les métiers absents et le banc 572928. Les autres bancs et les taux de capture restent non documentés. Les tests de compatibilité sont simulés et ne remplacent pas le rendu et le contrôle du Lua Taint sur le client Forever.
- Dev.24.4 reste installée. Les rapports locaux ci-dessous décrivent les étapes de développement antérieures à la livraison.

## Dev.24.5 — recettes non apprises

- L'adaptateur expérimental précédent excluait à tort tous les identifiants renvoyés par `GetAllRecipeIDs` et cherchait les enfants via une méthode inexistante. Le nouveau parcours utilise le catalogue par métier et `TreeNodeMixin:GetNodes`. Chaque candidat doit avoir un état explicitement non appris, une catégorie et un schéma natifs valides. Les rangs sont ramenés à la recette de base et une recette déjà présente est exclue.
- Le post-hook de la ScrollBox intervient à l'affectation du fournisseur natif, avant la sélection normale de `CraftingPage:Init`. L'insertion utilise les véritables nœuds de l'arbre, leur tri et leurs notifications. Les catégories manquantes sont créées seulement avec les informations natives, leur hiérarchie et leurs états de repli. Aucun remplacement supplémentaire du fournisseur ni réactivation de filtre n'est effectué. Chaque fournisseur est traité une seule fois.
- Le modèle natif de recette assure la sélection, la couleur, le panneau de schéma et la provenance, quand le client fournit ces informations. Les boutons natifs de fabrication restent régis par `recipeInfo.learned`. Le trait reprend la couleur du texte et disparaît lors du recyclage vers une recette apprise. La reconstruction native après apprentissage élimine la ligne injectée au profit de la ligne apprise. Les compteurs de fabrication de la dev.24.5 restent inchangés.
- La logique s'applique aux métiers pratiqués disposant d'un catalogue et des API nécessaires. Elle reste volontairement inactive en combat, sur les listes externes, les recherches, les filtres restrictifs et les vues minimisées. Les ID dont Forever ne renvoie pas explicitement les données de recette, catégorie ou schéma restent absents.
- Tests du fournisseur, des catégories manquantes, de la déduplication des rangs, de la sélection du modèle natif, de l'apprentissage, des filtres, du combat, de plusieurs métiers et de la couleur du trait. Les 36 suites Lua passent sous LuaJIT. Les tests simulent les contrats natifs : les clics, composants, résultat, provenance, tri visuel, performances et absence de Lua Taint restent à confirmer sur Forever. Aucun test automatisé ne peut prouver l'absence de contamination du client.
- Références : [génération Camelot](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Camelot/Blizzard_Professions.lua), [arbre natif](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXML/TreeListDataProvider.lua), [liste de recettes](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua), [panneau de fabrication](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsCrafting.lua), [schéma et provenance](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua).
- Les sources et le paquet sont accessibles dans la préversion dev.24.5 indiquée en tête de ce document.

## Dev.24.5 — infobulles de pêche

- L'objet `35591` est bien le bouchon invoqué par le sort Pêche (Wowhead Forever, sort `7732`). Les observations en eau libre à Hurlevent sont retirées des infobulles de bancs. La classification de wow-forever.gg comme banc n'est pas retenue pour cet objet.
- Le banc `572928` (School of Whimsyfin) et la prise `251524` sont corroborés par le catalogue Forever d'Icy Veins, les observations publiées dans le guide et les rapports Wowhead. Le catalogue interne contient déjà la recette de cuisine `1252566`, qui utilise `251524`. Aucun taux fiable disponible, donc aucun pourcentage importé.
- Sources : [sort Pêche](https://www.wowhead.com/forever/spell=7732/fishing), [bancs Forever](https://db.icy-veins.com/wow-forever/objects/fishing-pool/), [guide Whimsyfin](https://www.icy-veins.com/wow-forever/news/savory-whimsyfin-delight-turns-you-into-an-orc-in-wow-forever-even-in-combat/), [objet Whimsyfin](https://db.icy-veins.com/wow-forever/items/251524), [rapport Wowhead](https://www.wowhead.com/forever/item=251524/whimsyfin).
- Le rendu conserve l'en-tête natif, utilise des séparateurs fins, des prises blanches, des taux vérifiés alignés à droite et un classement décroissant. Les recettes associées proviennent du catalogue de cuisine et sont colorées selon les données personnelles fiables, barrées seulement si leur état non appris est établi. Enrichissement réservé aux pêcheurs. Les noms d'objets non chargés sont demandés au client et affichés lors d'une reconstruction ultérieure de l'infobulle, sans écriture asynchrone sur une infobulle recyclée.
- Les 36 suites Lua passent sous LuaJIT. Le tri, la déduplication, les exclusions, la présentation et la reconstruction sont couverts par des données de test isolées. Les autres bancs et taux restent à documenter. L'apparence des séparateurs et de la barre typographique ainsi que le comportement du client et le Lua Taint restent à valider en jeu.
- Modification intégrée au commit de code dev.24.5 publié.

## Dev.24.5 — commissions et métiers pratiqués

- Le panneau marchand masque les composants de fabrication, les préparations et les fabrications intermédiaires lorsqu'une association recette/métier est vérifiée et que la liste complète des métiers du personnage confirme son absence. Il conserve l'objet demandé, les quantités et la livraison, avec une mention adaptée au métier.
- Les professions illisibles ou les listes vides restent indéterminées. Les composants vérifiés restent consultables pour une recette non apprise ou une compétence insuffisante lorsque le métier est pratiqué. Les objets déjà acquis restent livrables selon les données disponibles.
- Tests de l'état des métiers, de la présentation des commissions et du cas d'un objet déjà acquis ajoutés. Les 36 suites Lua passent sous LuaJIT. Validation en jeu restante.
- Modification intégrée au commit de code dev.24.5 publié.

## Dev.24.5 — compteurs de fabrication

- Dans les listes de recettes et le suivi indépendant, `[n]` désigne les fabrications réalisables avec les composants portés et `(n)` le total potentiel après récupération en banque ou achat de fournitures ordinaires. Les quantités nulles et les totaux identiques sont omis. Le potentiel sans limite est affiché `(∞)`.
- Le plan de composants natif et la répartition des alternatives sont réutilisés pour les deux calculs. Les lignes explicitement non apprises ne présentent aucun compteur. Les compteurs de livraison marchande sont conservés.
- Les 36 suites Lua passent sous LuaJIT. Les tests de présentation couvrent notamment `[2] (8)`, la banque seule, les fournisseurs, les alternatives et les stocks inconnus. Le rendu en jeu et le comportement du client restent à vérifier.
- Modification intégrée au commit de code dev.24.5 publié.

## Référence historique dev.24.4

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
