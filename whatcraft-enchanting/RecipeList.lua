-- Appends the craftable count to Enchanting recipe rows and the recipe tooltip.
WhatCraft = WhatCraft or {}
local Config = WhatCraft.Config
if not (CreateFrame and Config and Config.ENABLED) then return end

local Stock = WhatCraft.Stock

local function Reagents(index)
  local out = {}
  for j = 1, (GetTradeSkillNumReagents(index) or 0) do
    local _, _, count = GetTradeSkillReagentInfo(index, j)
    local link = GetTradeSkillReagentItemLink(index, j)
    local id = link and tonumber(link:match("item:(%d+)"))
    if id and count then out[#out + 1] = { id = id, count = count } end
  end
  return out
end

local function IsEnchanting()
  if not GetTradeSkillLine then return false end
  return GetTradeSkillLine() == Config.PROFESSION
end

local function Breakdown(index)
  return Stock.Breakdown(Reagents(index), WhatCraft.GetDB(), WhatCraft.Context())
end

local function UpdateRows()
  if not (TradeSkillFrame and TradeSkillFrame:IsShown() and IsEnchanting()) then return end
  local offset = FauxScrollFrame_GetOffset and FauxScrollFrame_GetOffset(TradeSkillListScrollFrame) or 0
  for i = 1, (TRADE_SKILLS_DISPLAYED or 8) do
    local button = _G["TradeSkillSkill" .. i]
    local index = offset + i
    if button and button:IsShown() then
      local _, skillType = GetTradeSkillInfo(index)
      if skillType and skillType ~= "header" then
        local n = Breakdown(index).total
        if n > 0 then
          button:SetText((button:GetText() or "") .. " |c" .. Config.COLOR .. "[" .. n .. "]|r")
        end
      end
    end
  end
end

function WhatCraft.RefreshRecipes()
  if TradeSkillFrame_Update and TradeSkillFrame and TradeSkillFrame:IsShown() then TradeSkillFrame_Update() end
end

local function AddTooltip(tip, index, reagentIndex)
  if reagentIndex or not IsEnchanting() then return end
  local b = Breakdown(index)
  if b.total <= 0 and b.bank + b.alts + b.gbank <= 0 then return end
  tip:AddLine(" ")
  tip:AddLine("|c" .. Config.COLOR .. WhatCraft:T("TOOLTIP_TITLE") .. "|r")
  for _, key in ipairs(Stock.SOURCES) do
    local label = WhatCraft:T("SOURCE_" .. key)
    if b.enabled[key] then
      tip:AddDoubleLine(label, tostring(b[key]), 1, 1, 1, 1, 1, 1)
    else
      tip:AddDoubleLine(label, WhatCraft:T("OFF"), 0.5, 0.5, 0.5, 0.5, 0.5, 0.5)
    end
  end
  tip:AddDoubleLine(WhatCraft:T("TOTAL"), tostring(b.total), 1, 0.82, 0, 1, 0.82, 0)
  tip:Show()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
  if TradeSkillFrame_Update then hooksecurefunc("TradeSkillFrame_Update", UpdateRows) end
  if GameTooltip and GameTooltip.SetTradeSkillItem then hooksecurefunc(GameTooltip, "SetTradeSkillItem", AddTooltip) end
end)
