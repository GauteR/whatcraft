# Glossary - WhatCraft: Enchanting

Scope: **World of Warcraft: Forever** (`Interface: 16001`). Generic terms are in the workspace `docs/GLOSSARY.md`.

| Term | Meaning |
| --- | --- |
| **Source** | Where mats come from: `bank` (current character's bank), `alts` (bags + bank of other characters), `gbank` (current guild's bank). Own bags are always pooled and are not a source. |
| **Snapshot** | `{ [itemID] = count }` captured from bags, bank or a guild bank tab, with an `updated` epoch. |
| **Craftable count** | Times a recipe can be crafted: the minimum over reagents of `floor(stock / needed)` (`Craftable.Count`). |
| **Pool** | Merged stock of own bags plus all enabled sources. The row total is the craftable count on the pool, not the sum of per-source counts. |
| **Extra** | Pool craftable count minus the bags-only count: what stored sources add. This is the purple row number. |
| **Breakdown** | Per-source counts plus the pooled total for one recipe (`Stock.Breakdown`). |
| **Module** | A WhatCraft addon selected by the first word after `/whatcraft` (this one: `enchanting`). |
| **Character key** | `Name-Realm` (spaces removed); key of `WhatCraftDB.characters`. |
| **Options page** | Settings canvas page (Esc > Options > AddOns). Writes `WhatCraftDB.settings` at once: `bank`, `alts`, `gbank`, `rowCount`, `reagentLine`. |
| **Frozen bank** | The bank cannot be read when closed, so the last snapshot from the open bank is kept. |
