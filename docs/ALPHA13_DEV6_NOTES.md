# BarbaCraft 0.5.0-alpha13-dev.6 — notes techniques

## État

La dev.6 a été testée automatiquement, empaquetée et installée dans WoW Forever le 15 décembre 2026 à 07:10. Les 23 fichiers installés correspondent au manifeste. Les 301 fichiers `WTF` et les 17 563 fichiers des autres addons ont été comparés par SHA-256 avant et après la bascule et sont inchangés. La sauvegarde et le rapport se trouvent dans `D:\World of Warcraft\_forever_\Backups\BarbaCraft_alpha13dev6_before_20261215_071000_749`.

## Référence native consultée

- Le dump communautaire des fichiers UI Blizzard est un export du client Forever. Son README identifie la branche `Forever`, le build 1.60.1.71346 et la date d'export du 9 décembre 2026 : [WoWBlzCode README](https://github.com/reckhou/WoWBlzCode).
- Le `Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.lua` de ce dump montre le gabarit d'onglets métiers, le titre/portrait natif et la texture d'atlas `Profession-Background-Overview` utilisée par l'interface : [source Blizzard ProfessionsFrame](https://raw.githubusercontent.com/reckhou/WoWBlzCode/main/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.lua).
- L'API `C_Reputation.GetFactionDataByID` fournit un `FactionData` optionnel : [API Forever C_Reputation](https://wowaddons.gg/forever-api/C_Reputation). Les champs de seuil/rang documentés sont listés dans la [structure FactionData](https://braden1996.github.io/wow-forever-luau-types/api/structures/FactionData/).
- Les identifiants 2586 (Azeroth Commerce Authority) et 2587 (Durotar Supply and Logistics) sont confirmés par les fiches de faction : [2586](https://wowhead.com/forever/faction=2586/azeroth-commerce-authority), [2587](https://kovarel.com/wow-forever/factions/2587-durotar-supply-and-logistics).

Le build du client de ce projet précédemment relevé est 1.60.1.71427, alors que le dump de code Blizzard accessible est 1.60.1.71346. Les API employées sont documentées pour Forever, mais aucune différence entre ces deux builds ne peut être écartée sans les sources exactes 71427 ou un essai dans le client.

## Changements dev.6

- Page Réputation marchande : atlas natif du fond des métiers; panneaux encastrés et champ de recherche Blizzard conservés; bandeaux dorés remplacés par des en-têtes gris discrets.
- Ajout du rang et de la barre de progression native de la faction du personnage. Le calcul utilise `currentStanding`, `currentReactionThreshold` et `nextReactionThreshold` renvoyés par `C_Reputation.GetFactionDataByID`; données manquantes ou seuils incohérents affichent « Progression indisponible ».
- Fenêtre Alt+clic : plages uniquement numériques colorées, état d'apprentissage raccourci, métiers pratiqués en premier. Les scrolls internes gardent trois recettes visibles au plus.
- Pas de changement aux relations métier des commissions, aux conditions d'affichage, au filtrage des matières premières, aux fonctions AH, à la surveillance taint, ni aux protections natives.
- Aucun emblème personnalisé n'est inclus. La recherche effectuée n'a pas confirmé un atlas natif représentant spécifiquement les deux factions avec transparence. Les icônes de tabard restent carrées et ne sont pas présentées comme l'emblème recherché. Le catalogue complet des fichiers texture/CASC n'étant pas directement disponible à l'inspection, le constat reste circonscrit aux sources et API consultées; il ne prouve pas l'absence absolue d'une texture dans les archives du client.

## Tests et validation manuelle restante

- 23/23 suites passent avec le LuaJIT 2.1 déjà installé. Le shim `lua.exe` du poste pointe sur un exécutable Lua 5.1 absent; aucun outil n'a été installé.
- Les tests ajoutés aux suites de vue/progression couvrent les seuils natifs, le cas sans données, le gabarit de fond natif et les plages numériques sans labels textuels.
- Validation requise en jeu : placement/lecture de la jauge et fond dans la vraie fenêtre des métiers; rendu Alt+clic; Alt+clic gauche et Shift+Alt+clic gauche; infobulles; absence d'erreur Lua et de taint. Aucun de ces éléments n'est déclaré validé visuellement.
- L'icône d'onglet existante est laissée intacte. Aucune ressource externe d'icône ou aucun code d'autre addon n'est intégré.

## Point de restauration dev.5

Avant les modifications dev.6, une copie complète du workspace a été archivée dans `dist/restore_alpha13-dev5_before_dev6_20261215_060052/` et `dist/BarbaCraft_dev5_restore_20261215_060052.zip`. SHA-256 de l'archive : `8D0F21E2DA928608AC5BAD13028840E3DAE3FF0F8B78BE93352DAC84B1A01B25`. Le point est une archive de fichiers, pas un commit Git : `.git` est en lecture seule et aucune identité Git n'est configurée.

## Archive dev.6

- [Archive complète](../dist/BarbaCraft_0.5.0-alpha13-dev.6.zip) — 23 fichiers, SHA-256 `B9EF62A818D0D2341B5051FCECA2051136502853276FF9B3E68C378FA5E9C3E9`.
- [Manifeste SHA-256 par fichier](../dist/BarbaCraft_0.5.0-alpha13-dev.6.sha256.json); les fichiers ont été vérifiés après extraction.
