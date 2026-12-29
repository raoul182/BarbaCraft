# BarbaCraft 0.5.0-alpha13-dev.24.5

Development prerelease. In-game validation pending.

- Catalog-based insertion of explicitly unlearned recipes into native categories, including missing categories, with strikethrough. Recipes lacking confirmed native information remain excluded. Restrictive filters, search, combat and external lists are preserved.
- Immediate [n] and total potential (n) craft counts, also in the independent recipe tracker.
- Merchant commissions hide manufacturing details when the required profession is confirmed absent while retaining requested items and delivery details.
- Fishing bobber excluded; confirmed Whimsyfin school 572928 and catch 251524, without a fabricated rate. Other pools remain undocumented.
- 36 Lua suites passed. Native selection, source information, learning, inventory, commissions, tooltips and Lua Taint still require in-game checks.
# BarbaCraft 0.5.0-alpha13-dev.24.4

### Fixes

- Recipe and merchant entry names no longer trigger custom hover tooltips; native UI behavior and clicks remain in control.
- Learned recipes from a complete profession scan can extend intermediate crafting plans when output yield and reagents are known. Reagent alternatives are preserved and incomplete data remains unknown.
- Adds a documented Forever fishing observation for object 35591 in Stormwind, without presenting observed sample frequencies as probabilities.

### Limitations

- Forever/Camelot resets its native unlearned-recipe filter while building lists. BarbaCraft does not force that filter; an unlearned row remains struck through when the native provider exposes it.
- Fishing observations cover one object, one area and three reported catches; rates and other pools/areas are not established.
- All 35 Lua suites pass. Rendering, in-game tooltip behavior and absence of Lua taint still require client validation.

# BarbaCraft 0.5.0-alpha13-dev.23

## Fixes and additions

- Added learned/unlearned checkboxes to Blizzard’s existing Filter menu and stored preferences per character and profession context. The Camelot provider reset is reapplied after list construction using post-hooks.
- Expanded the Campfire catalog to all 12 professions, documented ranks, independent cooking stations, descending rank order, search, collapsible categories, and deferred item-name loading.
- Fixed the Campfire side-tab icon and duplicate source text.
- Confirmed sealed crates no longer display fill requirements.
- Empty merchant groups are hidden and their headings wrap to the available width. The four confirmed sealed variants route to delivery; bank-held copies are marked for retrieval.
- The Star Belt distinguishes an explicitly unlearned recipe from unavailable recipe API data.
- Kept mandatory package checks for the TOC, referenced files, required resources, and synchronized TOC/Core.lua version metadata.

## Validation

All 32 Lua suites, the package-structure check, Lua 5.1 syntax checks, and `git diff --check` must pass before publication. Menu behavior, persistence across reloads, recipe names, navigation, and layout still require testing in Forever 1.60.1.71619. No claim of taint-free behavior is made before that test.
# BarbaCraft 0.5.0-alpha13-dev.24.3

## Fixes and additions

- Corrects the Expert textiles crate bundle to 40 Wool Cloth (4338), or 20 Heavy Leather (4234).
- Adds native item tooltips to recipe rows with a known output item, with an explicit fallback for techniques without a known output.
- Makes merchant markers navigate to owned entries and offers a selector for multiple owned matches; marker tooltips show names only.
- Preserves WoW modified link and preview clicks on merchant rows while keeping Alt-left-click for BarbaCraft details.
- Removes repeated stock and quantity details from merchant component tooltips in favor of native tooltips that compatible addons can enrich.
- Enlarges the transmog marker to 150% within existing row height and displays remembered-bank estimates as `(n)`. Confirmed quantities remain `[n]`.

## Validation

All 34 Lua suites and syntax checks for the 26 Lua files pass under LuaJIT compatible with Lua 5.1. The 30-entry package and SHA-256 manifest are verified. Native tooltip behavior, visual states, addon interactions, and absence of Lua taint still require in-game validation.

---

# BarbaCraft 0.5.0-alpha13-dev.24.2

## Fixes

- Completes all 30 Forever crate records with their exclusive fill alternatives and quantities. The sealed output rank is linked; exact output quality remains unknown where the available sources do not establish it.
- Recognizes all 15 sealed crate variants as already filled, with no fill materials and the confirmed faction-neutral trade representative destination.
- Uses the same verified numeric commission demand relation for component display and preparation estimates. Available requested items get a separate material-ready count, distinct from delivery eligibility; unopened envelopes never count.
- Restores the merchant title after the native `Refresh()` triggered by `TRADE_SKILL_NAME_UPDATE`, using one conditional post-hook and no polling.
- Shortens uncertainty text while keeping stock, preparation, and delivery eligibility distinct.

## Validation

All 34 Lua suites, Lua 5.1 syntax, package structure, TOC/Core version consistency, and SHA-256 manifest checks passed. In-client rendering and Lua Taint still require validation in WoW.

---

# BarbaCraft 0.5.0-alpha13-dev.24.1

## Fixes

- Removes repeated writes to the native “show unlearned” filter, which Forever resets after each provider generation. Strike-through styling remains for unlearned rows exposed by the native API; BarbaCraft no longer forces rows the provider omits.
- Limits merchant title and portrait writes to actual transitions between the merchant page and native pages. Inventory and recipe refreshes no longer rewrite the header.
- Resolves commissions from verified numeric commission → requested item → unique Forever recipe relationships. Verified recipe components remain available even when the recipe is not learned. Ambiguous relationships remain unknown.
- Keeps unopened envelopes and sealed crates outside this resolver.

## Validation

Automated suites cover filter writes, title transitions, native selection, and verified versus ambiguous relations. Rendering, click stability, and Lua Taint still require validation in WoW Forever.

---

# BarbaCraft 0.5.0-alpha13-dev.24

- Removes the Campfire page and BarbaCraft's learned-filter preferences. Camp equipment remains in native profession categories.
- Shows unlearned techniques through the native profession provider and strikes through their existing native recipe label. Blizzard retains sorting, selection, and craftability behavior.
- Reduces merchant reputation to two categories. Counters appear only for crates verified as already filled and commissions whose requested objects are immediately available.
- Unopened commission envelopes are not counted as ready to deliver. The sealed expert crate (248777) and other verified variants remain marked filled.
- In-client visual and Lua Taint validation on Forever is still required.
