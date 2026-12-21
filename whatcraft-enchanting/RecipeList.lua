-- Shows the craftable count on Enchanting rows in the Professions window and to the row tooltip.
-- Forever uses the modern ProfessionsFrame (C_TradeSkillUI recipe schematics), not the classic TradeSkill API.
WhatCraft = WhatCraft or {}
local Config = WhatCraft.Config
if not (CreateFrame and Config and Config.ENABLED) then return end

local Stock = WhatCraft.Stock

local function IsEnchanting()
  local info = C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
  return info ~= nil and info.professionName == Config.PROFESSION
end

-- Required (basic) reagents of a recipe; quality variants become one entry with `ids`.
local function Reagents(recipeID)
  local out = {}
  local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
  if not schematic then return out end
  local basic = (Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic) or 1
  for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
    if slot.reagentType == basic and (slot.quantityRequired or 0) > 0 then
      local ids = {}
      for _, reagent in ipairs(slot.reagents or {}) do
        if reagent.itemID then ids[#ids + 1] = reagent.itemID end
      end
      if #ids > 0 then out[#out + 1] = { ids = ids, count = slot.quantityRequired } end
    end
  end
  return out
end

local function Breakdown(recipeID)
  return Stock.Breakdown(Reagents(recipeID), WhatCraft.GetDB(), WhatCraft.Context())
end

local function DataOf(row)
  local node = row.GetElementData and row:GetElementData()
  local data = node and node.GetData and node:GetData() or node
  if type(data) ~= "table" and row.GetData then data = row:GetData() end
  return type(data) == "table" and data or nil
end

local function RecipeIdOf(row)
  local data = DataOf(row)
  if not data then return nil end
  local info = data.recipeInfo
  return (type(info) == "table" and info.recipeID) or data.recipeID
end

local function LabelOf(row)
  return row.Label or row.ButtonText or row.Text
end

-- The count is its own right-aligned text on the row: the native label has a fixed width and
-- truncates ("Enchant Bracer - Spi..."), which would clip a suffix appended to the label.
local function CountText(row)
  if not row.whatCraftCount then
    local fs = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    fs:SetJustifyH("RIGHT")
    row.whatCraftCount = fs
  end
  return row.whatCraftCount
end

local function UpdateRow(row)
  local fs = CountText(row)
  local recipeID = IsEnchanting() and WhatCraft.GetDB().settings.rowCount and LabelOf(row) and RecipeIdOf(row)
  -- Extra crafts from stored mats beyond bags; Forever shows the bag count itself.
  local n = recipeID and Breakdown(recipeID).extra or 0
  if n > 0 then
    fs:SetText("|c" .. Config.COLOR .. "[" .. n .. "]|r")
    fs:Show()
  else
    fs:SetText("")
    fs:Hide()
  end
end

local function AddTooltip(row)
  local recipeID = IsEnchanting() and RecipeIdOf(row)
  if not recipeID or not GameTooltip:IsShown() then return end
  local b = Breakdown(recipeID)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("|c" .. Config.COLOR .. WhatCraft:T("TOOLTIP_TITLE") .. "|r")
  GameTooltip:AddDoubleLine(WhatCraft:T("SOURCE_bags"), tostring(b.bags), 1, 1, 1, 1, 1, 1)
  for _, key in ipairs(Stock.SOURCES) do
    local label = WhatCraft:T("SOURCE_" .. key)
    if b.enabled[key] then
      GameTooltip:AddDoubleLine(label, tostring(b[key]), 1, 1, 1, 1, 1, 1)
    else
      GameTooltip:AddDoubleLine(label, WhatCraft:T("OFF"), 0.5, 0.5, 0.5, 0.5, 0.5, 0.5)
    end
  end
  GameTooltip:AddDoubleLine(WhatCraft:T("TOTAL"), tostring(b.total), 1, 0.82, 0, 1, 0.82, 0)
  GameTooltip:Show()
end

local function ScrollBox()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local list = page and page.RecipeList
  return list and list.ScrollBox
end

local function RefreshRows()
  local box = ScrollBox()
  if not (box and box.ForEachFrame) then return end
  box:ForEachFrame(function(row)
    if not row.whatCraftHooked then
      row.whatCraftHooked = true
      if row.Init then hooksecurefunc(row, "Init", UpdateRow) end
      if row.HookScript then
        row:HookScript("OnEnter", function(self) UpdateRow(self) AddTooltip(self) end)
        row:HookScript("OnLeave", UpdateRow)
        row:HookScript("OnClick", UpdateRow)
      end
    end
    UpdateRow(row)
  end)
end

-- Source line under each reagent in the recipe pane (SchematicForm). Slot field names follow the
-- retail Professions UI; check `/whatcraft enchanting debug` if nothing shows.
local function SchematicForm()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  return page and page.SchematicForm
end

local function EachSlot(form, fn)
  for _, group in pairs(form.reagentSlots or {}) do
    if type(group) == "table" then
      for _, slot in pairs(group) do
        if type(slot) == "table" and slot.reagentSlotSchematic then fn(slot) end
      end
    end
  end
end

-- One line for the whole recipe: crafts per stored source, each counted only when that source
-- covers every reagent (a lone reagent never counts as a craft). It sits directly below the reagents
-- in its own frame, registered in `form.extraSlotFrames` so that layouts which anchor below the
-- lowest reagent frame (Auctionator's "To Craft / Profit" block does) move below our line.
local function RecipeReagents(form)
  local out = {}
  local basic = (Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic) or 1
  EachSlot(form, function(slot)
    local schematic = slot.reagentSlotSchematic
    if schematic.reagentType == basic and (schematic.quantityRequired or 0) > 0 then
      local ids = {}
      for _, r in ipairs(schematic.reagents or {}) do
        if r.itemID then ids[#ids + 1] = r.itemID end
      end
      if #ids > 0 then out[#out + 1] = { ids = ids, count = schematic.quantityRequired } end
    end
  end)
  return out
end

local LINE_HEIGHT = 14

local function SourceFrame(form)
  if form.whatCraftFrame then return form.whatCraftFrame end
  local frame = CreateFrame("Frame", nil, form)
  frame:SetSize(250, LINE_HEIGHT)
  frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  frame.text:SetPoint("TOPLEFT")
  frame.text:SetJustifyH("LEFT")
  frame:Hide()
  form.whatCraftFrame = frame
  if type(form.extraSlotFrames) == "table" then table.insert(form.extraSlotFrames, frame) end
  return frame
end

-- Layouts anchored below the reagents (Auctionator) re-run their placement after ours.
local function ReflowSiblings(form)
  for _, child in ipairs({ form:GetChildren() }) do
    if child ~= form.whatCraftFrame and type(child.ShowIfRelevant) == "function" then
      pcall(child.ShowIfRelevant, child)
    end
  end
end

local function UpdateSourceLine(form)
  local frame = form.whatCraftFrame
  local text
  if WhatCraft.GetDB().settings.reagentLine and IsEnchanting() and form.Reagents then
    local reagents = RecipeReagents(form)
    if #reagents > 0 then
      local b = Stock.Breakdown(reagents, WhatCraft.GetDB(), WhatCraft.Context())
      text = Stock.FormatSources(b, function(key) return WhatCraft:T("SOURCE_" .. key) end, function(key, part)
        return "|c" .. (Config.SOURCE_COLORS[key] or Config.COLOR) .. part .. "|r"
      end)
    end
  end
  if not text then
    if frame and frame:IsShown() then
      frame:Hide()
      ReflowSiblings(form)
    end
    return
  end
  frame = SourceFrame(form)
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", form.Reagents, "BOTTOMLEFT", 0, -2)
  frame.text:SetText(text)
  frame:Show()
  form.whatCraftPlacement = "below"
  ReflowSiblings(form)
end

local function RefreshForm()
  local form = SchematicForm()
  if form and form.reagentSlots then UpdateSourceLine(form) end
end

function WhatCraft.RefreshRecipes()
  RefreshRows()
  RefreshForm()
end

local hooked = false
local function TryHook()
  if hooked then return end
  local box = ScrollBox()
  if not (box and box.RegisterCallback) then return end
  hooked = true
  local event = ScrollBoxListMixin and ScrollBoxListMixin.Event
  box:RegisterCallback((event and event.OnDataRangeChanged) or "OnDataRangeChanged", RefreshRows, WhatCraft)
  RefreshRows()
  local form = SchematicForm()
  if form and form.Init then hooksecurefunc(form, "Init", RefreshForm) end
  RefreshForm()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
pcall(f.RegisterEvent, f, "ADDON_LOADED")
pcall(f.RegisterEvent, f, "TRADE_SKILL_SHOW")
pcall(f.RegisterEvent, f, "TRADE_SKILL_LIST_UPDATE")
f:SetScript("OnEvent", function(_, event)
  TryHook()
  if hooked and event ~= "ADDON_LOADED" then RefreshRows() end
end)

-- Debug: describe the schematic and the computed counts for one recipe.
function WhatCraft.DebugRecipe(say, recipeID)
  local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
  if not schematic then say("recipe " .. recipeID .. ": no schematic") return end
  local slots = schematic.reagentSlotSchematics or {}
  say("recipe " .. recipeID .. ": slots=" .. #slots .. " basicEnum=" .. tostring(Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic))
  for i, slot in ipairs(slots) do
    local ids = {}
    for _, r in ipairs(slot.reagents or {}) do ids[#ids + 1] = tostring(r.itemID) end
    say(("  slot%d reagentType=%s qty=%s items=%s"):format(i, tostring(slot.reagentType), tostring(slot.quantityRequired), table.concat(ids, ",")))
  end
  local reagents = Reagents(recipeID)
  local pool = Stock.Pool(WhatCraft.GetDB(), WhatCraft.Context())
  for _, r in ipairs(reagents) do
    local have = 0
    for _, id in ipairs(r.ids) do have = have + (pool[id] or 0) end
    say(("  used reagent need=%d have=%d (items %s)"):format(r.count, have, table.concat(r.ids, ",")))
  end
  say("  total=" .. Breakdown(recipeID).total .. " isEnchanting=" .. tostring(IsEnchanting()))
end
