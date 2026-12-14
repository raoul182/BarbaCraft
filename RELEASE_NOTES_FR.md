# BarbaCraft 0.5.0-alpha10

- Les compteurs `[0]` disparaissent des deux listes; les compteurs positifs et `[?]` sont conservés.
- Les recettes de produits demandés par une quête pertinente ou une demande marchande vérifiée peuvent afficher une icône native et une infobulle dédiée. Les données incertaines ne déclenchent pas de marqueur.
- Les textes de la page Réputation sont plus courts et distinguent toujours les données inconnues des quantités nulles.
- La commission Balle en cuir lourd (264038, quête 94238, produit 18662) est ajoutée comme fiche partielle. Les champs non confirmés restent inconnus.
- Aucune modification du filtre natif ou du moteur de calcul; le collecteur reste inactif par défaut.

# BarbaCraft 0.5.0-alpha9

- Les caisses dont l’état scellé est vérifié sont comptées comme déjà remplies, même sans données sur leurs restrictions de livraison.
- Le potentiel matériel reste séparé de l’éligibilité effective. Une quantité fondée sur une source incomplète est marquée comme borne basse.
- Neuf identifiants candidats de caisses scellées ont été étudiés sur des pages externes, sans vérification indépendante dans le client cible. Ils restent non promus; les pistes sont conservées dans une note locale hors de l’arbre distribuable.
- La couverture de production reste à 21 fiches identifiées individuellement et 175 candidats. Seuls les IDs 248776 et 248777 ont un état scellé vérifié dans ce catalogue.
- Les événements d’inventaire rapprochés déclenchent un seul rafraîchissement différé.
- Les tests couvrent les piles, les transferts sacs/banque, les conversions de caisse, les livraisons partielles, la disparition et les événements redondants.

# BarbaCraft 0.5.0-alpha8

- Catalogue enrichi de cinq caisses documentées à partir de leurs infobulles Forever : textiles/curiosités de compagnon, herbes d’expert, minerai d’expert et lingots d’expert. Les lots acceptés sont présentés comme des alternatives; récompenses et conditions non vérifiées restent inconnues.
- 21 fiches ont une identité vérifiée (4 commissions, 17 caisses), mais aucune fiche n’a encore tous ses champs de livraison confirmés.
- Tabard de faction agrandi dans la zone intérieure de l’onglet; dimensions extérieures et cadre natif conservés.
- Titre et portrait Réputation resynchronisés à l’affichage de la fenêtre.
- Liste renommée « Caisses détournées », capitalisation française corrigée et mise en page des composants rapprochée des métiers classiques.
- Conservation de la fiche sélectionnée, du texte de recherche, des catégories et des défilements pendant les actualisations d'inventaire; transferts dans les deux sens et événements répétés couverts par des tests. La sélection est effacée lorsque l'absence est confirmée.
- Titre et portrait resynchronisés après une actualisation d'inventaire si la page de réputation est affichée.
- Potentiel matériel distinct de l’éligibilité de livraison, qui reste inconnue si les sources se contredisent.
- Les données de commission qui divergent après le hotfix du 8 décembre sont signalées et leur récompense n’est pas affichée comme certaine.
- Le collecteur reste inactif. Pas de modification des SavedVariables, des fichiers Blizzard, des hooks ObjectiveTracker ni du suivi du Lua Taint.

Compatibilité visée : WoW Forever 1.60.1.71346. Les vérifications automatisées ne remplacent pas le test en jeu.

# BarbaCraft 0.5.0-alpha7

- L'onglet et le portrait de réputation utilisent le tabard natif de la faction du personnage.
- La liste reprend une présentation compacte de type recettes : noms raccourcis uniquement dans la liste, compteurs accolés aux noms et détails complets conservés à droite.
- La commission des jambières grossières en bronze (objet 264025, quête 94225) est documentée avec son objet requis, sa récompense, son gain de réputation et son PNJ. Son état quotidien reste prudent lorsque la disponibilité du jour n'est pas vérifiée.
- Les récompenses structurées sont rendues sans erreur; les règles de banque et les hooks surveillés pour le Lua Taint n'ont pas été modifiés.

Compatibilité visée : WoW Forever 1.60.1.71346.

# BarbaCraft 0.5.0-alpha5 - version de test

- Catalogue enrichi avec 12 identifiants individuellement documentés sur les 196 candidats ; les composants restent séparés en alternatives lorsqu'ils sont exclusifs.
- Ajout de huit fiches avec exigences connues et d'une commande d'artisan reliée à sa quête. Les restrictions de livraison non vérifiées gardent l'état `?`.
- Les caisses scellées sont traitées comme des remises directes, sans composants de remplissage inventés.
- Le planificateur récursif peut calculer le remplissage et les ressources, sans annoncer une livraison possible si les limites de quête restent inconnues.
- L'enquête taint ne conclut pas sur le changement de couche ni sur `RecipeTracker` : le journal disponible est antérieur à l'incident.
- Tests automatisés étendus. Installation de test en jeu nécessaire pour confirmer présentation, transitions de zone et absence de taint.

Compatibilité visée : WoW Forever 1.60.1.71346.

# BarbaCraft 0.5.0-alpha4.1 - correctif de test

Ce correctif initialise le sixième onglet à l’ouverture de la fenêtre des métiers à partir des événements de cycle de vie de l’interface. Il rétablit l’espacement intérieur de l’alpha3, ajoute un en-tête Réputation des marchands appartenant à BarbaCraft et ajuste la largeur du contenu défilant à l’espace disponible.

Les détails techniques d’identification et de provenance sont disponibles au survol de l’en-tête de la fiche. Les descriptions anglaises connues ont une traduction française ; les données de livraison qui ne sont pas vérifiées restent inconnues.

Les fonctionnalités de l’alpha4 sont conservées : planification récursive prudente, calculs d’achat, détection des objets possédés et icône fournisseur native. Aucun compteur Blizzard n’est remplacé, aucune fabrication/achat/livraison n’est automatisé, et aucune erreur n’est masquée.

Compatibilité visée : WoW Forever 1.60.1.71346. Version destinée à une validation visuelle progressive en jeu.
# BarbaCraft 0.5.0-alpha6

- La page Réputation des marchands occupe désormais la place de la page métier : le titre et le portrait de la fenêtre sont remplacés, le contenu natif du métier est masqué, puis restauré à la sélection d'un métier. Le sixième onglet reste visible sur l'aperçu général, même sans métier affiché.
- Les composants du module sont affichés dans des blocs autonomes à hauteur dynamique, avec icône, quantités, sources sac/banque/fournisseur et infobulles. Les alternatives sont regroupées sous « Composants au choix » et séparées par « ou ».
- Une caisse scellée affiche distinctement « Caisse remplie » et son éligibilité à la livraison; aucune exigence de remplissage ni récompense inconnue n'est supposée.
- Corrections de données Forever : la commission d'élixir de force d'ogre demande l'élixir ID 3391 (et non l'ID 9187 de l'élixir d'agilité supérieure); ajout des exigences et récompenses de réputation vérifiées pour les commissions Wild Leather Shoulders (264096) et Star Belt (264109).
- Le catalogue passe de 12 à 15 fiches individuellement documentées. Les autres IDs restent des candidats tant qu'ils ne sont pas validés individuellement.
- Le suivi du Lua Taint reste sans cause démontrée. `RecipeTracker.lua` modifie bien les textes de lignes du tracker et demande `MarkDirty`, mais les éléments disponibles ne prouvent pas que ce pont a contaminé le chemin des auras lors de la transition de zone observée. Aucun filtrage d'erreur ni lecture d'aura n'est ajouté.

Compatibilité visée : WoW Forever 1.60.1.71346. Version destinée à des tests en jeu après `/reload`.
# BarbaCraft 0.5.0-alpha12

Cette préversion ajoute trois marqueurs de demande distincts et cumulables dans les listes de recettes : objectif de quête classique, commission d’artisan et ressource de caisse détournée. Les compteurs de fabrication potentielle et les informations d’inventaire restent gérés par BarbaCraft; aucun marqueur ne dépend de la progression personnelle.

L’index EG Link au build Forever 1.60.1.71346 comprend 3 750 objectifs classiques distincts couvrant 2 854 objets. Le catalogue relie directement 147 produits aux commissions par IDs d’objectifs, sur 150 commissions. Trois liens supplémentaires sont partiels, avec quantité inconnue; ils ne constituent pas des fiches de commission complètes. Les données de récompense, de réputation et de livraison restent incomplètes.

Les essais en jeu rapportés valident les marqueurs cumulés et leur ordre, compteurs, recherche/défilement, filtre natif, calculs sur les recettes testées, inventaire bancaire, transferts et alternatives de composants. Ils ne constituent pas une validation exhaustive.

**Problème connu :** les infobulles des trois marqueurs commerciaux dans la liste de recettes ne s’ouvrent pas au survol. Restent à tester après fabrication, remplissage et livraison de caisses/commissions, ainsi que les erreurs Lua et le taint.

Version expérimentale. Les anciennes notes de version suivent.
