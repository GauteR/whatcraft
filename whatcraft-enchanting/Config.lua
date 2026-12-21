WhatCraft = WhatCraft or {}

WhatCraft.Config = {
  ENABLED = true, -- false = no slash module, scan or UI
  ADDON_NAME = "WhatCraft: Enchanting",
  MODULE = "enchanting",
  PROFESSION = "Enchanting", -- English client profession name
  SLASH_COMMAND = "/whatcraft",
  COLOR = "ffa335ee",
  -- Defaults only; the user value lives in WhatCraftDB.settings.
  SOURCES = { bank = true, alts = true, gbank = false },
  VERSION = "0.1.0",
}
