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
