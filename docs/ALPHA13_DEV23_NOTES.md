# BarbaCraft 0.5.0-alpha13-dev.23

## Native filter menu

In the Forever source mirror for 1.60.1.71619, `Blizzard_ProfessionsTemplates/Camelot/Blizzard_Professions.lua` replaces `Professions.SetupFilterMenu` and omits `InitLearnedFilters`. The Camelot wrapper around `Professions.GenerateCraftingDataProvider` also resets `C_TradeSkillUI.SetShowUnlearned(false)` after building the provider. The addon adds checkboxes with post-hooks and reapplies character/context preferences after provider construction; it does not replace or edit Blizzard functions.

French terms are profession-specific for blacksmithing, leatherworking, tailoring, engineering, enchanting, alchemy and cooking. Other professions use the native localized strings.

## Camp equipment catalog

The structured catalog contains 38 records. The 12 profession families have three records each; cooking also has Cookie’s Feast and the Iron Oven, which are kept outside the campfire-kit tier chain. The leatherworking order is Sewing Machine > Tanning Rack > Camp Tent. Independent equipment is stable-sorted in catalog order. Verified product IDs and required skill levels are filled from `Data/RecipeCatalog.lua` when the individual record does not carry one.

The catalog has candidate identity, recipe, output, rank and skill fields; it does not claim that every acquisition source, reagent list, faction variant or current-client response has been verified. Foreverhead/Wowhead Forever is used for item/recipe and tier cross-checks. The packaged recipe relation snapshot is from 1.60.1.71346, below the 1.60.1.71619 UI build, so live API confirmation is still required.

## Merchant behavior

The four merchant groups retain the requested order, hide when empty, and measure wrapped headings. Individually confirmed sealed crate IDs are 248765, 248775, 248776 and 248777. A sealed crate has no fill preparation list; verified copies in the bank are shown as needing retrieval. Unknown variants remain unclassified as sealed. The Ceinture de l’étoile is item 4329, recipe 3864, associated with quest 94309. An explicit unlearned state is distinct from missing or failed recipe API data; materials still depend on the live trade-skill response.

## Verification boundary

Automated Lua and packaging tests check data shape, state transitions and source contracts. They cannot establish UI-template compatibility, real item/recipe information loading, layouts, click navigation, SavedVariables behavior across sessions, or freedom from Lua Taint. Those require a client test on build 1.60.1.71619.

## Local test result

All 32 Lua suites pass under Lua 5.1. Every Lua file in the source/test tree passes `luac -p`; the package builder and manifest verification pass; `git diff --check` is clean. The addon was not installed in the active game.
