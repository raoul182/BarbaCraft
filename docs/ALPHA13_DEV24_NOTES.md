# BarbaCraft 0.5.0-alpha13-dev.24

## Native profession recipes

The custom Campfire page and its standalone catalog display have been removed. Camp equipment records remain in `Data/RecipeCatalog.lua`, and recipes such as the Leatherworking Tanning Rack (recipe 1263031, output item 279941) are left to the Blizzard profession categories.

`ProfessionFilters.lua` and its custom Filter menu checkboxes and context-specific preference logic have been removed. `UnlearnedRecipes.lua` uses a post-hook on the native `Professions.GenerateCraftingDataProvider` and the existing `C_TradeSkillUI.SetShowUnlearned` API. It reapplies only this one visibility flag after the Forever Camelot provider resets it. It does not replace the provider, add a filter control, or change the learned-recipe flag or other native filters. Existing `BarbaCraftDB.professionFilterPreferences` values are left inert rather than deleted from SavedVariables.

Rows come from the native provider, which preserves its profession grouping, sort, stable recipe identity, selection, and native craftability rules. `RecipeRows.lua` adds one reusable overlay line over the existing label only when the native row says `learned == false` or `isLearned == false`. An unknown state is left undecorated. If native source information is available after selection, Blizzard's existing detail panel supplies it; BarbaCraft does not fabricate provenance.

## Merchant reputation

The list has exactly two categories in the requested order: `Caisses détournées` and `Commissions d’artisanat`. The existing native category template, search, item rows, details, bank calculations, delivery evaluation, and commission preparation logic are retained.

The row counter is intentionally stricter than preparation potential:

- A crate receives `[n]` only when its filled state is individually verified as sealed; the count is limited to known ownership and any verified delivery cap.
- A commission receives `[n]` only for `delivery.state == immediate`, using the immediate count after allocation across entries. Preparation potential alone does not count.
- An unopened sealed commission envelope never receives a ready-to-deliver counter.

All four individually confirmed sealed crate IDs remain recognized: 248765, 248775, 248776, and 248777 (expert). No requirements are inferred for unverified variants.

## Tests and limits

The Lua tests exercise the Camelot provider reset, native learned-filter state preservation, row recycling and strike-through, two merchant categories, ready-only counters, shared-request allocation, sealed crate IDs, and unopened commission envelopes. The release packaging test checks TOC inclusion, every TOC reference, required resources, manifest hashes, and matching TOC/Core versions.

These tests do not prove which unlearned techniques the live Forever build returns from the native provider, whether every recipe's source is available in its native detail panel, the final visual alignment, or the absence of taint in a live client. Those require in-game validation. No changes were made to protected Blizzard frames or recipe mixins, and no new craft path was added.

## Distribution

Target build: WoW Forever 1.60.1.71619, interface 16001. The dev.24 package contains only the TOC-declared addon files and the existing required font/license resources. It is not installed into the active game.
