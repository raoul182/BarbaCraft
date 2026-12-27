# BarbaCraft 0.5.0-alpha13-dev.7

## Présentation

Les captures fournies montrent la dev.6 en jeu. Le cahier des charges définit la cible graphique de la dev.7.

La page Réputation conserve le cadre, le titre et le portrait de la fenêtre des métiers. La nouvelle barre se place sur la zone réservée au `RankBar` natif, avec une position de repli centrée si l’ancre n’existe pas. Le rang et les points dans le rang proviennent de `C_Reputation.GetFactionDataByID`. Les valeurs manquantes restent explicites. La page utilise l’atlas de fond `Profession-Background-Template2`, les panneaux `InsetFrameTemplate`, la recherche `SearchBoxTemplate` et les barres `ScrollFrameTemplate`. Les deux catégories gardent un bouton de repli doré et les lignes sélectionnées gardent leur surbrillance. Une caisse atténuée sert de filigrane. Une catégorie confirmée vide garde uniquement son en-tête. Le message d’inventaire indique si la banque ou les sacs restent à vérifier.

Le détail défile en bloc avec les conditions, les objets demandés et les composants. Les quantités du sac, de la banque et du fournisseur restent distinctes. La commission 264127 renvoie à la quête 94327 et demande une jambière 7929. Le catalogue local associe la recette de forge 9957 à cet objet et indique 12 barres de mithril (3860) et une Terre élémentaire (7067) par fabrication. Ugkragg prend la livraison à la Forteresse Rochenoire. Les récompenses et le gain de réputation restent non confirmés. Le compteur peut rester inconnu si les stocks ou la possibilité de livraison ne sont pas établis. [Objectifs et livraison](https://bindonforever.com/quest/94327)

Alt + clic utilise un cadre `BackdropTemplate`, les textures natives de dialogue, une couche opaque, un bandeau de titre fixe et le défilement `UIPanelScrollFrameTemplate`. Chaque recette occupe 46 px. Les trois recettes visibles disposent de lignes distinctes pour le nom et les plages de compétence. Le survol donne le texte complet. Replier un métier déplace les sections suivantes et ramène le défilement général dans ses limites. Le changement d’objet réinitialise la position. La fenêtre conserve les métiers pratiqués en premier, les couleurs des plages et les états d’apprentissage distincts.

Les cuirs ordinaires 2318, 2319, 4234, 4304 et 8170 gardent leur classification en présence d’une recette de conversion. Le filtre masque les marqueurs de quête et de commission dans la liste de métiers. Les caisses et les données utilisées par les infobulles restent disponibles. Les autres catégories de matières et les produits manufacturés passent par le classement existant.

## Ressources et emblèmes

Les sources publiques du build 1.60.1.71346 documentent l’atlas Forever et le point d’ancrage `CraftingPage.RankBar`. Le projet a relevé auparavant un client 1.60.1.71427. [Cadre Forever](https://raw.githubusercontent.com/reckhou/WoWBlzCode/main/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.xml) · [Disposition de la page métiers](https://raw.githubusercontent.com/reckhou/WoWBlzCode/main/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsCrafting.xml)

Les sources et catalogues consultés établissent les deux factions et la monnaie commune. L’examen ne confirme aucun emblème transparent dédié ni la présence ou l’absence de tels fichiers dans l’ensemble des archives CASC. Les indicateurs de commission utilisent provisoirement le livre natif, indépendamment de la faction du personnage. Le portrait et l’onglet conservent leur ressource actuelle. [Faveur du marchand](https://warcraft.wiki.gg/wiki/Merchant%27s_Favor)

Deux concepts originaux en PNG transparent 128 × 128 sont proposés hors paquet de jeu. Le premier représente une grue portuaire et une caisse pour l’Administration commerciale d’Azeroth. Le second présente un convoi et des chevrons de piste pour les Transports logistiques Durotar.

![Proposition pour l’Administration commerciale d’Azeroth](emblemes/azeroth.png) ![Proposition pour les Transports logistiques Durotar](emblemes/durotar.png)

## Validation en jeu

Les 23 suites LuaJIT passent et la syntaxe des 45 fichiers Lua a été vérifiée. Le ZIP contient 23 fichiers et chaque entrée correspond au manifeste SHA-256. Le rendu et le taint restent à vérifier dans le client.

Vérifier le rang et sa position avec la fenêtre native ouverte, le rendu des deux panneaux, les noms longs, le défilement à la molette et à la barre, le repli de plusieurs métiers et la navigation depuis une commission possédée. Vérifier aussi les reconstructions d’infobulles avec Auctionator, les raccourcis Alt et Maj + Alt et la surveillance du taint. La ligne compacte reste un ajout natif de texte avec icônes. Les survols individuels sont disponibles dans les lignes de métiers et la fenêtre Alt + clic.

## Fichiers

- [Archive dev.7](../dist/BarbaCraft_0.5.0-alpha13-dev.7.zip) et [manifeste](../dist/BarbaCraft_0.5.0-alpha13-dev.7.sha256.json).
- [Point de restauration dev.6](../dist/BarbaCraft_dev6_restore_20261215_072058.zip), SHA-256 `88C52AD70D454D3A1F5DB18E947C4EA2D9CDC73F363B6BD4380CE4E1DCB7DC21`.
