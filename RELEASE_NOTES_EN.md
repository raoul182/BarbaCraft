# BarbaCraft 0.5.0-alpha13-dev.20
- Simple Wood is an ordinary unlimited vendor supply; one-craft purchase hints for vendor-only recipes.
- Star Belt linked to recipe 3864; merchant reagent columns and title wrap according to available width, with shorter remembered-bank labels.
- Account-wide appearance collection is **experimental and disabled by default**; opt-in on Forever build 71619 only using `/barbacrafttransmog on`. Ambiguous or collected appearances do not show a marker.
- Bank persistence and tracker isolation preserved.
29 Lua suites and syntax of 57 Lua files verified with Lua 5.4 offline. Live visuals, collection APIs and taint are not validated.

---

# BarbaCraft 0.5.0-alpha13-dev.20 — resume checkpoint

The TOC and `Core.lua` now declare the same version. Tests cover version consistency and the use of live camp-station requirements on Forever build 1.60.1.71619. Static data from build 1.60.1.71427 is not used as a fallback on build 71619.

Crafting counters, the merchant interface, bank persistence, and Lua Taint protections are unchanged by this checkpoint. The transmog collection APIs documented in the Forever mirror are marked `AllowedWhenUntainted`; that mirror is for build 1.60.1.71427 and does not establish account-versus-character collection scope on build 71619. No transmog state is presented as reliable yet. In-game validation is still required.

# BarbaCraft 0.5.0-alpha13-dev.17

The component summary, recipe ordering, and detail label now share one progression evaluation. A trained profession-rank ceiling is distinct from a recipe's gray threshold: a learned recipe that remains colored at 225/225 is shown as “Profession rank cap reached,” blocked until the next rank is learned; the genuinely gray Silk Bandage remains “No gain.” Unknown or contradictory data does not become an absence of progression.

Detail labels are shorter and, where verified thresholds agree with current difficulty, show the current rank and the next color threshold. The complete range remains available on hover. Profession skill-line 129 is displayed as “Secourisme” in French.

The native `common-insideframe` texture in Merchant Reputation is anchored to the pane bounds and no longer requests its unconstrained intrinsic atlas dimensions, which could overflow the pane.

Offline checks: all 26 Lua suites passed. In-client rendering, progression calculations, and taint behavior still require in-game validation. Dev.17 is not installed automatically.
# BarbaCraft 0.5.0-alpha13-dev.18

Merchant Reputation uses the native page frame level and `common-insideframe` ornament. Both panes are explicitly anchored inside the page and adapt to compact and expanded layouts without enlarging the window. The list narrows in compact mode; the detail pane keeps the native tab gutter. Generic black fills are hidden and both panes align at the bottom. No transaction mixins or native crafting controls are instantiated.

The saved complete scan from client build 1.60.1.71542 contained `learned`, `relativeDifficulty`, `canSkillUp`, and `maxTrivialLevel`, but no orange/yellow/green thresholds. The reported indeterminate results came from treating `canSkillUp=true` as a contradiction to a gray per-recipe difficulty. Forever exposes those separately; the recipe difficulty is authoritative. Learned gray recipes now classify as gray at 181/225.

The static catalog is still generated from build 1.60.1.71346 and is not presented as exact for 71542. Full orange/yellow/green ranges remain unavailable where the live scan does not provide them. Tanning Rack (recipe 1263031, product 279941) is indexed as a direct Leatherworking recipe requiring five Medium Leather.

Profession wording now follows stable skill-line IDs: 185 = Cooking and 186 = Mining.

Offline checks: all 26 Lua suites, Lua syntax, and package integrity. In-client rendering and taint still require validation.

Dev.18 addendum: sealed Apprentice (item 248775) and Expert crates (248777) are classified as “Already filled” and name the faction trade representative without assumed materials, preparation counts, conditions, or rewards. The Wild Leather Shoulders order (264096) now distinguishes an unobserved learned recipe from unknown bank stock: recipe 10529 must be observed as learned before crafting is counted. Pane anchors also reflow on page/frame/list size changes and schematic visibility changes. Copper Bar recipe 2657 remains indexed, while its old build 71346 thresholds remain excluded on build 71542.
