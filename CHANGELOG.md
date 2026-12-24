# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [1.3.0] - 2026-12-23

### Added

- count lesser/greater essence conversions (#27) (#28)
- wire intermediate crafts index into recipe list (#15) (#25)
- expand intermediate crafts in Craftable.Count (#15) (#24)

### Changed

- sync agent skills and rules

## [1.2.2] - 2026-12-23

### Changed

- bump version to 1.2.2
- sync agent skills and rules
- rewrite README in plain language and align with code

## [1.2.1] - 2026-12-23

### Changed

- Update Config.lua

### Fixed

- read the reagent bag as a player bag, not as bank

## [1.2.0] - 2026-12-22

### Changed

- PR B: Enable Tailoring (#13) (#17)
- PR A: Generalise to a profession set (#12) (#16)

## [1.1.0] - 2026-12-22

### Changed

- Update Config.lua
- rename addon whatcraft-enchanting to whatcraft (#11)

## [1.0.2] - 2026-12-21

### Changed

- Update Config.lua

### Fixed

- keep addon state off Blizzard frames and tables (taint blocked UseContainerItem)

## [1.0.1] - 2026-12-21

### Changed

- Update Config.lua

### Fixed

- guard row script hooks (rows do not support OnClick)

## [1.0.0] - 2026-12-21

### Added

- row shows extra crafts from stored sources beyond bags
- hook the Professions window (ProfessionsFrame) instead of classic TradeSkill API
- scaffold WhatCraft: Enchanting

### Changed

- bump to v1.0.0
- Enchanting - reagent source line, guild bank, Options page (#1)
- trace switch and late rescan for bank changes
- debug reagent schematic for visible recipes
- debug dump of Professions window structure

### Fixed

- do not overwrite stored bags/bank with an unreadable (empty) read at logout
- hide own count when the native count already shows it
- rescan bags and bank on bank slot events, coalesced
- draw craftable count as separate row text so truncation cannot clip it
- tolerate Professions row field names, dump row data in debug
- persist WhatCraftDB, add debug command
- use GUILDBANKBAGSLOTS_CHANGED, tolerate unknown events
