# WhatCraft

Shows, in the Professions window of **World of Warcraft: Forever**, how many times you can craft each recipe from the materials you own: in your bags, your bank, on your alts and, if you want, in the guild bank. It works for **Enchanting** and **Tailoring**.

## What it does

- **Count on each recipe**: a purple `[N]` next to the recipe name tells you how many you can craft. It is hidden when the answer is 0.
- **Materials are pooled**: mats spread over bags, bank, alts and guild bank add up, so you see what you could craft if you gathered them.
- **Tooltip breakdown**: hover a recipe to see the count per source (bags, bank, alts, guild bank) and the total. The total comes from all mats combined, so it can be higher than the per-source numbers added together.
- **"Crafts:" line**: under the reagents of the selected recipe, a line such as `Crafts: Bags: 2 Bank: 1 Alts: 2` shows what each source adds. Bags count first, then bank, alts and guild bank, so the numbers add up to the count on the row. Sources that add nothing are left out.
- **Craftable reagents count**: if a recipe needs something you can craft yourself (for example a bolt of cloth), loose materials for it count too. Only recipes your character knows in the open profession are used, one step deep. Shared materials are never counted twice.
- **Essence conversions count**: lesser and greater essences convert by right-click (3 lesser = 1 greater, 1 greater = 3 lesser), so a recipe that needs one kind also counts the other.
- **Vendor materials never limit the count**: thread, simple wood and empty vials are always sold by vendors, so a recipe is limited only by the materials you cannot just buy. A recipe made only of such items shows no count.
- **Remembers your alts**: each character records its bags and bank, so your other characters' mats count too. An alt's data is as fresh as its last login.

## Install

1. Copy the `whatcraft` folder into your Forever AddOns folder, for example `World of Warcraft\_forever_\Interface\AddOns\whatcraft`.
2. Restart the game, or log out and back in. After later updates, `/reload` is enough.
3. Enable **WhatCraft** in the character addon list if it is off.
4. Log in once on each alt so WhatCraft can record its bags. Open the bank on each to record that too.

No other addons are needed.

## Using it

Open your Enchanting or Tailoring window. The counts appear by themselves.

### What gets counted

| Source | What it holds | When it is read | Default |
| --- | --- | --- | --- |
| Bags | This character's bags | At login and whenever your bags change | always on |
| Bank | This character's bank | While the bank is open | on |
| Alts | Bags and bank of your other characters | From what they recorded last time | on |
| Guild bank | Your guild's bank | When you open it, only if this source is on | **off** |

### Commands

Every command starts with a profession: `enchanting` or `tailoring`. They all share the same settings, so either one works.

| Command | What it does |
| --- | --- |
| `/whatcraft` | Lists the professions you can use in commands. |
| `/whatcraft enchanting` or `/whatcraft enchanting status` | Shows each profession's mode, which sources are on, and the stored characters and guilds with how old their data is. |
| `/whatcraft enchanting bank [on\|off\|toggle]` | Turns the bank source on or off. With no value it toggles. |
| `/whatcraft enchanting alts [on\|off\|toggle]` | Same for alts. |
| `/whatcraft enchanting gbank [on\|off\|toggle]` | Same for the guild bank. |
| `/whatcraft enchanting forget <Name-Realm>` | Deletes a stored character. |
| `/whatcraft enchanting scan` | Reads your bags again now. |
| `/whatcraft enchanting options` (or `config`) | Opens the settings page. |

### Options

Open **Esc → Options → AddOns → WhatCraft**, or use the `options` command. Changes are saved at once for your whole account.

- **Professions**: set each profession to Auto, On or Off. Auto follows the addon's default (both are on). Click to change.
- **Sources**: tick Bank, Alts and Guild bank.
- **Stored data**: every recorded character and guild, with how old the data is. Each character has a **Forget** button. **Rescan bags** reads your bags again.

## Settings

Most players only need the Options page. Developers can change the defaults in `whatcraft/Config.lua`, then `/reload`.

| Setting | Default | What it does |
| --- | --- | --- |
| `ENABLED` | `true` | Master switch. `false` turns off the command, scanning and display. |
| `PROFESSIONS` | `{ Enchanting = true, Tailoring = true }` | Supported professions and whether each is on under Auto. |
| `SOURCES` | `{ bank = true, alts = true, gbank = false }` | Default source settings before you change them in Options. |
| `EXPAND_INTERMEDIATES` | `true` | Count reagents that you can craft from raw materials (bolts of cloth). |
| `ESSENCE_CONVERSION` | `true` | Count lesser/greater essence conversions. |
| `VENDOR_INFINITE` | `true` | Vendor-sold materials (thread, simple wood, vials) never limit the count. |
| `REAGENT_SOURCES` | `true` | Show the "Crafts:" line under the reagents. |
| `COLOR` | `"ffc29bff"` | Colour of the `[N]` count and tooltip headings (light purple). |
| `SOURCE_COLORS` | bank `"ffc29bff"`, alts `"ff69ccf0"`, gbank `"ff8ce08c"` | Colour of each source in the "Crafts:" line. |
| `ADDON_NAME` | `"WhatCraft"` | Name of the Options page. |
| `SLASH_COMMAND` | `"/whatcraft"` | The slash command to register. |
| `VERSION` | `"1.2.1"` | Version shown on the Options page. The packaged TOC gets its version from `@project-version@`. |

Your settings and the recorded bags, banks and guild banks are kept account-wide in the `WhatCraftDB` SavedVariables, keyed by `Name-Realm`.

## Development

### Tests

You need `lua` on your PATH. From the repo root:

```bash
for f in tests/test_*.lua; do lua "$f"; done
```

There are nine test files: `test_config_professions`, `test_core`, `test_craftable`, `test_dispatch`, `test_professions`, `test_scanner`, `test_stock`, `test_release_meta` and `test_changelog_meta`.

### Install locally

```bash
./scripts/publish-local.sh
```

```powershell
.\scripts\publish-local.ps1
```

This copies the addon into your Forever AddOns folder. Override the target with `--destination` / `-Destination`, the `WHATCRAFT_FOREVER_ADDONS` environment variable, or `scripts/forever-addons.path`. Then `/reload` in game.

### Release

```bash
./scripts/release.sh --dry-run
```

```powershell
.\scripts\release.ps1 -DryRun
```

See [`docs/RELEASE.md`](docs/RELEASE.md).

### Docs

| Doc | Contents |
| --- | --- |
| [`docs/GLOSSARY.md`](docs/GLOSSARY.md) | Addon-specific terms |
| [`docs/RELEASE.md`](docs/RELEASE.md) | Packaging and release to CurseForge / GitHub |
| [`docs/CURSEFORGE.md`](docs/CURSEFORGE.md) | Store description for CurseForge / Wago |
| [`CHANGELOG.md`](CHANGELOG.md) | Release history |

## License

[MIT](LICENSE) © 2026 GauteR
