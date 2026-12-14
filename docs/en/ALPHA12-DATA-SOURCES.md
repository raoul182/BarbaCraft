# Alpha12 demand data and attribution

## EG Link quest-objective index

The recipe-demand index is derived from Efficient Games' public EG Link dataset for WoW Forever build `1.60.1.71346`, specifically the `quests.enUS.json` dataset at source revision `e71b7c8871241cdbdfca149fbffeb488b1cb8dfc`. EG Link's dataset documentation identifies the contribution as **CC BY 4.0**. Attribution: **“Data from Efficient Games, licensed CC BY 4.0.”** See [EG Link](https://github.com/JIVESCORP/eg-link-output-wowf) and its [dataset schema and license](https://github.com/JIVESCORP/eg-link-output-wowf/blob/main/DATASETS.md).

The included filtered subset contains numeric item, quest, objective and quantity relations, with build, source-count and category metadata. It omits quest titles and other localized game text. The snapshot reports 5,188 quest records, 4,052 positive item objectives, 3,750 ordinary quest-objective relations across 2,854 item IDs, 294 objective rows across 147 direct artisan-commission matches, and eight sealed-crate turn-in objectives. These are counts from this snapshot, not a guarantee of complete server coverage.

The inverse relation for item `3719` is present: item `3719` is objective `380660` of quest `565`, quantity `1`. BarbaCraft uses the item ID for its recipe marker; the game supplies localized names at runtime. An absent relation in the snapshot is not proof that no quest requests an item.

The 150 commission product links comprise 147 direct item-objective matches and three lower-confidence partial matches. For those three, the requested quantity remains unknown. Partial provenance is recorded in `docs/research/alpha12-partial-commission-links.jsonl`; it is not presented as a complete commission record.

## Foreverhead and Blizzard content

Foreverhead's API and pages were consulted for targeted Forever-specific verification, not crawled or mirrored. Its guidance asks for attribution, limits API requests, and prohibits mirroring the site. See [Foreverhead's agent/API guide](https://foreverhead.com/agents), [terms](https://foreverhead.com/terms), and the [item 3719 reference](https://foreverhead.com/item/3719/hillmans-cloak). No Wowhead data was automatically extracted. Names, icons, and other World of Warcraft game content remain Blizzard Entertainment property; no ownership or additional license is claimed here.

EG Link's CC BY 4.0 applies to its eligible contributions, not Blizzard game content. No project license has been selected for BarbaCraft.
