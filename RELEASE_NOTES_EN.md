# BarbaCraft 0.5.0-alpha7

- The reputation tab and main portrait use the native merchant tabard icon for the character's faction.
- The left list now follows a compact recipe-list style: redundant prefixes and per-item icons are removed, delivery counts sit beside names, and complete item names remain in the detail pane.
- Craftsman's Writ item 264025 / quest 94225 is documented with its requested item, reward, reputation gain, and turn-in NPC. Availability remains unknown when today's daily completion state is unavailable.
- Structured rewards render safely. Bank detection and taint-monitored hooks are unchanged.

Target client: World of Warcraft Forever 1.60.1.71346.

# 0.5.0-alpha5 Release Notes - English

- Expands the Forever catalogue to 12 individually documented IDs out of 196 candidates; verified fill alternatives remain exclusive.
- Adds six crate fill recipes and the requirements/quest link for one Craftsman's Writ. Unknown delivery restrictions remain `?`.
- Treats a sealed crate as a direct turn-in and does not invent fill materials.
- The recursive planner can estimate fill resources but does not claim delivery availability when quest limits are unverified.
- The taint investigation does not conclude that layering or `RecipeTracker` caused the incident; the available log predates it.
- Automated coverage is extended. A live test is still needed for visual behavior and taint under zone transitions.

Target client: World of Warcraft Forever 1.60.1.71346.

# 0.4.2-alpha5 Release Notes - English

This prerelease improves component layout in the native professions window and adjusts label spacing, including for labels that span multiple lines. Native quantities, BarbaCraft indicators, and existing calculations are preserved.

Target client: World of Warcraft Forever 1.60.1.71346. Alpha version intended for testing.
