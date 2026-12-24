-- Shows the craftable count on recipe rows of the enabled professions in the Professions window and to the row tooltip.
-- Forever uses the modern ProfessionsFrame (C_TradeSkillUI recipe schematics), not the classic TradeSkill API.
WhatCraft = WhatCraft or {}
local Config = WhatCraft.Config
if not (CreateFrame and Config and Config.ENABLED) then return end

local Stock = WhatCraft.Stock

-- Our own state lives here, never as fields on Blizzard frames or tables: values written by addon
-- code taint whatever secure code reads them later (that blocked UseContainerItem on bag clicks).
local state = setmetatable({}, { __mode = "k" })
local function St(obj)
  local s = state[obj]
  if not s then s = {} state[obj] = s end
  return s
end

local function IsSupportedProfession()
  local info = C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
  return info ~= nil and WhatCraft.Professions.IsEnabled(info.professionName, Config, WhatCraft.GetDB())
end

-- Required (basic) reagents from a list of reagent slot schematics; quality variants become one
-- entry with `ids`.
local function BasicReagents(slots)
  local out = {}
  local basic = (Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic) or 1
  for _, slot in ipairs(slots or {}) do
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

local function Reagents(recipeID)
  local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
  return schematic and BasicReagents(schematic.reagentSlotSchematics) or {}
end

-- Known recipes of the open profession that make an item (bolts, bars): the one-level expansion of
-- reagents that are themselves craftable. Built lazily, dropped when the recipe list changes.
local intermediates
local function Intermediates()
  if not (Config.EXPAND_INTERMEDIATES or Config.ESSENCE_CONVERSION) then return nil end
  if intermediates then return intermediates end
  local recipes = {}
  if Config.EXPAND_INTERMEDIATES then
    pcall(function() -- API not as expected: fewer intermediates, plain counts
      for _, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs()) do
        local info = C_TradeSkillUI.GetRecipeInfo(id)
        local schematic = info and info.learned and C_TradeSkillUI.GetRecipeSchematic(id, false)
        if schematic and schematic.outputItemID then
          recipes[#recipes + 1] = { outputItemID = schematic.outputItemID, yield = schematic.quantityMin,
            reagents = BasicReagents(schematic.reagentSlotSchematics) }
        end
      end
    end)
  end
  if Config.ESSENCE_CONVERSION then -- after the real recipes: the first recipe per item wins
    for _, r in ipairs(WhatCraft.Craftable.EssenceRecipes(WhatCraft.Craftable.ESSENCE_PAIRS)) do
      recipes[#recipes + 1] = r
    end
  end
  intermediates = WhatCraft.Craftable.BuildIntermediates(recipes)
  return intermediates
end

local function Vendor()
  return Config.VENDOR_INFINITE and WhatCraft.VendorItems.Set() or nil
end

local function Breakdown(recipeID)
  return Stock.Breakdown(Reagents(recipeID), WhatCraft.GetDB(), WhatCraft.Context(), Intermediates(), Vendor())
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
  local st = St(row)
  if not st.count then
    local fs = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    fs:SetJustifyH("RIGHT")
    st.count = fs
  end
  return st.count
end

local function UpdateRow(row)
  local fs = CountText(row)
  local recipeID = IsSupportedProfession() and LabelOf(row) and RecipeIdOf(row)
  -- Pooled crafts: bags plus all enabled stored sources.
  local n = recipeID and Breakdown(recipeID).total or 0
  if n > 0 then
    fs:SetText("|c" .. Config.COLOR .. "[" .. n .. "]|r")
    fs:Show()
  else
    fs:SetText("")
    fs:Hide()
  end
end

local function AddTooltip(row)
  local recipeID = IsSupportedProfession() and RecipeIdOf(row)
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
    if not St(row).hooked then
      St(row).hooked = true
      if row.Init then hooksecurefunc(row, "Init", UpdateRow) end
      if row.HookScript then
        -- Rows are plain Frames on Forever; not every script type is supported.
        local function Hook(script, fn)
          if row.HasScript and not row:HasScript(script) then return end
          pcall(row.HookScript, row, script, fn)
        end
        Hook("OnEnter", function(self) UpdateRow(self) AddTooltip(self) end)
        Hook("OnLeave", UpdateRow)
        Hook("OnClick", UpdateRow)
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
-- in its own frame; layouts anchored below the reagents are moved below it (see Reanchor).
local function RecipeReagents(form)
  local slots = {}
  EachSlot(form, function(slot) slots[#slots + 1] = slot.reagentSlotSchematic end)
  return BasicReagents(slots)
end

local LINE_HEIGHT = 14
local SOURCE_WIDTH = 280


local function SourceFrame(form)
  local st = St(form)
  if st.frame then return st.frame end
  local frame = CreateFrame("Frame", nil, form)
  frame:SetSize(SOURCE_WIDTH, LINE_HEIGHT)
  frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  frame.text:SetPoint("TOPLEFT")
  frame.text:SetWidth(SOURCE_WIDTH)
  frame.text:SetJustifyH("LEFT")
  frame.text:SetJustifyV("TOP")
  frame.text:SetWordWrap(true)
  frame:Hide()
  st.frame = frame
  return frame
end

-- Layouts anchored below the reagents (Auctionator's "To Craft / Profit" block) must sit below our
-- line. We do not add our frame to Blizzard's `form.extraSlotFrames` (tainting); instead we move any
-- sibling block anchored to `form.Reagents` onto our frame, now and after it re-lays itself out.
local function Reanchor(form, child)
  local ours = St(form).frame
  if not (ours and ours:IsShown() and child:IsShown()) then return end
  local point, relTo, relPoint, x, y = child:GetPoint(1)
  if point and relTo == form.Reagents then child:SetPoint(point, ours, relPoint, x, y) end
end

local function ReflowSiblings(form)
  for _, child in ipairs({ form:GetChildren() }) do
    if child ~= St(form).frame and type(child.ShowIfRelevant) == "function" then
      local st = St(child)
      if not st.hooked then
        st.hooked = true
        hooksecurefunc(child, "ShowIfRelevant", function() Reanchor(form, child) end)
      end
      pcall(child.ShowIfRelevant, child)
      Reanchor(form, child)
    end
  end
end

local function UpdateSourceLine(form)
  local frame = St(form).frame
  local text
  if Config.REAGENT_SOURCES and IsSupportedProfession() and form.Reagents then
    local reagents = RecipeReagents(form)
    if #reagents > 0 then
      -- Crafts from the pooled mats and what each source adds to them.
      local c = Stock.Contributions(reagents, WhatCraft.GetDB(), WhatCraft.Context(), Intermediates(), Vendor())
      text = Stock.FormatContributions(c, WhatCraft:T("CRAFTS"), function(key) return WhatCraft:T("SOURCE_" .. key) end,
        function(key, part) return "|c" .. (Config.SOURCE_COLORS[key] or Config.COLOR) .. part .. "|r" end)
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
  frame:SetHeight(math.max(LINE_HEIGHT, frame.text:GetStringHeight()))
  frame:Show()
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
  if event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_SHOW" then intermediates = nil end
  TryHook()
  if hooked and event ~= "ADDON_LOADED" then RefreshRows() end
end)
