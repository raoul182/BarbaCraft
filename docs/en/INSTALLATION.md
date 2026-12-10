# Installation — English

## Requirements

- World of Warcraft Forever client 1.60.1.71346 (interface 16001).
- No external libraries.

## Manual installation

1. Close the game.
2. Extract the version archive; it contains a `BarbaCraft` folder at its root.
3. Copy that folder into the Forever client's `Interface/AddOns` directory.
4. Confirm `Interface/AddOns/BarbaCraft/BarbaCraft.toc` exists and that there is no extra `BarbaCraft/BarbaCraft/` nesting.
5. Start the game. If the client was already running, use `/reload`.
6. Confirm BarbaCraft is enabled in the addon list.

## Character data

WoW manages BarbaCraft data in its SavedVariables files. This data remains local to the client and is not included in the archive. To move or back it up, close the game first and use your installation's normal backup procedure.

## Troubleshooting

- Check the folder path and `BarbaCraft` folder name.
- Confirm addons are enabled and the client version matches the target.
- Remove a duplicate old BarbaCraft folder only after making a backup.
- When reporting an issue, include the client version, addon version, and reproduction steps. Do not include SavedVariables or account data.
