# BarbaCraft 0.5.0-alpha13-dev.12

## Textures des commissions et des caisses

Les infobulles d’objets utilisent les fichiers natifs `134327` pour la commission et `236994` pour la caisse, avec l’image entière à 16 × 16. Les identifiants sont vérifiés dans la table des objets du build Forever 1.60.1.71427. Les portraits et la fenêtre Alt + clic conservent leurs ressources existantes. [Table Item du build 71427](https://wago.tools/db2/Item?build=1.60.1.71427)

Le détourage envisagé concerne la liste des recettes. Les BLP originaux font 64 × 64. Le parchemin est entièrement opaque. La caisse a 247 pixels transparents, mais le fond et le cadre restent intégrés à l’image. Une découpe rectangulaire ne permet pas de suivre les contours. Des parties des deux motifs touchent les bords de leurs textures sources.

Un détourage manuel peut conserver les pixels visibles et produire un masque alpha. Il ne restitue pas les parties qui manquent déjà dans le fichier original. Ce masque peut être appliqué à la texture native au rendu, ou intégré à un fichier TGA 32 bits. Une génération sur le poste éviterait de distribuer les pixels du jeu avec l’addon, mais elle produirait quand même une adaptation des textures. La licence utilisateur et les règles d’addons consultées ne donnent pas d’autorisation explicite pour l’usage envisagé. Les deux aperçus détourés et leur intégration attendent la clarification de ces droits. [Format TGA](https://warcraft.wiki.gg/wiki/TGA_files) · [Licence Blizzard](https://www.blizzard.com/fr-fr/legal/08b946df-660a-40e4-a072-1fbde65173b1/contrat-de-licence-d-utilisateur-final-de-blizzard) · [Politique des addons WoW](https://eu.forums.blizzard.com/en/wow/t/wow-user-interface-add-on-development-policy/1642)

## Validation locale

La fenêtre Alt + clic regroupe les informations en deux colonnes et affiche la progression au niveau courant du métier. Les quatre plages détaillées sont accessibles au survol. Les infobulles des marqueurs de commission et de caisse affichent les noms français en blanc. La possession d’une commission continue de déterminer l’accès à sa fiche.

La mention « Alt + clic gauche : plus d'infos. » utilise Barlow Italic en gris clair et à 11 points dans un cadre inséré par le gabarit d’infobulle de Blizzard. Lorsque les dimensions du cadre sont restreintes ou que la police ne se charge pas, la mention reste en texte gris standard. La police et sa licence OFL sont jointes au paquet. [Barlow](https://github.com/google/fonts/tree/main/ofl/barlow) · [Insertion native](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_SharedXML/SharedTooltipTemplates.lua)

Les 24 suites Lua passent. Les 28 fichiers de l’archive ont été vérifiés. `RecipeTracker.lua` et `RecipeRows.lua` conservent leurs empreintes de la dev.11. Le seul changement dans `Core.lua` est le numéro de version. Le rendu et le taint restent à vérifier dans le client.
