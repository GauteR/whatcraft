WhatCraft = WhatCraft or {}

WhatCraft.L = {
  PREFIX = "|cffa335eeWhatCraft|r",
  STATUS_HEADER = "Enchanting - sources:",
  STATUS_SOURCE = "  %s: %s",
  STATUS_CHAR = "  %s (updated %s ago)",
  STATUS_GUILD = "  guild %s (updated %s ago)",
  STATUS_NO_DATA = "no data yet",
  ON = "on",
  OFF = "off",
  SOURCE_bags = "Bags",
  SOURCE_bank = "Bank",
  SOURCE_alts = "Alts",
  SOURCE_gbank = "Guild bank",
  TOTAL = "Total (all)",
  TOOLTIP_TITLE = "Craftable from stored mats",
  SET = "%s is now %s.",
  FORGOT = "Removed %s.",
  FORGOT_MISSING = "No stored character named %s.",
  SCANNED = "Bags scanned.",
  HELP = "Usage: /whatcraft enchanting [bank|alts|gbank [on|off|toggle]] | forget <name> | scan",
  MODULES = "Loaded modules: %s",
  NO_SV = "SavedVariables not loaded; using session-only data.",
}

function WhatCraft:T(key, ...)
  local s = WhatCraft.L[key] or key
  if select("#", ...) > 0 then return string.format(s, ...) end
  return s
end
