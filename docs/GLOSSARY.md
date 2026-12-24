# Glossary - WhatCraft

Scope: **World of Warcraft: Forever** (`Interface: 16001`). Generic terms are in the workspace `docs/GLOSSARY.md`.

| Term | Meaning |
| --- | --- |
| **Source** | Where mats come from: `bank` (current character's bank), `alts` (bags + bank of other characters), `gbank` (current guild's bank). Own bags are always pooled and are not a source. |
| **Snapshot** | `{ [itemID] = count }` captured from bags, bank or a guild bank tab, with an `updated` epoch. |
| **Craftable count** | Times a recipe can be crafted: the minimum over reagents of `floor(stock / needed)` (`Craftable.Count`). |
| **Pool** | Merged stock of own bags plus all enabled sources. The row total is the craftable count on the pool, not the sum of per-source counts. |
| **Extra** | Pool craftable count minus the bags-only count: what stored sources add beyond bags (used internally). The purple row number is the pooled total. |
| **Breakdown** | Per-source counts plus the pooled total for one recipe (`Stock.Breakdown`). |
| **Module** | A WhatCraft module selected by the first word after `/whatcraft` (a profession name in lowercase, for example `enchanting` or `tailoring`; all share one handler). |
| **Character key** | `Name-Realm` (spaces removed); key of `WhatCraftDB.characters`. |
| **Options page** | Settings canvas page (Esc > Options > AddOns). Writes `WhatCraftDB.settings` at once: `bank`, `alts`, `gbank`. |
| **Frozen bank** | The bank cannot be read when closed, so the last snapshot from the open bank is kept. |
| **Profession mode** | `auto` (follow `Config.PROFESSIONS`), `on` or `off`, per profession, in `WhatCraftDB.settings.professions`. |
| **Intermediate craft** | A reagent that is itself craftable (for example a bolt of cloth from loose cloth). With a known sub-recipe, `Craftable.Count` covers missing units by crafting them one level deep; raw mats are shared across all reagents of the recipe, so nothing is counted twice. |
| **Intermediate index** | `Craftable.BuildIntermediates`: known recipes of the open profession keyed by output item, built lazily in `RecipeList.lua` and dropped on `TRADE_SKILL_LIST_UPDATE`. Gated by `Config.EXPAND_INTERMEDIATES`. |
| **Essence conversion** | Right-click item conversion, 3 lesser essence = 1 greater and 1 greater = 3 lesser. Not a recipe, so `Craftable.ESSENCE_PAIRS` lists the item ids and `Craftable.EssenceRecipes` turns them into intermediates. Gated by `Config.ESSENCE_CONVERSION`. |
| **Vendor material** | An item vendors always sell (thread, simple wood, empty vials). Listed in `VendorItems.lua`; `Craftable.Count` treats it as unlimited stock, so it never limits the count. A recipe made only of vendor materials counts 0 (no row). Gated by `Config.VENDOR_INFINITE`. |
