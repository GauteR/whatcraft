WhatCraft = WhatCraft or {}

WhatCraft.Config = {
  ENABLED = true, -- false = no slash module, scan or UI
  ADDON_NAME = "WhatCraft",
  -- Feature flag per profession (English client profession name). The user can override it per
  -- profession in Options (WhatCraftDB.settings.professions: auto follows this table, on, off).
  PROFESSIONS = { Enchanting = true, Tailoring = true },
  SLASH_COMMAND = "/whatcraft",
  COLOR = "ffc29bff", -- light purple: the row count and tooltip headings
  SOURCE_COLORS = { bank = "ffc29bff", alts = "ff69ccf0", gbank = "ff8ce08c" }, -- reagent lines only
  EXPAND_INTERMEDIATES = true, -- feature flag: count reagents that can be crafted (bolts of cloth) from raw mats
  ESSENCE_CONVERSION = true, -- feature flag: count lesser/greater essence right-click conversions (3 lesser = 1 greater)
  VENDOR_INFINITE = true, -- feature flag: vendor-sold mats (thread, simple wood, vials) never limit the craft count
  REAGENT_SOURCES = true, -- feature flag: source line under the reagents
  -- Defaults only; the user value lives in WhatCraftDB.settings.
  SOURCES = { bank = true, alts = true, gbank = false },
  VERSION = "1.3.0",
}
