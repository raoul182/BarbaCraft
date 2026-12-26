# BarbaCraft 0.5.0-alpha13-dev.21

## Changes

- Account appearance collection is enabled by default only on WoW Forever 1.60.1.71619. The marker prioritizes the appearance state, so an uncollected individual source does not trigger a warning when the appearance is already collected. `/barbacrafttransmog on` and `off` remain available.
- Identified sealed crates display as already filled and show the owned count; no component preparation is calculated. Verified Apprentice Ingots crate choices are 20 Copper Bars, or 20 Tin Bars, or 10 Bronze Bars.
- Refreshing Spring Water is added to the ordinary unlimited-supply whitelist with a variable reference price. Empty Vial remains eligible.
- The profession scanner deduplicates recipes, checks successful writes, and separates learned recipes from stored records. Tab changes no longer repeat diagnostics in chat.
- Merchant detail labels adapt to their available width; the Alt-click summary provides more room for the remembered-bank label.
- Remembered bank data, tracker isolation, and tracking protections are preserved.

## Validation

All 29 Lua suites pass under Lua 5.1. In-client rendering and absence of Lua Taint still require in-game validation. This delivery does not install the version.
