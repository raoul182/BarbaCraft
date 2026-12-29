# Changelog / Historique

## 0.5.0-alpha13-dev.24.5

- Complète les listes natives à partir du catalogue des recettes explicitement non apprises et des catégories confirmées. La sélection, le schéma et la provenance utilisent les mécanismes natifs.
- Distingue les fabrications immédiates [n] des fabrications potentielles (n), y compris le suivi indépendant.
- Masque les composants et fabrications des commissions relevant d'un métier dont l'absence est confirmée, tout en conservant l'objet demandé et la livraison.
- Exclut le bouchon de pêche 35591. Premier banc corroboré : 572928, prise 251524, sans taux inventé. Présentation réservée aux pêcheurs.
- 36 suites Lua réussies. Les essais sur Forever restent nécessaires, notamment pour l'insertion et la sélection natives, les infobulles et le Lua Taint.
## 0.5.0-alpha13-dev.24.4

- Retire les tooltips personnalisés au survol des noms de recettes et d'entrées marchandes; conserve les tooltips natifs des icônes de composants et les interactions existantes.
- Étend l'observation des recettes intermédiaires aux scans natifs complets par personnage : rendement produit, alternatives et slots requis sont conservés seulement quand les champs sont vérifiés.
- Ajoute trois prises observées pour l'objet de pêche 35591 à Hurlevent, affichées par post-call natif de tooltip et sans taux non étayé.
- L'affichage forcé des recettes non apprises reste limité par le fournisseur Forever/Camelot; aucune boucle de réactivation du filtre natif n'est réintroduite.
- 35 suites Lua réussies; validation en jeu et Lua Taint réel encore nécessaires.

# 0.5.0-alpha13-dev.24.3

- Corrige l’ID du lot Textile d’expert : 40 Étoffes de laine (4338), ou 20 Cuirs lourds (4234).
- Les infobulles de recettes utilisent les objets natifs quand leur sortie est connue; le survol de la ligne est raccordé sans boucle de rafraîchissement.
- Les marqueurs de commission et de caisse permettent d’ouvrir l’entrée marchande possédée; plusieurs entrées possédées ouvrent un sélecteur. Les infobulles restent limitées aux noms.
- Les clics modifiés sur les objets marchands préservent les interactions natives de liens et de prévisualisation; Alt + clic gauche reste réservé aux détails BarbaCraft.
- Les infobulles de composants marchands affichent l’infobulle native sans répéter les quantités, stocks ou détails fournisseur.
- L’icône de transmogrification est agrandie à 150 % dans la hauteur disponible, sans agrandir la ligne. Les stocks mémorisés utilisent `(n)`; les quantités confirmées restent `[n]`.
- Les modifications n’altèrent ni les calculs, ni les seuils de fiabilité, ni les compteurs de livraison marchande.

## Validation

Les 34 suites Lua, la syntaxe des 26 fichiers Lua, le paquet de 30 fichiers et le manifeste SHA-256 passent sous LuaJIT compatible Lua 5.1. Le client Forever doit encore valider le rendu, les clics modifiés et l’absence de Lua Taint.

---

# 0.5.0-alpha13-dev.24.2

- Complète les 30 entrées de caisses détournées avec leurs rangs, lots alternatifs, IDs de composants et quantités. Chaque relation au résultat scellé conserve le rang vérifié et laisse explicitement inconnue la qualité de sortie lorsque les données ne la fixent pas.
- Reconnaît les 15 variantes scellées (apprenti, compagnon, expert, artisan et élite; qualités communes, inhabituelles et rares) comme déjà remplies. Elles n'exposent ni composants ni préparations fictives; seul le destinataire faction-neutre confirmé est affiché.
- Alimente composants et estimation de préparation des commissions avec le même résolveur numérique direct commission → objet → recette. Le compteur séparé de disponibilité matérielle ne requiert pas une affirmation d'éligibilité de quête, plafonne au nombre de commissions possédées et réserve les objets pour éviter les doubles comptes; les enveloppes non ouvertes restent exclues.
- Le titre marchand est restauré après le `Refresh()` natif de `ProfessionsMixin`. Dans Forever, `TRADE_SKILL_NAME_UPDATE` appelle `Refresh()`, qui réécrit le titre et le portrait du métier. Un post-hook unique n'agit que si la page marchande est visible; aucune boucle ni réécriture sur les événements de stock.
- Simplifie les indications d'incertitude et conserve séparés matériaux disponibles, préparation, livraison immédiate et éligibilité non confirmée.
- 34 suites Lua, contrôles Lua 5.1, cohérence des versions, structure ZIP et manifeste SHA-256 vérifiés avant publication; la validation visuelle et le Lua Taint réel restent à confirmer en jeu.

# 0.5.0-alpha13-dev.24.1

- Retrait du mécanisme qui réactivait `ShowUnlearned` après chaque actualisation, en conflit avec le fournisseur Forever. Les lignes non apprises sont barrées seulement si le fournisseur natif les expose; la stabilité des lignes et leur sélection priment sur un forçage que l’API réinitialise.
- Réservation des modifications du titre et du portrait aux véritables transitions entre la page marchande et les pages natives.
- Résolution générale des commissions par les identifiants directs vérifiés commission → objet demandé → recette Forever. Les composants d’une recette connue peuvent s’afficher même si elle n’est pas apprise. Les relations multiples ou ambiguës restent inconnues.
- Enveloppes non ouvertes, caisses scellées et protections contre le taint restent séparées de cette résolution.

# 0.5.0-alpha13-dev.23

- Deux options d’apprentissage ajoutées au menu Filtrer natif après son assemblage Camelot; préférences enregistrées par personnage, métier, ligne et onglet, et réappliquées après le reset de fournisseur de données.
- Onglet Feu de camp étendu à 38 entrées candidates réparties sur les douze métiers; les rangs documentés sont triés du plus avancé au plus élémentaire. Le catalogue numérique de recettes reste issu de Forever 1.60.1.71346 et demande confirmation dans le client 71619.
- Correction de l’icône latérale du Feu de camp et du texte de provenance dupliqué. Les états appris, non appris et inconnus restent distincts.
- Catégories marchandes vides masquées et en-têtes à hauteur adaptée. Quatre identifiants de caisses scellées confirmés sont livrables sans calcul de remplissage; récupération en banque indiquée quand vérifiée.
- La Ceinture de l’étoile différencie une recette explicitement non apprise d’une réponse API indisponible. 32 suites Lua et contrôles d’empaquetage réussis; tests en jeu et Lua Taint restent à confirmer.

# 0.5.0-alpha13-dev.22.1

- Correctif d’empaquetage uniquement : l’archive inclut maintenant `BarbaCraft.toc`, tous ses fichiers référencés et les ressources requises. Le test obligatoire du paquet vérifie la structure, les versions et les empreintes; aucune fonctionnalité de l’addon ne change.

# 0.5.0-alpha13-dev.22

- Les cases natives Blizzard « techniques connues » et « techniques non apprises » restent les seules cases du menu Filtrer. BarbaCraft mémorise leurs états par personnage, métier et onglet natif; sans préférence, le défaut Forever affiche les deux ensembles.
- Les recettes non apprises conservent les catégories, l’ordre, la sélection et le texte de provenance fournis par Forever. Une ligne grise est barrée sans remplacer le nom natif; l’état indéterminé n’est jamais présenté comme non appris.
- Ajout de l’onglet Feu de camp avec navigation volontaire vers la recette native, filtres connus/non appris propres à l’onglet, compteurs et composants existants. La liste est partielle : 13 candidats du catalogue numérique 1.60.1.71346, validés à l’affichage contre les informations de recette du client; aucune chaîne d’amélioration non confirmée n’est affirmée.
- Réorganisation de l’onglet marchand dans l’ordre demandé : caisses à remplir, caisses scellées à livrer, commissions à réaliser, commissions à livrer. Une pile d’objets ne peut pas rendre plusieurs commissions prêtes simultanément; les objets présents uniquement en banque sont signalés comme à récupérer.
- Les enveloppes 262888, 262889 et 262890 sont des candidats fournis par le brief, affichés avec une instruction d’ouverture manuelle uniquement lorsqu’ils sont possédés. Leur contenu et leurs conditions restent inconnus; aucune ouverture automatique n’est faite.
- Banque mémorisée, fournitures, transmogrification expérimentale et surveillance du taint sont conservées. 32 suites Lua réussies; interface, filtres, transferts, fabrication et absence de taint restent à valider dans Forever.

# 0.5.0-alpha13-dev.21

- Collection d’apparences activée par défaut uniquement sur Forever 1.60.1.71619; l’état d’apparence prime sur l’état de source, afin de ne pas signaler comme manquants des objets partageant une apparence acquise. Contrôle du Lua Taint encore requis en jeu.
- Caisses scellées affichées comme déjà remplies avec le nombre possédé; leurs composants et préparations ne sont pas calculés. Ajout des trois alternatives de la caisse « Lingots d’apprenti » (20 cuivre, 20 étain ou 10 bronze), d’après le tooltip observé en jeu et recoupé avec Foreverhead.
- Eau de source ajoutée à la liste blanche comme fourniture ordinaire à stock illimité, avec prix de référence variable; fiole vide conservée.
- Indexeur de métiers : identifiants de recettes dédupliqués, résultat d’enregistrement contrôlé, compte rendu séparant recettes apprises et fiches conservées. Les changements d’onglet n’impriment plus de diagnostics; la commande de scan manuel garde son relevé.
- Page marchande : libellés repliables avec hauteur dynamique; résumé Alt + clic élargi pour le libellé de banque mémorisée. Banque mémorisée et isolation du tracker préservées.
- 29 suites Lua réussies sous Lua 5.1. Le rendu exact et le contrôle de taint demandent toujours une validation en jeu.

# 0.5.0-alpha13-dev.20

- Bois simple 4470 : fourniture ordinaire non limitante; prix non affirmé. Pour un potentiel illimité, les achats affichés correspondent à une fabrication.
- La Ceinture de l’étoile est reliée à la recette 3864; les commandes possédées peuvent interroger leur recette identifiée en lecture seule. Pas de fabrication présumée si la recette apprise ou le schéma restent inconnus.
- Panneau marchand : largeur des composants calculée sur le panneau, titre aligné en haut, hauteur des lignes mesurée, indicateurs 16 px et date bancaire abrégée.
- Transmogrification expérimentale pour le compte, désactivée par défaut, réservée au build 71619; aucune confirmation en jeu à ce stade.
- Banque mémorisée et correctif d’isolement du tracker conservés. 29 suites Lua et syntaxe 57 fichiers vérifiées hors jeu avec Lua 5.4.

# 0.5.0-alpha13-dev.19

- Les relevés bancaires sont maintenant conservés dans les SavedVariables avec un état explicite : vérifié durant la session, mémorisé d'une session précédente ou non vérifié. Un /reload restaure le relevé comme mémorisé; une banque inaccessible ou une lecture échouée ne remplace jamais le dernier relevé fiable.
- Les données de banque sont liées au personnage, au royaume et au GUID. La migration des anciens relevés récupère les snapshots horodatés même si l'ancien code avait mis `known` à faux; un changement d'identité ne réinitialise plus les autres champs de `BarbaCraftDB`.
- Les calculs existants continuent d'utiliser un seul inventaire combiné sacs + banque pour recettes, composants, fournisseurs, commissions et caisses. Les compteurs de recette qui augmentent grâce à une banque mémorisée prennent la forme `[~n]`, sans icône supplémentaire.
- Les détails de composants affichent « Banque mémorisée » et « Total estimé » avec la date du relevé. Les détails et infobulles de la page marchande distinguent également un relevé mémorisé.
- Tests hors ligne : 27/27 suites Lua réussies, dont première connexion, snapshot vide valide, fermeture, /reload, accès impossible, actualisation, migration et changement d'identité. Le taint réel et l'actualisation des données après connexion restent à valider sur le client; aucun mécanisme natif de fabrication n'est modifié.

# 0.5.0-alpha13-dev.17

- Cause de la contradiction au Secourisme : le plafond `skill >= skillCap` était classé gris avant la difficulté propre à la recette. Une recette apprise encore verte au rang 225/225 était donc présentée comme sans gain, contrairement au bandage épais en soie.
- Résumé, classement et détails reposent maintenant sur la même évaluation. L'état `capped` distingue un rang à entraîner d'une recette réellement grise. Les données inconnues ou contradictoires restent indéterminées.
- Les détails affichent des libellés courts et, lorsque les seuils vérifiés concordent avec la difficulté courante, le rang actuel et le seuil suivant. Les formulations ne garantissent pas une suite inconditionnelle de gains.
- Les métiers non pratiqués utilisent une phrase naturelle; le skill-line 129 est nommé Secourisme.
- L'ornement `common-insideframe` marchand est fixé aux limites du panneau et n'utilise plus la taille d'atlas non contrainte, cause probable du débordement visuel sans sélection.
- Tests hors jeu : 26/26 suites Lua et syntaxe des 53 fichiers; `git diff --check` propre. Validation visuelle et taint en jeu toujours nécessaires.

# 0.5.0-alpha13-dev.16
# Changelog / Historique

# 0.5.0-alpha13-dev.16

- Progression des métiers rétablie avec l'identité complète du build Forever. Les anciens relevés de build compatibles sont migrés sans effacer leur état; les seuils exacts du catalogue sont conservés quand l'API du client ne renvoie pas ces champs. Les données de repli Classic restent exclues.
- Les valeurs d'apprentissage et de progression absentes de l'API restent inconnues au lieu d'être transformées en « non appris ». La difficulté native du build courant reste utilisable quand les seuils détaillés ne sont pas fournis.
- Le résumé Alt + clic est plus lisible; les métiers non pratiqués gardent une synthèse neutre et proposent désormais les détails et plages numériques vérifiées. Les détails restent repliés par défaut et limités à trois lignes visibles avec défilement interne.
- La page Réputation affiche les quantités requises sans signe « × » et agrandit les indicateurs de stock à environ 115 %. Les caisses scellées restent séparées du calcul de préparation et de l'incertitude sur leur livraison.
- Les seuils restent inconnus lorsqu'ils ne sont pas vérifiés pour Forever. La correction de progression utilise les plages exactes du catalogue du build plutôt que de présenter les seuils Classic comme des données Forever.
- Validation locale : 26 suites Lua et syntaxe Lua 5.1 vérifiées. La validation visuelle et le contrôle du journal de taint dans le client restent à effectuer; dev16 n'est pas installée dans WoW.

# 0.5.0-alpha13-dev.15

- La fenêtre Alt + clic ouvre les métiers pratiqués en synthèse de progression. Les détails de recettes restent repliés par défaut et classés par potentiel confirmé; apprentissage, accessibilité, seuils et plafond sont pris en compte.
- Les affirmations orange/jaune/verte/grise ne s'appuient que sur les recettes apprises et accessibles. Les états inconnus restent explicites; les métiers non pratiqués affichent uniquement leur usage du composant faute de données de rang vérifiées.
- Les seuils de l'API du build courant remplacent explicitement les seuils statiques absents; les plages d'un build différent ne sont pas présentées comme actuelles. La synthèse se rafraîchit après compétence, recette apprise et fin du scan.
- Le calcul de stock n'est comparé à `GetCraftableCount` que pour les schémas simples et fixes comparables. Les cas à alternatives ou quantités variables conservent le compteur natif. Un écart simple futur inclut maintenant l'ID et les deux compteurs.
- Dans la page Réputation, disponibilité et quantité requise sont indiquées avant le nom du composant, sans chiffres superposés à son icône. Les messages d'incertitude nomment la donnée manquante.
- Point de restauration de la dev.14 active : `dist/BarbaCraft_dev14_restore_before_dev15_20261218_124632_365.zip`. Les 24 suites Lua passent. La validation visuelle et le contrôle de taint dans le client sont en attente.
- Archive préparée localement : `dist/BarbaCraft_0.5.0-alpha13-dev.15.zip` avec son manifeste SHA-256. Aucun déploiement ni publication.

# 0.5.0-alpha13-dev.14

- La page Réputation des marchands reprend les gabarits natifs des catégories de métiers et des lignes de recettes. La logique métier des recettes natives n'est pas appelée pour les commissions et les caisses.
- Les panneaux suivent le NineSlice natif, le fond de liste des métiers et l'ornement common-insideframe du panneau de schéma. L'arrière-plan thématique ajouté par BarbaCraft est retiré.
- Le champ de recherche sans filtre utilise toute la largeur disponible, avec les marges et la hauteur natives. Le titre du détail reprend les ancrages et la police du texte de sortie natif; sa largeur s'adapte aux noms longs.
- Les composants utilisent les emplacements natifs de 180 × 50, avec la quantité requise devant le nom et les indicateurs de sacs, banque et fournisseur conservés. Les alternatives restent séparées par « ou » sans se chevaucher.
- Le résumé, la livraison et les récompenses sont séparés. Les doublons d'informations de livraison et de niveau requis sont supprimés; les caisses scellées affichent « Déjà remplie » et leur admissibilité de livraison reste indépendante.
- Les lignes d'objets longues s'agrandissent au lieu d'être forcées dans une hauteur fixe. Le travail Alt + clic de la dev.13 est conservé et reste hors du périmètre de cette étape.
- Tests hors ligne : 24/24 suites Lua passées. La validation visuelle dans WoW Forever et le contrôle du journal de taint restent à effectuer avant toute installation.

# 0.5.0-alpha13-dev.13

- Les lignes d’objets de l’onglet marchand ouvrent les infobulles natives par ID. Les détails BarbaCraft sont ajoutés via TooltipDataProcessor après le rendu natif; Auctionator et les autres enrichisseurs gardent leur flux habituel, sans dépendance obligatoire.
- Les IDs de métiers sont canonisés vers les skill-line IDs Forever avant stockage et fusion. Un relevé stable actualisé prime sur les anciens alias; les recettes distinctes sont conservées par couple `(skillLineID, recipeID)`.
- Audit automatisé du catalogue : 2 242 recettes, 7 358 liens de composants, 537 composants uniques; aucune identité de recette ni relation composant-recette répétée dans le catalogue statique.

- Dans Alt + clic, les métiers pratiqués affichent une phrase de progression adaptée au rang actuel et au prochain seuil. Les quatre plages restent visibles au survol.
- La colonne de droite utilise la barre native des métiers. Les catégories longues se parcourent à la molette ou avec deux flèches visibles au survol. Les barres des colonnes se masquent lorsque leur contenu tient à l’écran.
- L’onglet Réputation des marchands reprend les zones natives de la page Cuisine pour la liste, la recherche, le défilement et le détail, tout en gardant les calculs et les données de livraison. Les tests de la vue utilisent désormais les gabarits natifs correspondants.

# 0.5.0-alpha13-dev.12

- Les infobulles classiques affichent les textures natives des commissions d’artisans et des caisses détournées avec leur cadre et leur fond d’origine.
- La fenêtre Alt + clic présente la progression possible au niveau courant du métier. Le survol donne le détail des plages de difficulté.
- Les infobulles de commissions et de caisses de la liste des recettes affichent uniquement les noms localisés. La possession reste utilisée pour la navigation.
- La mention du raccourci s’affiche en italique dans les infobulles compatibles.

# 0.5.0-alpha13-dev.11

- Fenêtre Alt + clic en deux colonnes. La synthèse distingue les stocks confirmés et la banque non vérifiée. Les recettes et les autres usages sont répartis en catégories repliables.
- Mention du raccourci dans les infobulles des objets pour lesquels BarbaCraft connaît une utilisation.
- Postes de campement vérifiés affichés après le compteur de recette. Les marqueurs d’utilisation et leurs infobulles sont alignés à droite.
- Correctif de taint de la dev.10-taint.1 conservé. Cette version est préparée pour validation hors connexion.

# 0.5.0-alpha13-dev.10

- Audit de l’index des objectifs de quête sur Forever 1.60.1.71427 et recoupement des anciennes relations avec les observations Forever de Questie. Les associations sans preuve suffisante sortent de l’affichage.
- Les trois vues partagent la même admission des demandes directes. Les liens indirects désignent le produit fabriqué dans Alt + clic, sans marqueur direct.
- Les infobulles d’objet affichent une ligne par quête directe avec le niveau, le nom localisé et la couleur native de difficulté. Un résultat de chargement peut déclencher une reconstruction native de l’infobulle active.

# 0.5.0-alpha13-dev.9

- Marqueurs de quête, de commission et de caisse harmonisés. La Faveur marchande garde son rôle d’icône d’onglet et de portrait.
- La liste de réputation affiche uniquement les préparations dont le stock vérifié permet d’établir un minimum positif. La livraison reste évaluée séparément.
- La caisse 248684 exige 40 étoffes de lin ou 20 cuirs légers et le niveau 10.

# 0.5.0-alpha13-dev.8

- Corrige le survol des recettes dans Alt + clic. Le booléen de retour à la ligne suit désormais l’opacité numérique dans `GameTooltip:SetText`.
- Réutilise le cadre à portrait, les ressources d’en-tête et de repli des listes, les textures de sélection des recettes et le cadre de la jauge de métier.
- Sépare les sections de commission et regroupe le stock, la quantité requise et le nom du composant sur la même ligne. Un stock incomplet ne suffit pas à établir zéro préparation.
- L’onglet et le portrait de la réputation utilisent la texture native de la Faveur marchande, monnaie 3402. La présentation des marqueurs de commission et de caisse reste distincte.

# 0.5.0-alpha13-dev.7

- Réputation des marchands : jauge au niveau du métier natif, rang et points dans la barre, recherche au-dessus de la liste, catégories marron et or, détail et composants dans le même défilement.
- La commission 264127 affiche l’objet demandé, sa recette confirmée dans le catalogue et le lieu de livraison. Les récompenses, le gain de réputation et l’admissibilité restent à confirmer.
- Alt + clic : bandeau fixe, fond opaque, icônes agrandies, fenêtres de trois recettes et sections qui se repositionnent au repli.
- Les cuirs ordinaires issus d’une conversion gardent leur classification. Les marqueurs de quête et de commission sont masqués dans les listes de métiers et le marqueur de caisse reste disponible.
- L’icône des demandes de commission utilise le livre natif. Deux propositions d’emblèmes transparents sont fournies séparément pour validation.

# 0.5.0-alpha13-dev.6

## Refonte et stabilisation

- La page Réputation des marchands reprend le fond natif `Profession-Background-Overview`, les cadres encastrés, la recherche Blizzard et des en-têtes de catégories sobres. La progression du personnage affiche le rang et les points dans le rang à partir des seuils natifs `C_Reputation.GetFactionDataByID` (Alliance 2586, Horde 2587); en l'absence de données, elle reste explicitement indisponible.
- Dans la fenêtre Alt+clic, les plages de progression sont uniquement numériques et colorées, l'état d'apprentissage est condensé et les métiers pratiqués passent avant les métiers du catalogue. Les panneaux de catégorie n'utilisent plus de bandeau doré.
- Aucun emblème de faction personnalisé n'est intégré. Les tabards carrés restent la ressource de repli déjà existante; le rendu final d'un emblème détouré attend une ressource native confirmée ou une validation artistique distincte.
- L'hôtel des ventes reste désactivé. Les fonctionnalités restent à valider visuellement et dans le client WoW Forever; aucun fichier actif du jeu n'a été modifié.
- Compatibilité : les 23 suites Lua existantes passent sous LuaJIT; les assertions de plages numériques et de progression native ont été renforcées dans les suites correspondantes.

# 0.5.0-alpha13-dev.5

## Corrections

- Les icônes de composants sont ajoutées à chaque reconstruction native d'une infobulle. WoW Forever relance les callbacks après avoir effacé les lignes lors de `TOOLTIP_DATA_UPDATE`; le marqueur d'affichage ne bloque donc plus leur restauration.
- Le scanner privilégie `ProfessionInfo.professionID`, l'identifiant stable de ligne de métier. Il ne traite plus `ProfessionInfo.profession` (enum) comme un identifiant de recette; son API de conversion sert de repli.
- Les marqueurs des listes de recettes sont supprimés pour les cuirs, plantes, minerais/pierres et ressources de cuisine classées comme composants d'artisanat. Les associations restent dans l'index et dans les infobulles.
- Le filtre des matières premières exclut désormais explicitement les produits fabriqués connus; le seul cas transformé encore filtré est la liste vérifiée des cuirs traités.
- La fenêtre Alt+clic ajoute des survols secondaires aux icônes de métiers, aux quêtes et aux caisses. Les quêtes adoptent le format `[niveau] nom` et la couleur native de difficulté; les clics sur commissions possédées naviguent directement vers leur entrée.
- La référence graphique a été inspectée en lecture seule : ForeverDungeonJournal ajoute une ligne `AddLine` de 14 px avec livre détouré, icône de quête, nom or et zone gris-beige. BarbaCraft n'en copie ni code ni données et reprend les conventions natives pour ses infobulles secondaires.
- Aucun emblème marchand transparent natif n'a été identifié dans les ressources locales/API consultées. Les tabards 262765/262764 restent des icônes carrées et ne constituent pas une solution conforme; aucune texture personnalisée n'est intégrée en attente de validation de la proposition graphique documentée.
- La fenêtre Alt+clic supprime le libellé technique, remplace les boutons de catégories par des signes compacts et ajuste leur hauteur au nombre de recettes visibles. Les informations d'apprentissage inconnues sont nommées explicitement.
- L'hôtel des ventes reste désactivé tant que la couverture reste incomplète.

## Vérification

- Couverture de compatibilité étendue aux reconstructions asynchrones, aux erreurs observées sous Forever, et au rattachement enum/ligne des métiers.
- Les 23 suites Lua existantes passent. Cette validation automatique ne remplace pas un contrôle visuel dans le client.

## 0.5.0-alpha13-dev.4

- Correction des infobulles sans icônes de métier : les professions non apprises ne fournissent pas toujours de texture via l’API. BarbaCraft conserve d’abord l’icône du client puis emploie les textures natives classiques connues en repli, y compris Dépeçage. Les marqueurs restent sur une seule ligne cumulative, sans doublons ni texte, et le conseil Hôtel des ventes reste désactivé.
- Correction du chargement des objets : `C_Item.GetItemInfo` est lu selon son retour natif en valeurs multiples, dont l’icône en dixième position. `GetItemNameByID`, la demande différée et `GET_ITEM_INFO_RECEIVED` alimentent l’affichage lorsque les données arrivent. Les réponses périmées ne modifient pas la sélection active et les requêtes partagées ne sont pas supprimées lors d’un changement d’objet.
- Les lignes de recette affichent les noms/icônes localisés après chargement, avec plages orange, jaune, verte et grise distinctes; les lignes restent triées de façon déterministe et trois sont visibles avant défilement indépendant.
- Les sections d’analyse et Réputation des marchands reprennent les cadres encastrés, barres de métier, polices, champ de recherche et surbrillance Blizzard. Les formulations joueur sont simplifiées; les identifiants et diagnostics restent dans la documentation.
- Ajout de traductions françaises confirmées pour les factions, zones et l’Éclaireur Raroul. Le catalogue conserve les 89 utilisations du cuir moyen, notamment la recette de Dépeçage 1262985 (3 composants); acquisition par dépeçage et consommation par recette restent des relations distinctes.
- Ajout de tests de retour tuple asynchrone, icône de cuir moyen avec API de texture indisponible, présence des cinq métiers, seuils, coexistence d’un autre callback d’infobulle et gabarits natifs. L’index tooltip met en cache les professions et demandes pour éviter de rescanner les recettes à chaque survol.
- Le dump public Forever disponible reste en 1.60.1.71346 face au client installé 1.60.1.71427; aucune différence postérieure n’est inventée. Les tests automatisés ne remplacent pas le rendu, taint ou raccourcis à vérifier en jeu.

## 0.5.0-alpha13-dev.3

- Ajout d’un catalogue numérique Forever issu de LibProfessionDB 1.10.2 (licence MIT), épinglé au DBC 1.60.1.71346 : 2 242 recettes visibles, 12 métiers, 7 358 liens composant-recette et 537 composants distincts. Les lignes sans produit gardent un produit inconnu; les sorts masqués par le client sont écartés.
- Fusion des liens globaux de recettes avec le scan local exact au build du client. L’ouverture d’un métier complète ses données et l’état appris; un catalogue d’un build antérieur ne marque jamais l’analyse comme exhaustive.
- Correction des sélections Alt + clic successives : la fenêtre reste unique, les fenêtres internes et lignes précédentes sont détachées, textes et icône d’en-tête sont réutilisés, et le défilement/état de catégorie revient à zéro pour chaque nouvel objet.
- Ajout de chargements asynchrones des noms et icônes d’objets, avec garde par génération et objet sélectionné; les réponses tardives ne peuvent plus repeupler une sélection récente.
- Affichage des noms d’objets localisés et couleurs de qualité lorsqu’ils sont disponibles dans le client; les seuils manquants demeurent inconnus. La liste garde trois lignes visibles par métier avec défilement propre à chaque catégorie et le défilement global.
- Les infobulles n’affichent des marqueurs quête, commission ou caisse que pour une demande directe. Le tabard des commissions utilise la même fonction que l’onglet Réputation.
- Préservation de l’observation passive `GLOBAL_MOUSE_UP`; Maj + clic gauche n’ouvre pas la fenêtre. Aucune action native de clic n’est annulée.
- L’index source annonce 2 189 niveaux de compétence connus sur 2 242; les quatre seuils sont présents dans la source pour 2 242 entrées. Les restrictions, sources d’apprentissage, noms détaillés des quêtes, versions postérieures au DBC 71346 et la couverture globale restent incomplets. L’icône Hôtel des ventes reste désactivée.
- Aucune couverture de données élargie n’est présentée comme une validation en jeu; voir `docs/ALPHA13_DEV3_DATA.md`.

## 0.5.0-alpha13-dev.2

- Remplacement de l’événement non pris en charge `PLAYER_SKILL_UPDATE` par `SKILL_LINES_CHANGED`; `NEW_RECIPE_LEARNED` reste l’événement de rafraîchissement à l’apprentissage d’une recette.
- Remplacement des scripts de tooltip supprimés `OnTooltipSetItem` / `OnTooltipCleared` par `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item)` et un `OnHide` natif uniquement pour réinitialiser le marqueur de déduplication.
- Le marqueur `__BarbaCraftComponentHook` n’est posé qu’après le retour de succès de `HookScript`; l’installation du callback TooltipDataProcessor n’est marquée qu’après son retour sans erreur.
- Alt + clic gauche identifie l’objet via `TooltipUtil.GetDisplayedItem`, observe `GLOBAL_MOUSE_UP` et ne bloque pas l’action native. Alt + Maj + clic gauche est laissé au raccourci natif, notamment l’insertion de lien.
- Ajout de deux suites de compatibilité qui reproduisent l’événement rejeté et le HookScript invalide, puis vérifient les API de remplacement, la déduplication, le marqueur et les raccourcis.
- Aucun changement visuel ou fonctionnel supplémentaire; l’icône Hôtel des ventes reste désactivée faute de couverture suffisante.

## 0.5.0-alpha13-dev.1

- Création d’un index inverse de recettes par composant, alimenté en lots depuis les API du client Forever lorsque le joueur ouvre une profession. Les entrées restent liées au build du client et sont stockées dans `BarbaCraftDB.componentUtility`.
- Ajout d’icônes d’usage aux infobulles natives GameTooltip et ItemRefTooltip, sans modifier leurs lignes natives. Les usages de recette, quêtes, commissions et caisses identifiés sont affichés sans espace réservé.
- Ajout d’une fenêtre de détail détachable avec recettes par métier, défilement indépendant limité à trois lignes visibles et état appris/non appris. Le gestionnaire Alt + clic gauche écoute `GLOBAL_MOUSE_UP` sans annuler l’événement natif; la validation des interactions en jeu reste à faire.
- Ajout d’un analyseur de chaîne indirecte et de trois états d’utilité. Le conseil de revente reste désactivé tant que les couvertures quêtes, commissions, caisses, apparences, recettes indirectes et vendabilité ne sont pas toutes confirmées.
- Le catalogue de l’alpha12 ne contient pas les seuils de métier ni les associations d’apparence nécessaires pour conclure à l’inutilité. Ces valeurs ne sont pas déduites d’absences dans un snapshot partiel.
- Ajout des suites de tests de l’analyse et des infobulles; le lanceur accepte un binaire Lua/LuaJIT explicite.
- Pas encore validé en jeu. La collecte complète, la personnalisation par état de quête/apparence, la vendabilité et les interactions Alt + clic restent à valider avant d’activer l’icône Hôtel des ventes.

## 0.5.0-alpha12

- Séparation stricte des indicateurs de demandes en trois index : objectifs d’objets de quêtes classiques (point d’exclamation), produits de commissions (tabard) et composants de caisses détournées (icône native de caisse). Les demandes de caisse ne déclenchent plus le tabard; les quêtes de commission n’activent pas le point d’exclamation.
- Import de 2 854 identifiants d’objets d’objectifs de quêtes du build Forever 1.60.1.71346. Les objets des commissions et des caisses sont classés séparément. La progression, la faction, le niveau, les sacs et le nombre fabriqué ne changent aucun marqueur.
- Confirmation du cas de validation : Cape d’homme des collines, ID 3719, est demandée une fois par la quête 565, « Bartolo’s Yeti Fur Cloak », dans les données EG Link au build cible.
- Intégration de 150 liens produit/commission : 147 objectifs directs avec ID et quantité; trois liens partiels fondés sur le texte Foreverhead et une correspondance unique avec l’objet et la recette client, sans inventer leur quantité.
- Les icônes apparaissent après le nom et le compteur, dans l’ordre quête, commission, caisse; elles ne déplacent plus les éléments natifs à gauche. Elles suivent le nom si le compteur est masqué, ne réservent pas de place lorsqu’elles sont absentes et gardent leurs infobulles propres.
- Les données de recherche volumineuses restent en développement et ne sont plus chargées par le jeu. Le runtime utilise un index compact avec attribution CC BY 4.0; calculs de fabrication, inventaires, données personnelles et suivi des métiers restent inchangés.
- Tests en jeu partiels : indicateurs cumulables, compteurs, recherche/défilement, filtre natif, compteurs de fabrication, fournitures, détection en banque, persistance après `/reload`, transferts, sélection et composants alternatifs validés sur les scénarios essayés.
- Anomalie connue : les infobulles des trois marqueurs dans la liste des recettes ne s’ouvrent pas au survol. Les validations de fabrication, livraison et taint restent à compléter; le test n’est pas exhaustif.

## 0.5.0-alpha11

- Enrichissement de recherche du catalogue : les 150 commissions ont une relation explicite vers une quête Foreverhead. Sur les noms de produits, 143 ont une correspondance exacte unique (139 restent des candidats, quatre sont déjà confirmés par l’alpha10), quatre sont ambigus et trois n’ont pas de correspondance exacte (dont un rapprochement de ponctuation alpha10 conservé, un candidat orthographique et un sans candidat).
- Les recettes client du build 1.60.1.71346 fournissent les métiers, sorts et composants exacts pour 143 rapprochements uniques. Les quantités d’objectif qui ne sont pas explicitement confirmées restent inconnues.
- Les 46 fiches de caisses sont reliées au plus à huit quêtes de caisses scellées; contenu, transition vide→scellée, gains de réputation individuels et lieux restent inconnus lorsqu’ils ne sont pas retournés par la source.
- Les nouvelles relations sont isolées dans MerchantReputationResearchData.lua; elles ne changent pas le calcul, les conditions de livraison, les indicateurs actuels, les inventaires, le collecteur ni la surveillance Lua Taint.
- Sources Foreverhead et données de quêtes EG Link créditées dans le catalogue et docs/research/ALPHA11_DATA_SOURCES.md.

## 0.5.0-alpha10

- Les compteurs nuls sont masqués dans les listes de recettes et de réputation marchande; les valeurs positives et inconnues restent visibles. Les transitions zéro/positif/inconnu sont couvertes.
- Ajout de marqueurs de quête et de réputation marchande à gauche des noms de recettes, sans modifier le texte natif. L’index est construit à partir des exigences de fiches marchandes explicitement vérifiées; le tabard natif de la faction et le point d’exclamation de quête ont chacun leur infobulle.
- Le marqueur de quête ne s’affiche que si la relation produit/quête et les règles de complétion sont explicitement renseignées et que l’état du personnage est déterminable. Les requêtes d’objet/schéma sont mises en cache; les états de quête sont invalidés sur les événements de journal/acceptation/complétion et de niveau.
- Ajout de données partielles pour la Commission d’artisan : balle en cuir lourd (264038), quête 94238, produit demandé 18662. Les composants de fabrication, récompense et lieu de livraison ne sont pas ajoutés faute de confirmation pour le build cible; le schéma natif reste la source des réactifs de recette.
- Les neuf identifiants de caisses provisoires de l’alpha9 restent candidats : les sources de pages externes sont incomplètes ou signalent des builds divergents, et ne documentent pas de façon suffisante les lots d’ingrédients.
- Simplification des textes de la page Réputation, sans assimiler les sources d’inventaire inconnues à zéro.
- Aucun changement au moteur de calcul, aux filtres natifs, au collecteur automatique, aux lecteurs de banque ou aux hooks RecipeTracker surveillés pour le Lua Taint.

## 0.5.0-alpha9

- Les caisses scellées dont l’état est individuellement confirmé passent au planificateur spécialisé même si elles n’ont pas d’exigences de remplissage.
- Le potentiel matériel d’une caisse scellée est borné par les exemplaires connus dans les sacs et la banque vérifiée; une banque inconnue n’est jamais assimilée à une banque vide. L’éligibilité de livraison reste inconnue tant que les restrictions ne sont pas vérifiées.
- Le modèle distingue l’état scellé, les composants, le potentiel matériel et l’éligibilité de livraison. Les récompenses, gains de réputation ou destinataires inconnus ne bloquent pas le calcul matériel.
- Neuf identifiants candidats de caisses scellées ont été étudiés à partir de pages externes, mais leur état n’a pas été vérifié indépendamment dans le client cible : ils restent candidats et ne sont pas promus dans le catalogue de production. Les références et divergences sont conservées dans une note de recherche locale non destinée à la distribution.
- La couverture du catalogue de production reste à 21 fiches individuellement identifiées et 175 candidats. Les anciennes fiches 248765 et 248775 conservent leur état de variante scellée non vérifiée; seules 248776 et 248777 ont un état scellé vérifié.
- Les événements d’inventaire et de quête rapprochés sont regroupés en un rafraîchissement différé unique; les rafraîchissements explicites d’ouverture de page restent immédiats.
- Ajout de tests sur les piles scellées, les sacs et la banque, l’état de banque inconnu, les variantes incertaines, la transformation d’une caisse et les événements redondants.
- Aucun changement aux SavedVariables, au lecteur bancaire, aux hooks ObjectiveTracker, au collecteur ou à l’installation du jeu.

## 0.5.0-alpha8

- Ajout de cinq fiches de caisses Forever documentées par leurs infobulles propres : textiles de compagnon, curiosités de compagnon, herbes terrestres d’expert, minerai d’expert et lingots d’expert. Les alternatives restent exclusives; aucune récompense de livraison issue de commentaires de joueurs n’est déclarée comme vérifiée.
- Le catalogue compte maintenant 21 fiches individuellement identifiées : 4 commissions et 17 caisses, toutes partielles; les autres 175 entrées restent candidates.
- Agrandissement du tabard de faction dans la zone intérieure de l’onglet sans changer les dimensions extérieures du bouton ni masquer sa bordure native.
- Synchronisation du titre et du portrait de la page Réputation lors de son affichage et des retours de cycle de vie de la fenêtre.
- La catégorie des caisses est maintenant « Caisses détournées »; les initiales françaises accentuées sont correctement capitalisées dans la liste.
- Les composants utilisent une ligne compacte inspirée des métiers classiques : icône, quantité disponible/requise et indicateurs de source; le manque détaillé reste dans l’infobulle.
- La fiche sélectionnée, le texte de recherche, les catégories et les positions de défilement sont préservés pendant les actualisations d'inventaire lorsque l'état de possession ne prouve pas sa disparition; les transferts dans les deux sens et les événements doublons sont testés.
- Le titre et le portrait sont resynchronisés après les actualisations d'inventaire lorsque la page de réputation reste affichée.
- Le planificateur et la liste séparent le potentiel matériel de l’éligibilité de livraison. Les sources ou restrictions incertaines restent grisées et le potentiel matériel est marqué `~`.
- Révision des commissions 264011, 264025, 264096 et 264109 à partir des données Forever postérieures au hotfix du 8 décembre. Les sources spécifiques et générales divergent pour certaines quêtes; les gains et limites concernés restent cachés ou inconnus.
- Aucun changement aux lecteurs de banque, au collecteur, aux hooks ObjectiveTracker ou à la surveillance du Lua Taint.

## 0.5.0-alpha7

- The reputation tab and window portrait now use the faction-specific Forever merchant tabard item icon (Alliance 262765, Horde 262764), loaded through the client item API. The native tab icon region keeps its template dimensions and anchors.
- The left list now uses the native-style compact single-line layout, omits redundant commission/crate prefixes and per-item icons, and shows the potential-delivery count beside the shortened name. Full item names and owned quantities remain in the detail pane.
- Added individually sourced Forever facts for Craftsman's Writ item 264025 / quest 94225: one Rough Bronze Leggings (2865), daily limit, 75 faction reputation, Coin Pouch (284584), and Ziz Fizziks. Current-day completion is not checked, so delivery availability stays unknown.
- Structured individual and multi-delivery rewards now render safely as item names/counts instead of being passed directly to `table.concat`.
- No changes to bank detection or taint-related hooks; the Lua Taint cause remains unproven.

## 0.5.0-alpha6

- Reworked the merchant-reputation page as a sibling page that replaces the native crafting page while selected, updates the native title/portrait, and restores the current profession or overview presentation on return.
- Keep the sixth tab visible on the overview when all profession tabs are hidden.
- Rebuilt merchant component blocks with adaptive height, wrapping, optional two-column layout, source indicators, and individual tooltips. Alternatives now share a concise “Composants au choix” heading.
- Show sealed crates as filled independently from unknown turn-in eligibility.
- Corrected Craftsman's Writ 264011 to request Elixir of Ogre Strength item 3391; added verified Forever item/quest facts for writs 264096 and 264109, and individually identified sealed Expert crate 248777.
- Kept the taint investigation open: RecipeTracker-to-ObjectiveTracker interactions are confirmed, but no causal link to the aura access error or zone transition is proven.

## 0.5.0-alpha5

- Enrichissement vérifié de six caisses Forever supplémentaires et de la Commission d'artisan 264011 ; les noms et icônes français restent fournis par les données localisées du client.
- Ajout de données vérifiées pour les lots alternatifs des caisses 248686, 248687, 248691, 248694, 248706 et 248708, ainsi que l'objet requis par la quête 94004.
- Identification partielle de la caisse scellée 248776 et de sa quête/son PNJ ; récompense et restrictions de répétition toujours inconnues.
- Le planificateur récursif affiche les possibilités de remplissage, mais conserve l'état `?` tant que les restrictions de livraison et d'accomplissement ne sont pas vérifiées.
- Ajout de tests sur les caisses scellées, les commandes portées en sacs, les stocks en banque et les restrictions de livraison inconnues.
- Enquête taint : le journal disponible ne couvre pas l'incident du 11 décembre à 22:08. `RecipeTracker.lua` reste inchangé dans cette version ; son hook de suivi natif est documenté comme piste à isoler, sans preuve suffisante pour lui attribuer la contamination. Le changement de couche est traité comme déclencheur possible, pas comme cause.
- Aucun collecteur activé, aucune modification des fichiers Blizzard, des SavedVariables ou de Config.wtf.

## 0.5.0-alpha4.1

- Remplacement des tentatives temporisées par les événements de cycle de vie `ProfessionsFrame.Show` et `Professions.ProfessionSelected`, absents du déclenchement alpha4.
- Restauration de l'inset de contenu de l'alpha3 ; le titre et l'icône du module sont placés dans un en-tête BarbaCraft indépendant.
- L'en-tête propre au module recouvre seulement la bande native supérieure pendant sa sélection ; les éléments natifs réapparaissent au retour vers un métier.
- Dimensionnement initial et actualisé du contenu des deux listes déroulantes selon leur largeur disponible.
- Réduction des détails techniques dans le texte courant ; identifiants, provenance et vérification sont consultables sur l'en-tête de la fiche.
- Traduction française des deux descriptions anglaises présentes dans les fiches vérifiées ; aucun composant, gain ou condition n'est extrapolé.
- Ajout de tests sur la création au premier événement d'ouverture, l'ancrage sous le cinquième onglet, la visibilité de l'en-tête et les informations techniques en infobulle.

## 0.5.0-alpha4

- Intégration de l'icône native du curseur d'achat marchand `Interface\\Cursor\\Buy` dans les indicateurs fournisseur déjà utilisés par les métiers et la page Réputation.
- Ajout de nouvelles tentatives temporisées pour créer et positionner l'onglet Réputation lorsque l'interface des métiers est chargée après sa première ouverture.
- Extension du panneau appartenant à BarbaCraft pour recouvrir le titre, l'icône, la progression et les champs de coût/récompense métier résiduels, sans déplacer ni modifier les cadres natifs.
- Effacement de la sélection de détail lorsque la recherche ou le repli de catégorie masque la fiche ; actualisation de la fiche retenue avec les résultats d'inventaire les plus récents.
- Invalidation du cache des sacs dès `BAG_UPDATE`, en complément de `BAG_UPDATE_DELAYED`, sans remplacer le compteur natif Blizzard.
- Ajout d'un planificateur récursif borné pour les recettes apprises effectivement observées dans les lignes visibles, leurs schémas complets, les alternatives, les objets finis, la banque vérifiée et les fournitures ordinaires illimitées.
- Conservation de l'état inconnu lorsque le graphe observé est incomplet, qu'une recette ou une condition manque, ou qu'une boucle/limite de recherche empêche une conclusion fiable.
- Aucun nouvel identifiant de commande/caisse ni exigence Forever n'a été ajouté sans source vérifiée ; aucune cause de disparition du curseur ou du Lua Taint n'est démontrée par les sources accessibles.
- Ajout de tests de fabrications intermédiaires, de ressources partagées, de cycles, d'achats whitelistés, de rafraîchissement de sélection et de données de recette apprises.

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
# 0.5.0-alpha13-dev.18

- Merchant panel uses the native Forever schematic atlas and frame level; generic black inset fills are hidden. The list and detail panes now reflow within the existing page bounds in both compact and expanded layouts and align at the bottom.
- Fixed false indeterminate progression when `canSkillUp` remains true for a recipe whose native `relativeDifficulty` is gray. Kept the rank-cap distinction.
- Corrected the stable profession ID mapping: 185 Cooking, 186 Mining; fixed natural French summary phrases.
- Verified Tanning Rack recipe 1263031 as a direct Leatherworking use of five Medium Leather.
- The live scan has no full orange/yellow/green thresholds, so those ranges remain unavailable rather than being inferred from the stale build 71346 catalog.
- Verified sealed Apprentice and Expert crate IDs 248775 and 248777 from the 1.60.1.71542 records and the user's in-game tooltip report. Their detail panel says “Déjà remplie” and names the faction representative without asserting unknown delivery conditions, materials, or rewards.
- Preparation uncertainty for Wild Leather Shoulders order 264096 now distinguishes missing observed learned-recipe knowledge from unconfirmed materials. With complete bag/bank tables but no observed recipe 10529, the planner remains unknown for the recipe reason.
- Merchant pane layout now reflows on page/frame/list sizing and schematic show/hide; compact and expanded bounds remain within the page.
- Copper Bar recipe 2657 remains indexed; its build 71346 thresholds are not reused for build 71542 without current-build recipe data.
# 0.5.0-alpha13-dev.24

- Retires the separate Campfire page and its learned-filter preference UI; camp equipment remains in the native profession recipe catalog.
- Shows unlearned techniques through the native profession data provider and marks their existing recipe names with a strike-through. Native ordering, selection, and craftability remain owned by Blizzard.
- Reduces merchant reputation to the two requested groups and limits row badges to verified filled crates or immediately deliverable commissions; unopened envelopes and merely preparable requests receive no badge.
- Keeps the four individually confirmed sealed crate variants, including expert crate 248777, in the filled-crate state.
- Adds compatibility and packaging tests; no installation into WoW is included.
