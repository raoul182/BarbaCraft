# BarbaCraft

**FR —** Addon d'amélioration de l'artisanat pour World of Warcraft Forever.
**EN —** Crafting interface enhancement addon for World of Warcraft Forever.

## Français

BarbaCraft enrichit la fenêtre native des métiers avec des informations sur les composants, les quantités disponibles dans les sacs et la banque personnelle vérifiée, ainsi que les fournitures ordinaires confirmées auprès de fournisseurs de métiers. Les composants qui ne figurent pas dans la liste blanche restent limitants dans le calcul des fabrications potentielles.

### Compatibilité

Version ciblée : client World of Warcraft Forever **1.60.1.71346** (interface 16001). L'addon s'appuie sur les interfaces de métiers et d'inventaire de cette version. Il n'est pas annoncé comme compatible avec Retail, Classic ou d'autres forks.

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
- Les tests Lua se trouvent dans `tests/` et peuvent être lancés avec Lua 5.1 depuis la racine du dépôt.

Cette préversion alpha est fournie sans garantie. Aucun fichier de licence n'est inclus.

## English

BarbaCraft adds information to the native professions window about recipe components, quantities available in bags and the verified personal bank, and ordinary supplies confirmed to be sold by profession vendors. Components outside the verified whitelist remain limiting when potential craft counts are calculated.

### Compatibility

Target client: World of Warcraft Forever **1.60.1.71346** (interface 16001). The addon relies on the profession and inventory APIs available in that client. Compatibility with Retail, Classic, or other forks is not claimed.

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
- Lua tests are in `tests/` and can be run with Lua 5.1 from the repository root.

This alpha prerelease is provided without warranty. No license file is included.
