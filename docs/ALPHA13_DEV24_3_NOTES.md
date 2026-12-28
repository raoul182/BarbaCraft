# BarbaCraft 0.5.0-alpha13-dev.24.3

## Source and scope

This maintenance update is based on the published dev.24.2. It does not install into WoW and does not change craft calculations, stock reliability, merchant delivery counters, or the native professions filter.

## Corrections

- The Expert textiles crate (248693) now requires 40 Wool Cloth, item 4338, or 20 Heavy Leather, item 4234. Item 4339 is Bolt of Wool Cloth and was the wrong processed form for the crate requirement.
- Recipe rows with a known output item now use the native item tooltip on hover. The tooltip hook is installed once per row and only marks itself installed after both script hooks succeed. A known recipe name/learned-state fallback is used only when there is no usable output item.
- Recipe commission and crate markers navigate to owned merchant entries. A single match opens directly; multiple matches use a selection menu. Ownership-unknown entries remain non-clickable. The tooltip contains the localized names only.
- Merchant item rows preserve shift-link and modified preview interactions through the native item-link handler. Alt-left-click remains reserved for BarbaCraft component details.
- Merchant component rows now show the native item tooltip without extra quantity, bag, bank, vendor, or snapshot lines. Other addons can enrich the native tooltip through their own supported hooks.
- The transmog marker is requested at 150% of the prior icon size, clamped to available row height, and its true width is included in the reserved marker space. No row height is changed.
- Recipe counts keep their existing meaning and styling: `[n]` is confirmed, `(n)` is potential using remembered bank stock. Merchant delivery counts are unchanged.

## Validation and limits

Targeted LuaJIT tests cover recipe marker tooltips/navigation, merchant item interactions, recipe tooltips, and count formatting. The complete test suite and package checks are recorded in the release report. LuaJIT is Lua 5.1 compatible, but the standalone Lua 5.1 executable could not start on this host because Windows rejected a relocated system DLL.

The final appearance and tooltip composition must still be checked in WoW Forever. Automated Lua tests cannot prove the absence of taint or validate addon interaction order with Auctionator and other live addons.

