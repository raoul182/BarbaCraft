# BarbaCraft 0.5.0-alpha2 — Forever item identification

Target client: WoW Forever 1.60.1.71346. This catalog is limited to Forever item IDs. It does not import Classic or Retail records.

## Catalog entries

| Category | IDs | Count | Classification currently supported |
| --- | --- | ---: | --- |
| Crates | 248682–248699, 248702–248713 | 30 | Typed, unfilled Waylaid Crates |
| Crates | 248765–248779 | 15 | Sealed crate items; exact sealed subtype remains unverified |
| Crates | 248549 | 1 | Generic Waylaid Crate; state unknown |
| Orders | 264011–264160 | 150 | Craftsman's Writ items; per-item order requirements unknown |

The 248700–248701 gap is intentionally excluded. Typed crates and sealed crates are separate records and are never merged. Names and icons are obtained at runtime with `C_Item.GetItemNameByID` and `C_Item.GetItemIconByID`, allowing the Forever client's French localization to supply the displayed values. If an item's client data is not cached, the view falls back to its numeric ID/question icon rather than inventing a French label.

## Verification basis and confidence

- The Forever client-text/item index identifies 31 crate items (248549, 248682–248699, 248702–248713), 15 sealed crates (248765–248779), Merchant's Favor currency 3402, and the two relevant factions. The article explains which data came from the 1.60.1 client text and which came from community reports; only item identity/range is used in this catalog.
- Wowhead's Forever item record for 248683 directly shows a typed, unfilled crate, its use effect, and fill alternatives. The Forever guide describes the transformation into a sealed crate and warns that fill options vary by crate.
- A Forever-specific add-on documents IDs 248682–248713 and Craftsman's Writ IDs 264011–264160, explicitly distinguishing them from SoD/Classic systems. This is a corroborating community source, not a Blizzard primary source.
- A Forever Writ item record (264011) confirms that it starts a quest and carries the order tooltip. A Forever Writ guide states writ quests are one-time, but does not establish a quest ID or requirement for every item.
- Forever's December 8, 2026 hotfix distinguishes one-time writ completions and separate three-crate / three-writ multi-delivery quests. Their rewards are not copied onto individual item records.

Confidence is high for the item-ID families' identity as Forever content, moderate for exhaustive membership of the stated ranges, and deliberately unknown for the individual French item names until read from the user's running game client. Runtime name/icon calls are the source of truth for presentation.

## Data deliberately left unknown

No item has guessed ingredient alternatives, quantities, quest ID, one-time completion status, item-specific reputation/currency/money rewards, faction, NPC, or maximum delivery count. The confirmed global writ reputation tiers and multi-delivery quest rewards are not attached to individual writs. The sealed crate family has multiple visually similar IDs; tier/quality mapping is not inferred from item ID order. Crate filling requirements and results remain unknown even if the crate is identified as typed/unfilled.

As a result, every catalog entry remains in the gray `?` state for delivery potential. Identifying that an owned item belongs to a verified family does not assert that it can currently be turned in. The list only appears for positively detected ownership. A nil bank snapshot remains unknown; alpha2 reuses BarbaCraft's existing verified-bank reader without altering its semantics.

## Non-intrusive in-game verification plan

On a copy of the development build after the current taint observation period is reviewed, add a read-only diagnostic mode that records only observed item ID, localized name, item link, tooltip text shown by the client, item count/source, and whether the related quest is in the log/completed. Capture each item in bags, then bank with the bank open and confirmed. For each crate state, capture before use, after filling, and after turn-in; do not automate clicks or deliveries. For writs, capture the item tooltip and quest objectives/reward panel before acceptance/turn-in, and compare the completed-quest state. Record individual delivery reward separately from the multi-delivery quest reward. Do not copy account names or unrelated inventory data into the catalog.

The client build's exported UI code provides item-name/icon APIs and bag/bank/inventory/quest/faction event names. It does not itself provide the server-authored contents of every Forever quest. Therefore it cannot substitute for collecting actual item/quest data from the Forever client.

## Automated coverage

Tests cover all included ranges and the excluded gap, distinct filled/sealed/generic variant classes, unknown delivery metadata, client-localized name/icon lookup, positive-only ownership detection, unknown bank behavior, and registration of bag/bank refresh events. They do not prove live server quest requirements or that every ID in each broad source range is obtainable on the live realm.

## Alpha3: per-item validation, conservative planning, and UI collection

Target client remains Forever 1.60.1.71346. The alpha2 index is retained as a **candidate discovery list**, not a verified production catalogue. Alpha3 individually verifies five IDs (248682, 248683, 248765, 248775, 264011) out of 196 indexed candidates. Two crate records (248682 and 248683) have sourced fill requirements and alternatives; three other IDs have sourced identity/tooltip facts only. No entry is fully populated with all delivery restrictions, faction, individual reputation and rewards, NPC, and completion state. The remaining 191 are not individually verified. This is intentionally not an assertion that all 196 IDs exist on the live realm.

### Known data and confidence

| ID | Verified facts | Still unknown |
| ---: | --- | --- |
| 248682 | Unfilled crate; five exclusive herb bundles and quantities from the Forever item tooltip; minimum level 10 | Resulting sealed item, quest ID, delivery restrictions, faction/reputation/rewards, NPC |
| 248683 | Unfilled crate; 20 Copper Ore **or** 20 Tin Ore; ForeverChanges record for build 1.60.1.71346 corroborated by the Forever item record | Resulting sealed item, quest ID, delivery restrictions and rewards |
| 248765 | Sealed crate identity and delivery-to-trade-representative tooltip | Filled crate mapping and all quest/reward facts |
| 248775 | Sealed crate identity and delivery-to-trade-representative tooltip from exact-build item record | Filled crate mapping and all quest/reward facts |
| 264011 | Writ item begins a quest; level 10 and order tooltip | Quest ID, requested items, one-time state, faction, individual reward, separate multi-writ reward |

Sources used for the individually sourced facts are the Forever item records and ForeverChanges' client-data record for build 1.60.1.71346. Broad ID families remain discovery candidates based on the sources listed in alpha2; family membership is not treated as per-ID validation. No Classic/Retail recipe or reward data is imported.

### Client data access and limits

The client exposes `C_Item.GetItemNameByID` and `C_Item.GetItemIconByID` for localized presentation, `C_Item.IsItemDataCachedByID`, `C_Item.RequestLoadItemDataByID`, `C_Item.DoesItemExistByID`, `C_Item.GetItemInfo`, and `C_TooltipInfo.GetItemByID`. Item data can be requested for an ID without owning it, but a successful item-data response only establishes facts actually returned by the client: it does not expose server-side quest conditions or item use outcomes that are absent from item metadata. The collector serializes tooltip line text only; it does not create or alter Blizzard tooltip frames.

`C_QuestLog.RequestLoadQuestByID` and `QUEST_DATA_LOAD_RESULT` permit reading quest title/objectives for a known quest ID. They do not reveal the quest IDs associated with all catalogue items. The alpha3 collector associates a quest only when it observes the item's `QUEST_DETAIL` start-item payload and the player later accepts that quest; it never accepts it. This event payload and quest API are documented for the Forever 1.60.1 API family. The client-exported UI files are not vendored in this repository. The native integration was checked against Blizzard UI code exported for the exact Forever build 1.60.1.71346, and the API/event contracts against that build's API index. The exported source is referenced externally rather than copied into or modified in this repository.

### Planner and detail pane

The right pane uses module-owned scroll and component frames. Verified alternatives render as separate `Option` bundles with an explicit one-of label. Planner backtracking reserves shared materials across requirement groups; potential delivery counts are capped by owned crates and known delivery caps. It recognizes only vendor entries explicitly marked verified, ordinary, and unlimited. Bank data remains unknown when the existing bank reader cannot verify it. Alpha3 does not recursively craft items. If no delivery can be proven from current resources, the result stays unknown because farming or a later crafting graph could change it; only a proven available delivery is counted. Alternative bundles are never summed as if all were required.

Names and item icons use the client data APIs; missing names can use BarbaCraft's existing localized-component loader. Bag/bank quantities are separately shown. Vendor quantities and prices appear only where the existing whitelist supplies verified facts. Individual rewards, multi-delivery rewards, faction, and NPC remain explicitly unknown unless sourced per record.

### Optional bounded collector and activation risk

The add-on does nothing with the audit until `/bcmerchant audit start` is explicitly entered. It queues the indexed IDs in order, requests one item at a time, and waits for `ITEM_DATA_LOAD_RESULT` before continuing; it captures no unrelated inventory. `pause` prevents the next request, but cannot cancel the single request already sent to the client. A request that never returns will leave the queue waiting until the player pauses or reloads. Data is added under the separate `BarbaCraftDB.merchantReputationAudit` key with captured build, time, source, status, and confidence, and can be copied from SavedVariables after a normal logout. Existing settings are not cleared. Item audit results are diagnostic observations and do not automatically promote production catalog fields.

While the audit is running, the collector watches `QUEST_DETAIL`, `QUEST_ACCEPTED`, and turn-in events to capture only item-started quests it observed. It does not automate item use, quest acceptance/completion, crafting, buying, or delivery. Activation is an explicit opt-in and should occur only after reviewing this protocol and testing on a backup copy of SavedVariables. Alpha3 has not been installed or activated in WoW.

### Alpha3 test scope

Automated tests cover individual verification counts, range candidates and ID gaps, alternatives, shared-material allocation, vendor-only preparation with unknown bank data, unknown bank quantities in the view, candidate IDs observed in inventory, async one-at-a-time item requests, pause/resume, quest association after acceptance, and SavedVariables preservation. They do not validate live realm behavior, the unverified 191 item IDs, or the absence of taint in an actual game session.

### Alpha5: additional item facts and conservative delivery status

Alpha5 retains the 196-ID discovery index and individually documents 12 records; 184 remain range-only candidates. Nine records include verified ingredient/order requirements: the two previously sourced typed crates, six additional crate variants (248686, 248687, 248691, 248694, 248706, 248708), and writ 264011 / quest 94004. Three further records (248765, 248775, 248776) have identity or direct turn-in facts without verified fill materials/rewards. No record is fully complete across ingredients, quest restrictions, faction, reward, repeatability, NPC, and location.

The Forever-specific item data supplies exclusive fill alternatives for the six new typed crates. Names and icons are still retrieved from the user's localized game client. The writ fact set records one Elixir of Ogre's Strength (item 9187), quest 94004, and its turn-in NPC/reputation only where verified. The sealed crate 248776 is a separate direct-turn-in variant; it does not inherit requirements from an unfilled crate, and its reward/completion restrictions remain unknown.

The planner now separates **fillable** resources from **deliverable** counts. It may return a resource plan or a known fillable lower bound, but its player-facing delivery state remains unknown unless delivery restrictions are verified. No current production entry claims verified repeatability/completion restrictions, so alpha5 intentionally displays `?` for potential delivery count even when the filling materials are known. This avoids treating an assumed one-delivery-per-owned-item limit as a verified server rule.

## Alpha9: sealed crate planning and candidate review

The production catalogue retains 21 individually identified records (4 commissions and 17 crates) and 175 range candidates. The nine supplemental candidate IDs researched during alpha9 (248766–248768, 248770–248774 and 248779) were not independently checked against the target client in this environment. Their production records therefore remain unchanged as range candidates. 248769 and 248778 also remain candidates. IDs are kept distinct; identical localized names never merge records.

External item pages were used only as research leads. Their item build labels were inconsistent or stale across pages, and the local environment did not contain the WoW Forever client files. No site-derived tooltip text, item attributes, quest associations or rewards from those nine pages are shipped by this alpha9 candidate. The original source links, their reported values, and the discrepancies are preserved in a separate local research note excluded from the repository. This keeps the research available without treating a site's database as a redistributable source.

The planner routes a record to the sealed-crate path only when `filledState == "sealed"` and `filledStateVerified == true`. Its material potential uses known bags and verified-bank counts, remains a lower bound when one inventory source is unknown, and does not imply turn-in eligibility. Only IDs 248776 and 248777 currently carry individually verified sealed-state fields. The alpha9 code changes for material potential and event-coalesced refresh are preserved.

No additional recipes, quest requirements, rewards, vendor facts, or delivery restrictions were promoted during this data review. The localized client remains the source for runtime names and icons.

The alpha9 refresh path queues a single event-driven refresh for an inventory/quest event burst. This avoids repeated whole-list rebuilding without polling. Existing bank verification logic is untouched. When a selected item is partially delivered or transferred and remains present, its stable item ID keeps the selection; when both snapshots are verified and the combined quantity reaches zero, the view clears it. An unknown bank snapshot never proves disappearance from all owned storage.

## Alpha8: source reconciliation and material potential

The alpha8 review used current Forever-specific pages, while keeping item/quest facts separate from broader guide summaries:

- The Icy Veins Forever quest record for 94004 identifies item 264011, one Elixir of Ogre Strength (3391), Sos'mol and +175 faction reputation. Its patch history records a quest-flag change on client build 1.60.1.71346 from a daily flag to a non-daily flag. This is the one commission currently classified as one-time in the add-on data.
- The quest-specific Forever page for 94225 identifies writ 264025, one Rough Bronze Leggings (2865), Ziz Fizziks and a Coin Pouch. Its item-specific record still says Daily/+75, while the newer general post-hotfix guide describes Journeyman writs as one-time/+175. Since these sources conflict, alpha8 withholds the reputation value and does not assert the completion type or current character eligibility.
- The quest-specific Forever page for 94296 says Daily/+125; the newer general post-hotfix guide says Expert/+225. Alpha8 keeps the known order object and NPC but withholds this conflicting reputation fact and leaves its completion status unknown.
- The quest-specific Forever page for 94309 identifies one Star Belt (4329), Mylentha Riverbend, Moonglade and +225 reputation. Its completion status is still not established for the current character.
- Five additional crates now have item-specific fill requirements recorded: 248688 (Journeyman textiles), 248689 (Journeyman curiosities), 248690 (Earthly Expert herbs), 248692 (Expert ore), and 248709 (Expert ingots). Their exact Forever item tooltips specify the listed item names/quantities; standard reagent IDs are kept in exclusive one-bundle alternatives. The 248688 mapping was checked specifically against Medium Leather (2319), and the ingot list distinguishes Mithril Bar (3860) from Mithril Ore (3858).
- The crate guide at WOW Forever reproduces the client-text fill lists and explicitly says one complete listed bundle is sufficient. It supports the crate mechanics and French display remains localized from the live client. Its community-only turn-in reward tables are not imported as verified individual rewards.
- T’as Pas 1 Po’s commission guide (4 November 2026) and ForeverChanges/Wowhead post-hotfix summaries are useful for names, ranks and recipients, but their reward totals are not treated as identical: the December 8, 2026 hotfix changed some values and individual quest pages have not all converged.

### Alpha8 completeness snapshot

The candidate index still has 196 entries. There are 21 individually identified but partial records: 4 commissions and 17 crates. No record has every requested field (exact identity, requirements, repeatability/current eligibility, faction, verified rewards, recipient and delivery location), so 0 are classified as fully complete. The other 146 commission and 29 crate records remain candidates only. Runtime French names/icons continue to come from the game client.

### Alpha8 planner and view contract

The planner now returns `materialPotentialCount` independently from `potentialCount`. The former is a count supported by observed owned crates/writs and the verified resource/recipe snapshot; it can be a lower bound when one inventory source is unknown or the learned-recipe graph is incomplete. The latter remains nil when the actual quest/turn-in restrictions are unresolved. The list shows a gray `~N` for this physical estimate, and its tooltip warns that it is not a promise of turn-in eligibility. Missing data therefore remains unknown, while reward or recipient fields no longer block a useful material calculation.

For source-backed data, see [Icy Veins Forever quest 94004](https://db.icy-veins.com/wow-forever/quests/94004), [Icy Veins Forever quest 94225](https://db.icy-veins.com/wow-forever/quests/94225), [Icy Veins Forever quest 94296](https://db.icy-veins.com/wow-forever/quests/94296), [Icy Veins Forever quest 94309](https://db.icy-veins.com/wow-forever/quests/94309), the [current Wowhead Forever writ overview](https://www.wowhead.com/forever/guide/professions/craftsmans-writs-overview-recipes-rewards), and the [Forever merchant reputation guide](https://taspas1po.fr/wow-forever-guide-des-commissions-dartisan-quetes-et-recompenses/). The per-record `source`, `requirementSource`, and `verification` fields remain the in-addon provenance.

New item-specific crate sources: [ForeverChanges 248688](https://foreverchanges.pro/item/248688/waylaid-crate-journeyman-textiles), [Wowhead Forever 248689](https://www.wowhead.com/forever/item=248689/waylaid-crate-journeyman-curiosities), [Wowhead Forever 248690](https://www.wowhead.com/forever/item=248690/waylaid-crate-earthly-expert-herbs), [Wowhead Forever 248692](https://www.wowhead.com/forever/item=248692/waylaid-crate-expert-ore), and [ForeverChanges 248709](https://foreverchanges.pro/item/248709/waylaid-crate-expert-ingots). The [WOW Forever crate guide](https://wowforever.kickegg.net/articles/forever-waylaid-crates-guide?lang=en) says its fill list is taken from client text and independently describes each row as one complete bundle; its player-reported rewards remain excluded. All fields still require live in-game confirmation before being treated as server behavior.
