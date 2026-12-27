# BarbaCraft 0.5.0-alpha13-dev.22

## Changes

- The Forever-native learned and unlearned recipe filters remain the only filter checkboxes. Explicit choices are stored in `BarbaCraftDB` per character, profession, and native tab; both groups remain visible when no preference exists.
- Unlearned recipes use a gray strike line while retaining the native name, category tree, and sort. The native profession panel remains the source of acquisition text; when Forever provides no text, the Campfire page says “Unknown source.”
- Added a Campfire tab. It lists only practiced professions and 13 candidates present in the existing numeric catalogue, checked at runtime against `C_TradeSkillUI.GetRecipeInfo`. Opening a learned recipe is an explicit user action that hands off to the native recipe page; no craft is automated.
- Merchant entries now use the requested order: empty diverted crates, sealed crates, commissions to prepare, commissions to deliver. Product stock is reserved once across commissions. Items available only from the bank are marked for retrieval.
- Added sealed-envelope candidates 262888, 262889, and 262890 to the preparation group. They are never opened automatically and their hidden contents are not inferred.
- The remembered bank, craft calculations, supply catalogue, and dev.21 experimental transmog behavior are preserved.

- Account appearance collection is enabled by default only on WoW Forever 1.60.1.71619. The marker prioritizes the appearance state, so an uncollected individual source does not trigger a warning when the appearance is already collected. `/barbacrafttransmog on` and `off` remain available.
- Identified sealed crates display as already filled and show the owned count; no component preparation is calculated. Verified Apprentice Ingots crate choices are 20 Copper Bars, or 20 Tin Bars, or 10 Bronze Bars.
- Refreshing Spring Water is added to the ordinary unlimited-supply whitelist with a variable reference price. Empty Vial remains eligible.
- The profession scanner deduplicates recipes, checks successful writes, and separates learned recipes from stored records. Tab changes no longer repeat diagnostics in chat.
- Merchant detail labels adapt to their available width; the Alt-click summary provides more room for the remembered-bank label.
- Remembered bank data, tracker isolation, and tracking protections are preserved.

## Validation

All 32 Lua suites and Lua 5.1 syntax checks pass offline. The archive contains only the 31 required runtime/resource files. Strike rendering, filter persistence, Campfire navigation, merchant presentation, client-side calculations, and absence of Lua Taint still require in-game validation. This delivery does not install the version.
