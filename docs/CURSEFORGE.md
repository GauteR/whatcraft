<!--
  CurseForge / Wago project description for WhatCraft.
  Copy everything below the horizontal rule into the project description (Markdown mode).
  Do not ship this file inside the AddOns zip.
-->

---

# WhatCraft

Profession helpers for **World of Warcraft: Forever**: see how many times each recipe can be crafted from the materials you have stored. Supported: **Enchanting**, **Tailoring**. Each profession can be set to Auto, On or Off in the settings.

## Features

- A purple `[N]` on each recipe row: the crafts from your bags plus all enabled stored mats pooled
- A tooltip breakdown per source: **Bank**, **Alts**, **Guild bank**
- A line under the reagents showing how many crafts each stored source gives for the whole recipe
- Craftable reagents (such as bolts of cloth) count too: loose materials for a recipe you know are included
- Lesser and greater essences count as each other (3 lesser = 1 greater)
- Materials sold by vendors (thread, simple wood, empty vials) never limit the craft count
- Scans your bank when you open it and remembers every character in an account-wide database
- Guild bank scanning is optional and off by default

## Settings

Esc > Options > AddOns > WhatCraft: choose which sources are counted and manage stored characters.

## Commands

- `/whatcraft <profession>` - status
- `/whatcraft <profession> bank|alts|gbank [on|off|toggle]` - choose sources
- `/whatcraft <profession> forget <Name-Realm>` - remove a stored character
- `/whatcraft <profession> scan` - rescan bags
- `/whatcraft <profession> options` - open the settings page

Alt data is as fresh as that alt's last session.
