# BarbaCraft 0.5.0-alpha10

- `[0]` counters are hidden in both lists; positive counters and `[?]` remain visible.
- Recipes whose products are requested by a relevant quest or a verified merchant order can show a native icon with its own tooltip. Uncertain data never triggers an icon.
- Reputation-page wording is shorter while keeping unknown inventory distinct from zero.
- Craftsman's Writ: Heavy Leather Ball (264038, quest 94238, requested product 18662) is added as a partial record. Unconfirmed fields remain unknown.
- No changes to the native filter or calculation engine; the collector remains opt-in and inactive by default.

# BarbaCraft 0.5.0-alpha9

- Verified sealed crates are treated as already filled even when turn-in restrictions are unknown.
- Physical material potential stays separate from actual delivery eligibility; incomplete bag or bank coverage is labeled as a lower bound.
- Nine sealed-crate candidate IDs were researched from external pages but were not independently checked against the target client. They remain unpromoted candidates; private research notes preserve the leads outside the distributable tree.
- Production coverage remains at 21 individually identified records and 175 candidates. Only IDs 248776 and 248777 have a verified sealed state in this catalog.
- Inventory and quest events arriving together are coalesced into one deferred refresh.
- Automated tests cover multiple sealed crates, bag/bank counts, unknown bank state, crate conversion, partial turn-in, selection and redundant events.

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
# BarbaCraft 0.5.0-alpha12

This prerelease adds three distinct, stackable recipe-demand markers: classic quest objectives, artisan commissions, and resources requested to fill diverted crates. Potential-craft counts and inventory information remain managed by BarbaCraft; the markers do not depend on personal quest progress.

The EG Link snapshot for Forever build 1.60.1.71346 contains 3,750 ordinary quest-objective relations across 2,854 item IDs. For artisan commissions, 147 of 150 product links are direct item-objective matches. Three additional links are partial and have unknown quantities; they are not fully documented commission records. Rewards, reputation and delivery data remain incomplete.

Reported in-game checks cover the stacked markers and their order, counters, recipe search and scrolling, the native filter, calculations on tested recipes, bank inventory, transfers and alternative crate components. These checks are partial, not exhaustive.

**Known issue:** hovering the three recipe-list markers does not open their tooltips. Post-craft refresh, crate filling and turn-ins, and Lua-error/taint monitoring still need in-game testing.

Experimental alpha prerelease. Earlier release notes follow.
