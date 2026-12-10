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
