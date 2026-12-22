-- Options -> AddOns -> WhatCraft (Settings canvas).
-- Layout mirrors Blizzard AddOns pages: section headers, left labels, right controls,
-- outer scroll for the page. Settings are saved at once in WhatCraftDB.settings (no Apply button).
WhatCraft = WhatCraft or {}
WhatCraft.Options = WhatCraft.Options or {}
local Options = WhatCraft.Options
local Config = WhatCraft.Config
if not (CreateFrame and Config and Config.ENABLED) then return end

local ADDON_FOLDER = "whatcraft"
local CONTENT_WIDTH = 560
local LABEL_WIDTH = 280
local CONTROL_X = 320
local ROW_HEIGHT = 24

local function T(...) return WhatCraft:T(...) end

local function GetDisplayVersion()
  local value
  if C_AddOns and C_AddOns.GetAddOnMetadata then
    value = C_AddOns.GetAddOnMetadata(ADDON_FOLDER, "Version")
  elseif GetAddOnMetadata then
    value = GetAddOnMetadata(ADDON_FOLDER, "Version")
  end
  if value and value ~= "" and not value:find("@", 1, true) then return value end
  return Config.VERSION or "?"
end

local function AttachTooltip(frame, titleKey, bodyKey)
  frame:EnableMouse(true)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(T(titleKey), 1, 1, 1)
    if bodyKey then GameTooltip:AddLine(T(bodyKey), 1, 0.82, 0, true) end
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function AddSectionHeader(parent, text, y)
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  fs:SetPoint("TOPLEFT", 16, y)
  fs:SetText(text)
  return y - 22
end

local function NewRow(parent, labelText, y)
  local row = CreateFrame("Frame", nil, parent)
  row:SetSize(CONTENT_WIDTH - 32, ROW_HEIGHT)
  row:SetPoint("TOPLEFT", 16, y)
  row.bg = row:CreateTexture(nil, "BACKGROUND")
  row.bg:SetAllPoints()
  row.bg:SetColorTexture(1, 1, 1, 0.04)
  local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  label:SetPoint("LEFT", 8, 0)
  label:SetWidth(LABEL_WIDTH)
  label:SetJustifyH("LEFT")
  label:SetText(labelText)
  row.label = label
  return row
end

-- Row with a checkbox in the control column. `settingKey` is a key of WhatCraftDB.settings.
local function AddCheckRow(panel, parent, labelText, tipTitle, tipBody, settingKey, y)
  local row = NewRow(parent, labelText, y)
  AttachTooltip(row, tipTitle, tipBody)
  local check = CreateFrame("CheckButton", "WhatCraftOptions" .. settingKey, row, "UICheckButtonTemplate")
  check:SetSize(24, 24)
  check:SetPoint("LEFT", CONTROL_X - 16, 0)
  check:SetScript("OnClick", function(self)
    WhatCraft.GetDB().settings[settingKey] = self:GetChecked() and true or false
    if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
  end)
  AttachTooltip(check, tipTitle, tipBody)
  panel.checks[settingKey] = check
  return y - (ROW_HEIGHT + 2)
end

-- Row with a button that cycles Auto -> On -> Off for one profession (WhatCraftDB.settings.professions).
local function AddProfessionRow(panel, parent, name, y)
  local row = NewRow(parent, name, y)
  AttachTooltip(row, "OPTIONS_TIP_PROFESSION_TITLE", "OPTIONS_TIP_PROFESSION_BODY")
  local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  button:SetSize(90, 20)
  button:SetPoint("LEFT", CONTROL_X - 16, 0)
  button:SetScript("OnClick", function()
    local P = WhatCraft.Professions
    local settings = WhatCraft.GetDB().settings
    settings.professions = settings.professions or {}
    settings.professions[name] = P.NextMode(P.Mode(WhatCraft.GetDB(), name))
    if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
    Options:Refresh()
  end)
  AttachTooltip(button, "OPTIONS_TIP_PROFESSION_TITLE", "OPTIONS_TIP_PROFESSION_BODY")
  panel.professionButtons[name] = button
  return y - (ROW_HEIGHT + 2)
end

-- Stored-data rows are created on demand and reused.
local function DataRow(panel, index)
  panel.dataRows = panel.dataRows or {}
  local row = panel.dataRows[index]
  if row then return row end
  row = NewRow(panel.content, "", 0)
  row.value = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  row.value:SetPoint("LEFT", CONTROL_X - 16, 0)
  row.value:SetWidth(170)
  row.value:SetJustifyH("LEFT")
  row.forget = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.forget:SetSize(70, 20)
  row.forget:SetPoint("RIGHT", -4, 0)
  row.forget:SetText(T("OPTIONS_FORGET"))
  AttachTooltip(row.forget, "OPTIONS_TIP_FORGET_TITLE", "OPTIONS_TIP_FORGET_BODY")
  row.forget:SetScript("OnClick", function(self)
    local key = self:GetParent().characterKey
    if key then
      WhatCraft.Stock.Forget(WhatCraft.GetDB(), key)
      if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
      Options:Refresh()
    end
  end)
  panel.dataRows[index] = row
  return row
end

function Options:Refresh()
  local panel = self.panel
  if not panel or not panel.content then return end
  local db = WhatCraft.GetDB()
  for key, check in pairs(panel.checks) do check:SetChecked(db.settings[key] and true or false) end
  for name, button in pairs(panel.professionButtons) do
    button:SetText(T("MODE_" .. WhatCraft.Professions.Mode(db, name)))
  end

  local Stock = WhatCraft.Stock
  local now = time()
  local chars = Stock.CharacterRows(db, now, WhatCraft.Context().char)
  local guilds = Stock.GuildRows(db, now)
  local y = panel.dataTop
  local used = 0
  for _, c in ipairs(chars) do
    used = used + 1
    local row = DataRow(panel, used)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 16, y)
    row.characterKey = c.key
    row.label:SetText(c.current and (c.key .. " (" .. T("OPTIONS_DATA_CHAR_CURRENT") .. ")") or c.key)
    row.value:SetText(T("OPTIONS_DATA_CHAR_FMT", c.bags, c.bank, c.age or "?"))
    row.forget:Show()
    row:Show()
    y = y - (ROW_HEIGHT + 2)
  end
  for _, g in ipairs(guilds) do
    used = used + 1
    local row = DataRow(panel, used)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 16, y)
    row.characterKey = nil
    row.label:SetText(g.key)
    row.value:SetText(T("OPTIONS_DATA_GUILD_FMT", g.kinds, g.age or "?"))
    row.forget:Hide()
    row:Show()
    y = y - (ROW_HEIGHT + 2)
  end
  for i = used + 1, #(panel.dataRows or {}) do panel.dataRows[i]:Hide() end
  panel.noData:SetShown(used == 0)
  if used == 0 then y = y - 20 end
  panel.rescan:ClearAllPoints()
  panel.rescan:SetPoint("TOPLEFT", 16, y - 8)
  panel.content:SetHeight(math.abs(y) + 60)
end

function Options:Initialize()
  if self.registered then return end
  if not Settings or not Settings.RegisterCanvasLayoutCategory then return end

  local panel = CreateFrame("Frame", "WhatCraftOptionsPanel")
  panel.name = Config.ADDON_NAME
  panel.checks = {}
  panel.professionButtons = {}
  panel:Hide()
  function panel:OnCommit() end
  function panel:OnDefault() end
  function panel:OnRefresh() Options:Refresh() end

  local scroll = CreateFrame("ScrollFrame", "WhatCraftOptionsScroll", panel, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -8)
  scroll:SetPoint("BOTTOMRIGHT", -28, 8)
  local content = CreateFrame("Frame", "WhatCraftOptionsContent", scroll)
  content:SetSize(CONTENT_WIDTH, 600)
  scroll:SetScrollChild(content)
  panel.content = content

  local y = -12
  local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, y)
  title:SetText(panel.name)
  local version = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
  version:SetText(T("OPTIONS_VERSION_FMT", GetDisplayVersion()))
  y = y - 40

  local help = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  help:SetPoint("TOPLEFT", 16, y)
  help:SetWidth(CONTENT_WIDTH - 40)
  help:SetJustifyH("LEFT")
  help:SetJustifyV("TOP")
  help:SetWordWrap(true)
  help:SetText(T("OPTIONS_HELP"))
  y = y - 44

  y = AddSectionHeader(content, T("OPTIONS_SECTION_PROFESSIONS"), y)
  for _, name in ipairs(WhatCraft.Professions.Names(Config)) do
    y = AddProfessionRow(panel, content, name, y)
  end
  y = y - 8

  y = AddSectionHeader(content, T("OPTIONS_SECTION_SOURCES"), y)
  for _, key in ipairs(WhatCraft.Stock.SOURCES) do
    y = AddCheckRow(panel, content, T("OPTIONS_LABEL_" .. key), "OPTIONS_TIP_" .. key .. "_TITLE",
      "OPTIONS_TIP_" .. key .. "_BODY", key, y)
  end
  y = y - 8

  y = AddSectionHeader(content, T("OPTIONS_SECTION_DATA"), y)
  panel.dataTop = y
  panel.noData = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  panel.noData:SetPoint("TOPLEFT", 24, y - 2)
  panel.noData:SetText(T("OPTIONS_DATA_NONE"))
  panel.rescan = CreateFrame("Button", "WhatCraftOptionsRescan", content, "UIPanelButtonTemplate")
  panel.rescan:SetSize(120, 22)
  panel.rescan:SetText(T("OPTIONS_RESCAN"))
  AttachTooltip(panel.rescan, "OPTIONS_TIP_RESCAN_TITLE", "OPTIONS_TIP_RESCAN_BODY")
  panel.rescan:SetScript("OnClick", function()
    WhatCraft.Scanner.ScanBags()
    if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
    Options:Refresh()
  end)

  local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
  if not ok or not category then return end
  -- Keep the system ID intact: overwriting category.ID breaks OpenToCategory on Forever.
  local categoryID
  if category.GetID then
    local okId, id = pcall(category.GetID, category)
    if okId then categoryID = id end
  end
  if categoryID == nil then categoryID = category.ID end
  if not pcall(Settings.RegisterAddOnCategory, category) then return end

  self.panel, self.category, self.categoryID = panel, category, categoryID
  self.registered = true
  self:Refresh()
end

function Options:Open()
  if not self.registered then self:Initialize() end
  if not self.registered or not Settings or not Settings.OpenToCategory then
    DEFAULT_CHAT_FRAME:AddMessage(WhatCraft.L.PREFIX .. " " .. T("OPTIONS_OPEN_FAILED"))
    return
  end
  -- Some clients need the numeric ID, some the category or the name; try each.
  for _, candidate in ipairs({ self.categoryID, self.category, self.panel.name }) do
    if candidate ~= nil and pcall(Settings.OpenToCategory, candidate) then
      pcall(Settings.OpenToCategory, candidate) -- first call can land on the list only
      if SettingsPanel and SettingsPanel:IsShown() then return end
    end
  end
  DEFAULT_CHAT_FRAME:AddMessage(WhatCraft.L.PREFIX .. " " .. T("OPTIONS_OPEN_FAILED"))
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() Options:Initialize() end)
