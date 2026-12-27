# BarbaCraft

**FR —** Addon d'amélioration de l'artisanat pour World of Warcraft Forever.
**EN —** Crafting interface enhancement addon for World of Warcraft Forever.

## Français

BarbaCraft enrichit la fenêtre native des métiers avec les quantités de composants des sacs et de la banque personnelle vérifiée, un calcul prudent des fabrications potentielles, et les quantités de fournitures ordinaires à acheter. Dans les listes de recettes, trois marqueurs distincts et cumulables signalent les objectifs de quêtes classiques, les commissions d’artisan et les ressources demandées pour remplir des caisses détournées. Les marqueurs décrivent les demandes du jeu et restent indépendants de la progression du personnage. Les composants non inscrits à la liste blanche de fournitures ordinaires restent limitants.

La dev.22 ajoute la mémorisation par personnage des filtres natifs de techniques apprises/non apprises, un onglet Feu de camp partiel et quatre groupes marchands. Les techniques non apprises restent classées par l’arbre Blizzard, grises et barrées; leur provenance vient du texte natif de Forever lorsqu’il est disponible. L’onglet Feu de camp ne contient que les candidats documentés dans le catalogue et présents dans le client au moment de la vérification; il ne constitue pas un recensement complet des 12 métiers.

L’index alpha12 comprend 3 750 relations ordinaires d’objectifs de quête couvrant 2 854 objets du snapshot EG Link Forever 1.60.1.71346. Pour les commissions, 147 liens produit sur 150 sont directement fournis par des objectifs item; trois liens restent partiels et leurs quantités sont inconnues. Le catalogue de réputation et de livraison demeure incomplet.

### Compatibilité

Version ciblée : client World of Warcraft Forever **1.60.1.71619** (interface 16001). L’interface native de référence est le miroir Forever de Gethe/wow-ui-source, branche `forever`, commit `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`; les relations statiques du catalogue de recettes sont encore issues du snapshot 1.60.1.71346 et sont donc revérifiées contre le client avant affichage. Compatibilité avec Retail, Classic et d’autres forks non revendiquée.

### Installation

1. Téléchargez l'archive ZIP de la version souhaitée.
2. Extrayez le dossier `BarbaCraft` dans `Interface/AddOns` du client Forever.
3. Vérifiez que le chemin obtenu se termine par `Interface/AddOns/BarbaCraft/BarbaCraft.toc`.
4. Lancez le jeu ou utilisez `/reload`.

Aucune dépendance externe n'est requise. Les données de personnage sont enregistrées par WoW dans les SavedVariables locales et ne font pas partie de cette distribution.

### Documentation et développement

- [Guide d'installation en français](docs/fr/INSTALLATION.md)
- [Installation guide in English](docs/en/INSTALLATION.md)
- [Catalogue des fournitures vérifiées](VENDOR_SUPPLIES.md)
- [Historique des versions](CHANGELOG.md)
- [Notes techniques de la dev.22 : filtres, sources natives, Feu de camp et limites](docs/ALPHA13_DEV22_NOTES.md)
- [Validation en jeu de l’alpha12 et limites](docs/ALPHA12_GAME_VALIDATION.md)
- [Provenance des relations de quête alpha12](docs/ALPHA12_DATA_SOURCES.md)
- [État actuel du projet](PROJECT_STATE.md)
- [Architecture et couverture de l’analyse de composants](docs/COMPONENT_UTILITY.md)
- Les tests Lua se trouvent dans `tests/` et peuvent être lancés avec Lua 5.1 depuis la racine du dépôt.

Cette préversion alpha est fournie sans garantie. Aucun fichier de licence n'est inclus.

## English

BarbaCraft adds recipe-component quantities from bags and the verified personal bank, conservative potential-craft counts, and the number of ordinary supplies still needed. Three independent, stackable markers distinguish ordinary quest objectives, artisan commissions, and resources requested to fill diverted crates. Markers describe game requests independently of the character's own quest progress. Components outside the verified vendor-supply whitelist remain limiting.

The alpha12 index contains 3,750 ordinary quest-objective relations across 2,854 item IDs from the EG Link snapshot for Forever build 1.60.1.71346. Of 150 artisan commissions, 147 requested products are directly linked by item-objective IDs; three more links are partial and have unknown quantities. The merchant reputation and delivery catalogue remains incomplete. The dev.22 campfire list is also partial and uses only item/recipe IDs in the existing numeric catalogue.

Dev.22 also retains Forever's native learned/unlearned recipe filters while remembering explicit choices per character and profession context, adds a partial Campfire recipe page, and organizes merchant work into four delivery/preparation groups. Candidate recipes are checked against the live client; this is not a complete survey of all professions. Account appearance collection remains enabled only for Forever build 71619, with in-game verification still required.

### Compatibility

Target client: World of Warcraft Forever **1.60.1.71619** (interface 16001). The native UI reference is Gethe/wow-ui-source’s Forever branch at `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`; static recipe relationships still come from the 1.60.1.71346 snapshot and are checked against the live client before display. Compatibility with Retail, Classic, or other forks is not claimed.

### Installation

1. Download the ZIP archive for the desired version.
2. Extract its `BarbaCraft` folder into the Forever client's `Interface/AddOns` directory.
3. Confirm the resulting path ends with `Interface/AddOns/BarbaCraft/BarbaCraft.toc`.
4. Start the game or run `/reload`.

No external dependencies are required. Character data is stored by WoW in local SavedVariables and is not included in this distribution.

### Documentation and development

- [Installation guide in English](docs/en/INSTALLATION.md)
- [Guide d'installation en français](docs/fr/INSTALLATION.md)
- [Verified vendor supply catalogue](VENDOR_SUPPLIES.md)
- [Version history](CHANGELOG.md)
- [Alpha12 in-game validation and known limits](docs/ALPHA12_GAME_VALIDATION.md)
- [Alpha12 quest-relation provenance](docs/ALPHA12_DATA_SOURCES.md)
- [Current project state](PROJECT_STATE.md)
- [Component-utility analysis coverage](docs/COMPONENT_UTILITY.md)
- Lua tests are in `tests/` and can be run with Lua 5.1 from the repository root.

This alpha prerelease is provided without warranty. No license file is included.
