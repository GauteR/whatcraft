# WhatCraft

World of Warcraft: **Forever** addon (`Interface: 16001`) that shows, in the Professions window, how many times each recipe can be crafted from the materials you have stored, and from which source they come. Supported professions: **Enchanting**; more will follow. Each profession can be set to Auto, On or Off in Options.

## Sources

| Source | Contents | Default |
| --- | --- | --- |
| Bank | The current character's bank (scanned when you open it) | on |
| Alts | Bags and bank of every other character, from the account-wide database | on |
| Guild bank | The current guild's bank (scanned when you open it) | **off** |

The current character's bags are always counted (the game shows them natively).

Each recipe row gets a purple `[N]` (hidden when 0): the total number of crafts from your bags plus all enabled stored sources pooled, so mats spread over bank, alts and guild bank still add up. The recipe tooltip lists the count per source (bags, bank, alts, guild bank) and the total; the total is computed from the combined stock, so it can be higher than the per-source numbers add up to.

In the recipe pane, a text block below the reagents shows where the stored mats are. First one line with the crafts each stored source gives for the whole recipe, for example `Bank 3 | Alts 2` (a source counts only when it covers every reagent by itself). Then one line per reagent your bags do not cover, with the crafts that reagent alone allows from each enabled source (items held divided by items needed, never more than the row number), for example `Bolt of Silk Cloth: Bank 1 | Alts 2`. This explains the row number when the mats are spread over several sources. Bags are shown by the game; sources that are off or empty are left out. It is always on; `Config.REAGENT_SOURCES = false` is a developer flag that removes it.

## Options

Esc > Options > AddOns > WhatCraft, or `/whatcraft <profession> options`. Settings are saved at once for the whole account:

- **Professions:** Auto (follows the addon default), On or Off per profession.
- **Sources:** Bank, Alts, Guild bank (off by default).
- **Stored data:** every recorded character and guild with its age, a Forget button per character, and Rescan bags.

## Data

Every character records its bags (on login, logout and bag change) and bank (while the bank is open) into the account-wide SavedVariables `WhatCraftDB`, keyed `Name-Realm`. Alt data is as fresh as that alt's last session.

## Slash commands

The `/whatcraft` root is shared by all WhatCraft modules; the first word selects the module.

| Command | Effect |
| --- | --- |
| `/whatcraft` | List loaded modules |
| `/whatcraft <profession>` | Status: source toggles, stored characters and snapshot ages |
| `/whatcraft <profession> bank\|alts\|gbank [on\|off\|toggle]` | Enable or disable a source (toggle if no value) |
| `/whatcraft <profession> forget <Name-Realm>` | Remove a stored character |
| `/whatcraft <profession> scan` | Rescan bags now |
| `/whatcraft <profession> options` | Open the settings page |

`Config.ENABLED = false` removes the slash module, scanning and UI.

## Development

- Pure Lua tests: `lua tests/test_craftable.lua` (and `test_stock`, `test_core`, `test_dispatch`).
- Local install: `scripts/publish-local.ps1` (or `.sh`), then `/reload` in game.
- Release: [`docs/RELEASE.md`](docs/RELEASE.md). Terms: [`docs/GLOSSARY.md`](docs/GLOSSARY.md).

No third-party libraries. Licence: MIT.
