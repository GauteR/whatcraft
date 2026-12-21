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
  elseif first == "layout" then
    return "layout"
  elseif first == "trace" then
    return "trace"
  elseif first == "debug" then
    return "debug"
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
  elseif cmd == "trace" then
    WhatCraft.trace = not WhatCraft.trace
    Say("trace " .. (WhatCraft.trace and L("ON") or L("OFF")))
  elseif cmd == "debug" then
    WhatCraft.Debug(Say)
    WhatCraft.DebugFrames(Say)
    WhatCraft.DebugFirstRecipe(Say)
    WhatCraft.DebugForm(Say)
  elseif cmd == "options" then
    if WhatCraft.Options and WhatCraft.Options.Open then WhatCraft.Options:Open() end
  elseif cmd == "layout" then
    WhatCraft.DebugLayout(Say)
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
  WhatCraft.Dispatch.Register(Config.MODULE, Handle)
  WhatCraft.Dispatch.Install()
end)

-- Prints which trade skill / profession APIs and frames this client has.
function WhatCraft.Debug(say)
  local function has(name) return _G[name] ~= nil and "yes" or "no" end
  for _, n in ipairs({ "GetTradeSkillLine", "GetTradeSkillNumReagents", "GetTradeSkillReagentItemLink",
    "TradeSkillFrame", "TradeSkillFrame_Update", "TradeSkillSkill1", "ProfessionsFrame", "CraftFrame",
    "GetCraftNumReagents", "C_TradeSkillUI" }) do
    say(n .. ": " .. has(n))
  end
  if C_TradeSkillUI then
    local fns = {}
    for k, v in pairs(C_TradeSkillUI) do
      if type(v) == "function" and (k:find("Recipe") or k:find("Line") or k:find("Profession")) then fns[#fns + 1] = k end
    end
    table.sort(fns)
    say("C_TradeSkillUI: " .. table.concat(fns, ", "))
  end
  local line = GetTradeSkillLine and GetTradeSkillLine()
  say("GetTradeSkillLine() = " .. tostring(line))
  local info = C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
  if info then say("BaseProfessionInfo.professionName = " .. tostring(info.professionName)) end
  local db = WhatCraft.GetDB()
  local n = 0
  for _ in pairs(db.characters[WhatCraft.Context().char] and db.characters[WhatCraft.Context().char].bags or {}) do n = n + 1 end
  say("own bag item kinds stored: " .. n)
end

function WhatCraft.DebugFrames(say)
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local list = page and page.RecipeList
  local box = list and list.ScrollBox
  say("CraftingPage: " .. tostring(page ~= nil) .. ", RecipeList: " .. tostring(list ~= nil) ..
    ", ScrollBox: " .. tostring(box ~= nil) .. ", RegisterCallback: " .. tostring(box and box.RegisterCallback ~= nil))
  local shown = 0
  if box and box.ForEachFrame then
    box:ForEachFrame(function(row)
      shown = shown + 1
      if shown == 1 then
        local node = row.GetElementData and row:GetElementData()
        local data = node and node.GetData and node:GetData()
        say("row1: Label=" .. tostring(row.Label ~= nil) .. ", Init=" .. tostring(row.Init ~= nil) ..
          ", recipeID=" .. tostring(data and data.recipeInfo and data.recipeInfo.recipeID))
      end
    end)
  end
  say("visible rows: " .. shown)
end

local function Keys(t, limit)
  local out = {}
  if type(t) ~= "table" then return tostring(t) end
  for k, v in pairs(t) do
    if type(k) == "string" then out[#out + 1] = k .. ":" .. type(v):sub(1, 1) end
  end
  table.sort(out)
  return table.concat(out, " ", 1, math.min(#out, limit or 60))
end

function WhatCraft.DebugStructure(say)
  local pf = ProfessionsFrame
  say("ProfessionsFrame keys: " .. Keys(pf, 40))
  local page = pf and pf.CraftingPage
  say("CraftingPage keys: " .. Keys(page, 50))
  local list = page and (page.RecipeList or page.RecipeScrollFrame)
  say("RecipeList keys: " .. Keys(list, 40))
  local box = list and list.ScrollBox
  say("ScrollBox keys: " .. Keys(box, 30))
  say("scrollbox fns: ForEachFrame=" .. tostring(box and box.ForEachFrame ~= nil) ..
    " GetFrames=" .. tostring(box and box.GetFrames ~= nil) ..
    " RegisterCallback=" .. tostring(box and box.RegisterCallback ~= nil))
  if box and box.ForEachFrame then
    local n = 0
    box:ForEachFrame(function(row)
      n = n + 1
      if n == 1 then say("row1 keys: " .. Keys(row, 50)) end
    end)
  end
  say("TradeSkillFrame=" .. tostring(TradeSkillFrame ~= nil) .. " CraftFrame=" .. tostring(CraftFrame ~= nil))
end

function WhatCraft.DebugForm(say)
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local form = page and page.SchematicForm
  say("SchematicForm keys: " .. Keys(form, 60))
  local n = 0
  for kind, group in pairs(form and form.reagentSlots or {}) do
    if type(group) == "table" then
      for i, slot in pairs(group) do
        n = n + 1
        if n <= 2 then
          say(("slot %s/%s: schematic=%s Text=%s keys: %s"):format(tostring(kind), tostring(i),
            tostring(type(slot) == "table" and slot.reagentSlotSchematic ~= nil),
            tostring(type(slot) == "table" and slot.Text ~= nil), Keys(slot, 40)))
        end
      end
    end
  end
  say("reagent slots found: " .. n .. ", source line placement: " .. tostring(form and form.whatCraftPlacement) ..
    ", extraSlotFrames: " .. tostring(form and type(form.extraSlotFrames) == "table"))
end

-- Layout of the recipe pane: every named frame/region of the form with its position and anchor.
function WhatCraft.DebugLayout(say)
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local form = page and page.SchematicForm
  if not form then return end
  local names = {}
  for k, v in pairs(form) do
    if type(k) == "string" and type(v) == "table" and v.GetTop and v.IsShown and v:IsShown() then names[#names + 1] = k end
  end
  table.sort(names)
  local keyOf = {}
  for k, v in pairs(form) do
    if type(k) == "string" and type(v) == "table" then keyOf[v] = k end
  end
  for _, k in ipairs(names) do
    local v = form[k]
    local point, rel, relPoint, x, y = v:GetPoint(1)
    say(("%s top=%s bottom=%s anchor=%s>%s.%s %s,%s"):format(k, tostring(v:GetTop() and math.floor(v:GetTop())),
      tostring(v:GetBottom() and math.floor(v:GetBottom())), tostring(point), tostring(rel and keyOf[rel] or (rel and "?" or "nil")),
      tostring(relPoint), tostring(x and math.floor(x)), tostring(y and math.floor(y))))
  end
  local n = 0
  for kind, group in pairs(form.reagentSlots or {}) do
    if type(group) == "table" then
      for i, slot in pairs(group) do
        if type(slot) == "table" and slot.GetTop then
          n = n + 1
          say(("slot %s/%s top=%s bottom=%s"):format(tostring(kind), tostring(i), tostring(math.floor(slot:GetTop() or 0)), tostring(math.floor(slot:GetBottom() or 0))))
        end
      end
    end
  end
end

function WhatCraft.DebugRows(say)
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local box = page and page.RecipeList and page.RecipeList.ScrollBox
  if not (box and box.ForEachFrame) then return end
  local n = 0
  box:ForEachFrame(function(row)
    n = n + 1
    if n > 6 then return end
    local node = row.GetElementData and row:GetElementData()
    local data = node and node.GetData and node:GetData()
    local info = type(data) == "table" and data.recipeInfo
    say(("row%d Label=%s ButtonText=%s data[%s] recipeInfo[%s]"):format(n, tostring(row.Label ~= nil),
      tostring(row.ButtonText ~= nil), Keys(data, 20), Keys(info, 25)))
  end)
end

function WhatCraft.DebugFirstRecipe(say)
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local box = page and page.RecipeList and page.RecipeList.ScrollBox
  if not (box and box.ForEachFrame and WhatCraft.DebugRecipe) then return end
  local shown = 0
  box:ForEachFrame(function(row)
    local node = row.GetElementData and row:GetElementData()
    local data = node and node.GetData and node:GetData()
    local info = type(data) == "table" and data.recipeInfo
    if info and info.recipeID and shown < 2 then
      shown = shown + 1
      say("label text: " .. tostring(row.Label and row.Label:GetText()))
      WhatCraft.DebugRecipe(say, info.recipeID)
    end
  end)
end
