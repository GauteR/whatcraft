-- Reads bags, bank and guild bank through the client API and stores snapshots in WhatCraftDB.
WhatCraft = WhatCraft or {}
WhatCraft.Scanner = {}
local Scanner = WhatCraft.Scanner

local function Config() return WhatCraft.Config end

local function ItemIdFromLink(link)
  return link and tonumber(link:match("item:(%d+)"))
end

local function NumSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) end
  if GetContainerNumSlots then return GetContainerNumSlots(bag) end
  return 0
end

-- Returns itemID, count for a slot, or nil.
local function SlotItem(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if info then return info.itemID or ItemIdFromLink(info.hyperlink), info.stackCount or 1 end
    return nil
  end
  if GetContainerItemLink then
    local link = GetContainerItemLink(bag, slot)
    if link then
      local _, count = GetContainerItemInfo(bag, slot)
      return ItemIdFromLink(link), count or 1
    end
  end
  return nil
end

-- Returns the snapshot and how many slots the client reported (0 = not readable right now).
function Scanner.ReadContainers(bagIds)
  local slots, total = {}, 0
  for _, bag in ipairs(bagIds) do
    local n = NumSlots(bag)
    total = total + n
    for slot = 1, n do
      local id, count = SlotItem(bag, slot)
      if id then slots[#slots + 1] = { id = id, count = count } end
    end
  end
  return WhatCraft.Stock.Snapshot(slots), total
end

-- Container ids. Forever has a reagent bag as the player's bag 5 (NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5 while
-- NUM_BAG_SLOTS = 4), so the bank bags start after it. Reading bag 5 as bank counted reagent-bag stock
-- as "bank" and left it frozen while the bank was closed. NUM_BANKBAGSLOTS is nil on Forever.
function Scanner.BagIds(numBagSlots, numTotalEquipped)
  local last = numTotalEquipped or numBagSlots or 4
  local ids = {}
  for b = 0, last do ids[#ids + 1] = b end
  return ids
end

function Scanner.BankIds(numBagSlots, numTotalEquipped, numBankBagSlots, bankContainer)
  local ids = { bankContainer or -1 }
  local first = (numTotalEquipped or numBagSlots or 4) + 1
  for b = first, first + (numBankBagSlots or 7) - 1 do ids[#ids + 1] = b end
  return ids
end

local function BagIds() return Scanner.BagIds(NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS) end

local function BankIds()
  return Scanner.BankIds(NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS, NUM_BANKBAGSLOTS, BANK_CONTAINER)
end

local function CharRecord()
  local db = WhatCraft.GetDB()
  local key = WhatCraft.Context().char
  db.characters[key] = db.characters[key] or { bags = {}, bank = {} }
  return db.characters[key]
end

function Scanner.ScanBags()
  local rec = CharRecord()
  local snap, total = Scanner.ReadContainers(BagIds())
  rec.bags = WhatCraft.Stock.KeepOnEmpty(rec.bags, snap, total) or {}
  rec.updated = time()
  rec.class = select(2, UnitClass("player"))
end

function Scanner.ScanBank()
  local rec = CharRecord()
  local snap, total = Scanner.ReadContainers(BankIds())
  rec.bank = WhatCraft.Stock.KeepOnEmpty(rec.bank, snap, total) or {}
  rec.updated = time()
end

-- Guild bank tab data arrives asynchronously; each tab is stored separately and merged.
-- Reads every viewable guild bank tab (queried tabs keep their data client side).
function Scanner.ScanGuildBank()
  if type(GetNumGuildBankTabs) ~= "function" or type(GetGuildBankItemLink) ~= "function" then return end
  local g = WhatCraft.Context().guild
  if not g then return end
  local current = type(GetCurrentGuildBankTab) == "function" and GetCurrentGuildBankTab() or nil
  local db = WhatCraft.GetDB()
  local rec = db.guilds[g] or { tabs = {} }
  db.guilds[g] = rec
  rec.tabs = rec.tabs or {}
  for tab = 1, GetNumGuildBankTabs() do
    local _, _, viewable = GetGuildBankTabInfo(tab)
    if viewable then
      local slots = {}
      for slot = 1, (MAX_GUILDBANK_SLOTS_PER_TAB or 98) do
        local id = ItemIdFromLink(GetGuildBankItemLink(tab, slot))
        if id then
          local _, count = GetGuildBankItemInfo(tab, slot)
          slots[#slots + 1] = { id = id, count = count or 1 }
        end
      end
      rec.tabs[tab] = WhatCraft.Stock.ReplaceTab(rec.tabs[tab], WhatCraft.Stock.Snapshot(slots), tab == current)
    end
  end
  rec.items = WhatCraft.Stock.MergeTabs(rec.tabs)
  rec.updated = time()
end

local function QueryGuildTabs()
  if type(GetNumGuildBankTabs) ~= "function" or type(QueryGuildBankTab) ~= "function" then return end
  for tab = 1, GetNumGuildBankTabs() do
    local _, _, viewable = GetGuildBankTabInfo(tab)
    if viewable then QueryGuildBankTab(tab) end
  end
end

local function Refresh()
  if WhatCraft.RefreshRecipes then WhatCraft.RefreshRecipes() end
end

if CreateFrame and Config() and Config().ENABLED then
  local bankOpen, pending = false, false
  local f = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED", "PLAYERBANKSLOTS_CHANGED",
    "PLAYERBANKBAGSLOTS_CHANGED", "BAG_UPDATE" }) do
    pcall(f.RegisterEvent, f, e) -- unknown events must not break the addon
  end
  f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
      Scanner.ScanBags()
    elseif event == "BAG_UPDATE_DELAYED" or event == "BAG_UPDATE" or event == "PLAYERBANKSLOTS_CHANGED"
      or event == "PLAYERBANKBAGSLOTS_CHANGED" then
      -- Bag and bank moves fire several events at once; rescan once, shortly after.
      if not pending then
        pending = true
        local function rescan()
          Scanner.ScanBags()
          if bankOpen then Scanner.ScanBank() end
          Refresh()
        end
        C_Timer.After(0.2, function() pending = false rescan() end)
        C_Timer.After(1.0, rescan) -- bank slots can settle after the events
      end
    elseif event == "BANKFRAME_OPENED" then
      bankOpen = true
      Scanner.ScanBags()
      Scanner.ScanBank()
      Refresh()
    elseif event == "BANKFRAME_CLOSED" then
      bankOpen = false -- freeze: the bank is unreadable when closed
    elseif event == "GUILDBANKFRAME_OPENED" then
      if WhatCraft.GetDB().settings.gbank then QueryGuildTabs() end
    elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
      if WhatCraft.GetDB().settings.gbank then
        Scanner.ScanGuildBank()
        Refresh()
      end
    end
  end)
end
