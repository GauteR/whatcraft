-- Which professions WhatCraft handles. Pure logic (no client API) so it is testable with plain Lua.
-- Config.PROFESSIONS = { [English profession name] = enabled by default }.
-- WhatCraftDB.settings.professions[name] = "auto" | "on" | "off" (missing = "auto"):
--   auto follows Config.PROFESSIONS, on forces the profession on, off hides it.
WhatCraft = WhatCraft or {}
WhatCraft.Professions = {}
local P = WhatCraft.Professions

local MODES = { auto = "on", on = "off", off = "auto" }
P.MODES = { "auto", "on", "off" }

local function Flags(config)
  return type(config) == "table" and type(config.PROFESSIONS) == "table" and config.PROFESSIONS or {}
end

function P.IsSupported(name, config)
  return name ~= nil and Flags(config)[name] ~= nil
end

-- Supported profession names, sorted.
function P.Names(config)
  local out = {}
  for name in pairs(Flags(config)) do out[#out + 1] = name end
  table.sort(out)
  return out
end

-- Slash module names: the supported names, lowercased.
function P.ModuleNames(config)
  local out = P.Names(config)
  for i, name in ipairs(out) do out[i] = name:lower() end
  return out
end

function P.Mode(db, name)
  local settings = type(db) == "table" and db.settings
  local stored = type(settings) == "table" and type(settings.professions) == "table" and settings.professions[name]
  if MODES[stored] then return stored end
  return "auto"
end

function P.IsEnabled(name, config, db)
  if not P.IsSupported(name, config) then return false end
  local mode = P.Mode(db, name)
  if mode == "on" then return true end
  if mode == "off" then return false end
  return Flags(config)[name] == true
end

function P.NextMode(mode)
  return MODES[mode] or "auto"
end
