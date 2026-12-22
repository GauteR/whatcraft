WhatCraft = WhatCraft or {}
WhatCraft.EnchantingCore = {}
local Core = WhatCraft.EnchantingCore

local SOURCE = { bank = true, alts = true, gbank = true }

-- Returns cmd, a, b: "status" | "source", name, value | "forget", name | "scan" | "help".
function Core.ParseArg(text)
  local words = {}
  for w in tostring(text or ""):gmatch("%S+") do words[#words + 1] = w end
  local first = words[1] and words[1]:lower()
  if not first then return "status" end
  if SOURCE[first] then
    local v = words[2] and words[2]:lower() or "toggle"
    if v ~= "on" and v ~= "off" and v ~= "toggle" then return "help" end
    return "source", first, v
  elseif first == "forget" and words[2] then
    return "forget", words[2]
  elseif first == "options" or first == "config" then
    return "options"
  elseif first == "scan" then
    return "scan"
  elseif first == "status" then
    return "status"
  end
  return "help"
end

function Core.ApplyToggle(current, value)
  if value == "on" then return true end
  if value == "off" then return false end
  if value == "toggle" then return not current end
  return nil
end

-- Everything below needs the WoW client.
local Config = WhatCraft.Config
if not (CreateFrame and Config and Config.ENABLED) then return end

local Stock = WhatCraft.Stock
local L = function(...) return WhatCraft:T(...) end
local sessionDB

function WhatCraft.GetDB()
  if WhatCraftDB == nil or type(WhatCraftDB) == "table" then WhatCraftDB = Stock.EnsureDB(WhatCraftDB) end
  if type(WhatCraftDB) ~= "table" then
    -- Lua fallback when SavedVariables are missing: session-only table.
    if not sessionDB then
      sessionDB = Stock.EnsureDB({})
      print(WhatCraft.L.PREFIX .. " " .. L("NO_SV"))
    end
    return sessionDB
  end
  return WhatCraftDB
end

function WhatCraft.Context()
  local name = UnitName("player")
  local realm = GetRealmName and GetRealmName() or ""
  local guild = GetGuildInfo and GetGuildInfo("player")
  return { char = Stock.CharacterKey(name, realm), guild = guild and (guild .. "-" .. realm:gsub("%s", "")) or nil }
end

local function Say(msg)
  DEFAULT_CHAT_FRAME:AddMessage(WhatCraft.L.PREFIX .. " " .. msg)
end

local function Status()
  local db = WhatCraft.GetDB()
  Say(L("STATUS_HEADER"))
  for _, name in ipairs(WhatCraft.Professions.Names(Config)) do
    local mode = WhatCraft.Professions.Mode(db, name)
    local enabled = WhatCraft.Professions.IsEnabled(name, Config, db)
    Say(L("STATUS_PROFESSION", name, L("MODE_" .. mode), enabled and L("ON") or L("OFF")))
  end
  for _, key in ipairs(Stock.SOURCES) do
    Say(L("STATUS_SOURCE", L("SOURCE_" .. key), db.settings[key] and L("ON") or L("OFF")))
  end
  local now = time()
  local keys = {}
  for k in pairs(db.characters) do keys[#keys + 1] = k end
  table.sort(keys)
  if #keys == 0 then Say("  " .. L("STATUS_NO_DATA")) end
  for _, k in ipairs(keys) do
    Say(L("STATUS_CHAR", k, Stock.Age(db.characters[k].updated, now) or "?"))
  end
  for g, rec in pairs(db.guilds) do
    Say(L("STATUS_GUILD", g, Stock.Age(rec.updated, now) or "?"))
  end
end

local function Handle(args)
  local cmd, a, b = Core.ParseArg(args)
  local db = WhatCraft.GetDB()
  if cmd == "status" then
    Status()
  elseif cmd == "source" then
    db.settings[a] = Core.ApplyToggle(db.settings[a], b)
    Say(L("SET", L("SOURCE_" .. a), db.settings[a] and L("ON") or L("OFF")))
    if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
    if WhatCraft.Options and WhatCraft.Options.Refresh then WhatCraft.Options:Refresh() end
  elseif cmd == "forget" then
    if Stock.Forget(db, a) then Say(L("FORGOT", a)) else Say(L("FORGOT_MISSING", a)) end
    if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
    if WhatCraft.Options and WhatCraft.Options.Refresh then WhatCraft.Options:Refresh() end
  elseif cmd == "options" then
    if WhatCraft.Options and WhatCraft.Options.Open then WhatCraft.Options:Open() end
  elseif cmd == "scan" then
    WhatCraft.Scanner.ScanBags()
    Say(L("SCANNED"))
    if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
  else
    Say(L("HELP"))
  end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
  WhatCraft.GetDB()
  -- One module name per supported profession, all on the same handler: sources, settings and
  -- stored data are account-wide.
  for _, module in ipairs(WhatCraft.Professions.ModuleNames(Config)) do
    WhatCraft.Dispatch.Register(module, Handle)
  end
  WhatCraft.Dispatch.Install()
end)
