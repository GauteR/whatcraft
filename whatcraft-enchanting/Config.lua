WhatCraft = WhatCraft or {}

WhatCraft.Config = {
  ENABLED = true, -- false = no slash module, scan or UI
  ADDON_NAME = "WhatCraft: Enchanting",
  MODULE = "enchanting",
  PROFESSION = "Enchanting", -- English client profession name
  SLASH_COMMAND = "/whatcraft",
  COLOR = "ffc29bff", -- light purple: the row count and tooltip headings
  SOURCE_COLORS = { bank = "ffc29bff", alts = "ff69ccf0", gbank = "ff8ce08c" }, -- reagent lines only
  REAGENT_SOURCES = true, -- default of the user setting "source line under the reagents"
  -- Defaults only; the user value lives in WhatCraftDB.settings.
  SOURCES = { bank = true, alts = true, gbank = false },
  VERSION = "0.1.0",
}
