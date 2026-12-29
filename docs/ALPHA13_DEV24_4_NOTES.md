# BarbaCraft 0.5.0-alpha13-dev.24.4

## Base and scope

- Exact source tree: commit `b754b16a7f5dd11b264976103f963ba6d7fc9a53`, branch `codex-alpha13-dev24.3`.
- The complete source ZIP was verified against all 125 Git blobs in that commit before extraction. Work is isolated from the pre-existing mixed local repository and from the active WoW installation.
- Target: WoW Forever 1.60.1.71619 / interface 16001.

## Changes

- Removed BarbaCraft hover tooltip handlers from recipe names and merchant-list names. Native row behavior and clicks remain; component buttons, item icons, detail headers and verified demand markers retain their tooltips.
- A complete successful profession scan now preserves recipe output quantity when supplied by the Forever API. Explicitly learned recipes with complete native reagent slots can be registered as intermediate crafting recipes, including alternative inputs. Missing yield, unlearned, incomplete and ambiguous records are excluded. A complete current-build per-character snapshot can seed the graph after reload.
- Added location-scoped catch observations for fishing object 35591 on Stormwind map 84. Names are loaded through the client item API and shown through `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, ...)`. No drop percentages are displayed.
- No native filters or refresh loops were added. Forever's Camelot provider resets its unlearned-recipe setting while building the native list. Unlearned recipes are shown and struck through only when the native provider exposes them; forcing visibility remains deferred because previous forcing conflicted with native list rebuilding.

## Fishing evidence and limits

The recorded observation is a single Stormwind fishing spot, object 35591, with reported catches item IDs 6289, 6308 and 6291 over 19 attempts in build 1.60.1.70888. This is a small observed sample, not an official probability and not a universal pool table. The feature only shows those catch names when the current player map is Stormwind and the native tooltip data identifies object 35591.

Sources:

- [Forever object record for Fishing Bobber 35591](https://wow-forever.gg/db/objects/35591-fishing-bobber/)
- [ForeverDB: item 6289](https://foreverdb.net/item/6289)
- [ForeverDB: item 6308](https://foreverdb.net/item/6308)
- [ForeverDB: item 6291](https://foreverdb.net/item/6291)
- [Forever data license](https://wow-forever.gg/license) — cited site data is attributed; no dataset or assets are copied.
- Forever client API documentation in the `Gethe/wow-ui-source` `forever` mirror, commit `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`: `TooltipDataType.Object`, `TooltipDataProcessor.AddTooltipPostCall`, and `C_TooltipInfo.GetWorldLootObject`.

The native object tooltip post-call path is available, but the client API does not provide authoritative fishing-drop probabilities. Only documented presence is surfaced. Other pools, locations, progression bonuses and rates remain unimplemented pending Forever-specific evidence.

## Validation status

- 35 Lua test suites pass under LuaJIT compatible with Lua 5.1.
- Automated packaging checks verify TOC references, resources, version consistency, ZIP contents and SHA-256 manifest.
- Tests cannot establish visual quality, in-client tooltip compatibility, profession selection behavior or absence of taint. Those still require in-game validation.
- No changes were made to the active WoW installation or other addons.
