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
# BarbaCraft 0.5.0-alpha13-dev.24

- Removes the Campfire page and BarbaCraft's learned-filter preferences. Camp equipment remains in native profession categories.
- Shows unlearned techniques through the native profession provider and strikes through their existing native recipe label. Blizzard retains sorting, selection, and craftability behavior.
- Reduces merchant reputation to two categories. Counters appear only for crates verified as already filled and commissions whose requested objects are immediately available.
- Unopened commission envelopes are not counted as ready to deliver. The sealed expert crate (248777) and other verified variants remain marked filled.
- In-client visual and Lua Taint validation on Forever is still required.
