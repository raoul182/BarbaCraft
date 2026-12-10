# BarbaCraft 0.5.0 — Merchant Reputation data research

Status: research only; no item or quest records are approved for the production catalog.

## Build scope

The target is WoW Forever 1.60.1.71346 (`wowf`). The interface-code reference is the
Forever export at `reckhou/WoWBlzCode` commit `f3b59e71439cbcdf36201f25943193b9d91408a6`.
Retail and Classic data must not be used as automatic fallbacks.

## Confirmed system-level facts

- Forever has Craftsman's Writs and Waylaid Crates as separate delivery systems.
- Craftsman's Writ quests became one-time completions in Blizzard's 2026-12-08 hotfix.
- The hotfix lists 175/225/300 reputation for Journeyman/Expert/Artisan writs and
  separately defines two multi-delivery quests with their own rewards.
- A crate's stock state and its accepted material alternatives matter; an empty crate
  cannot be treated as a delivery-ready crate.

## Candidate IDs (not verified for production)

A Forever addon index reports candidate item-ID ranges 248682–248713 for Waylaid crates
and 264011–264160 for Craftsman's Writs. This is a third-party index lead, not primary
verification of each ID, French name, state, requirement, completion restriction, or
reward. These ranges are deliberately absent from `MerchantReputationData.lua` until
cross-checked against the exact Forever client data and in-game item/quest behavior.

Lead source: [Raik's Easy Waylaids](https://www.curseforge.com/wow/addons/raiks-easy-waylaids).
The system-level hotfix notes are published by
[Blizzard](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-8-2026).

## Required record fields before production inclusion

- Exact Forever item ID and French client name/icon.
- Category and state (sealed, unfilled, stocked, or writ variant).
- Quest ID and whether completion is unique, plus a reliable completed-quest check.
- Required item alternatives and quantities, including bind/equipment constraints.
- Individual reputation/currency/money/item rewards, separate from multi-delivery quest rewards.
- Faction ID and delivery NPC/location where verified.
- Source, build, verification date, and confidence for every field.

## Verification gates

1. Cross-check candidate records against exported Forever item and quest data for build 1.60.1.71346.
2. Confirm localized tooltip/objective text and live state transitions in the client.
3. Test item-start, completed and duplicate writ cases, and each crate state.
4. Only then mark each record `verified = true` and allow it into the UI.

## Data schema draft

Verified records will include itemID, 
ame (French), icon, category (orders or crates), equirements (rows with quantity and itemIDs alternatives), completion restrictions, deliveryCap, individual rewards, faction, and an optional verified delivery NPC. Every field remains blank or unknown until its source is validated.
