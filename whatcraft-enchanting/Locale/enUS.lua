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
  OPTIONS_OPEN_FAILED = "Could not open the settings page; use Esc > Options > AddOns.",

  -- Options page
  OPTIONS_VERSION_FMT = "Version %s",
  OPTIONS_HELP = "Shows how many Enchanting recipes you can craft from mats stored in your bank, on alts and in the guild bank. Settings are saved for the whole account.",
  OPTIONS_SECTION_SOURCES = "Sources",
  OPTIONS_SECTION_DISPLAY = "Display",
  OPTIONS_SECTION_DATA = "Stored data",
  OPTIONS_LABEL_bank = "Bank",
  OPTIONS_LABEL_alts = "Alts",
  OPTIONS_LABEL_gbank = "Guild bank",
  OPTIONS_TIP_bank_TITLE = "Bank",
  OPTIONS_TIP_bank_BODY = "Count mats in this character's bank. The bank is scanned when you open it.",
  OPTIONS_TIP_alts_TITLE = "Alts",
  OPTIONS_TIP_alts_BODY = "Count mats in the bags and bank of your other characters. An alt is recorded when it plays with the addon installed.",
  OPTIONS_TIP_gbank_TITLE = "Guild bank",
  OPTIONS_TIP_gbank_BODY = "Count mats in the guild bank. It is scanned when you open it, so open each tab once.",
  OPTIONS_LABEL_ROW_COUNT = "Count on recipe rows",
  OPTIONS_TIP_ROW_COUNT_TITLE = "Count on recipe rows",
  OPTIONS_TIP_ROW_COUNT_BODY = "Show the extra crafts that stored mats give, beyond your bags, in purple on each recipe row.",
  OPTIONS_LABEL_REAGENT_LINE = "Source line under reagents",
  OPTIONS_TIP_REAGENT_LINE_TITLE = "Source line under reagents",
  OPTIONS_TIP_REAGENT_LINE_BODY = "Show how many crafts each stored source gives for the selected recipe.",
  OPTIONS_DATA_CHAR_FMT = "bags %d / bank %d / %s ago",
  OPTIONS_DATA_CHAR_CURRENT = "this character",
  OPTIONS_DATA_GUILD_FMT = "%d item kinds / %s ago",
  OPTIONS_DATA_NONE = "Nothing stored yet. Characters are recorded when they log in.",
  OPTIONS_FORGET = "Forget",
  OPTIONS_TIP_FORGET_TITLE = "Forget character",
  OPTIONS_TIP_FORGET_BODY = "Remove the stored bags and bank of this character. It is recorded again the next time it plays.",
  OPTIONS_RESCAN = "Rescan bags",
  OPTIONS_TIP_RESCAN_TITLE = "Rescan bags",
  OPTIONS_TIP_RESCAN_BODY = "Read this character's bags again now.",
}

function WhatCraft:T(key, ...)
  local s = WhatCraft.L[key] or key
  if select("#", ...) > 0 then return string.format(s, ...) end
  return s
end
