WhatCraft = WhatCraft or {}
WhatCraft.Craftable = {}
local C = WhatCraft.Craftable

-- reagents: { { id = itemID | ids = { itemID, ... }, count = needed }, ... }
-- `ids` lists interchangeable items (quality variants) whose stock is pooled.
-- stock: { [itemID] = n }
--
-- intermediates (optional): { [itemID] = { reagents = { ...same shape... }, yield = n } }. A reagent whose
-- item has an entry here can also be covered by crafting it (one level) from its sub-reagents. Raw mats are
-- shared by every reagent of the recipe, so the count is the largest n whose total raw demand fits the stock.
function C.Count(reagents, stock, intermediates)
  if type(reagents) ~= "table" or type(stock) ~= "table" then return 0 end
  if type(intermediates) == "table" and next(intermediates) ~= nil then
    local n = C.CountExpanded(reagents, stock, intermediates)
    if n ~= nil then return n end
  end
  local best
  for _, r in ipairs(reagents) do
    local need = r.count or 0
    if need <= 0 then return 0 end
    local have = 0
    if r.ids then
      for _, id in ipairs(r.ids) do have = have + (stock[id] or 0) end
    else
      have = stock[r.id] or 0
    end
    local n = math.floor(have / need)
    if best == nil or n < best then best = n end
  end
  return best or 0
end

local function Key(r)
  if r.ids then return table.concat(r.ids, ",") end
  return tostring(r.id)
end

local function Have(r, stock)
  if r.ids then
    local have = 0
    for _, id in ipairs(r.ids) do have = have + (stock[id] or 0) end
    return have
  end
  return stock[r.id] or 0
end

local function Recipe(r, intermediates)
  if r.ids then
    for _, id in ipairs(r.ids) do
      if intermediates[id] then return intermediates[id] end
    end
    return nil
  end
  return intermediates[r.id]
end

-- True when n crafts fit the stock.
local function Feasible(reagents, stock, intermediates, n)
  local demand, sample = {}, {}
  local function add(r, amount)
    local k = Key(r)
    demand[k] = (demand[k] or 0) + amount
    sample[k] = r
  end
  for _, r in ipairs(reagents) do
    local sub = Recipe(r, intermediates)
    local need = r.count * n
    if sub then
      local deficit = need - Have(r, stock)
      if deficit > 0 then
        local crafts = math.ceil(deficit / math.max(1, sub.yield or 1))
        for _, s in ipairs(sub.reagents or {}) do add(s, (s.count or 0) * crafts) end
      end
    else
      add(r, need)
    end
  end
  for k, amount in pairs(demand) do
    if Have(sample[k], stock) < amount then return false end
  end
  return true
end

-- Returns nil when no reagent has a sub-recipe (the plain count applies).
function C.CountExpanded(reagents, stock, intermediates)
  local any, total = false, 0
  for _, r in ipairs(reagents) do
    if (r.count or 0) <= 0 then return 0 end
    if Recipe(r, intermediates) then any = true end
  end
  if not any then return nil end
  for _, v in pairs(stock) do total = total + v end
  local lo, hi = 0, total -- every craft consumes at least one item
  while lo < hi do
    local mid = math.floor((lo + hi + 1) / 2)
    if Feasible(reagents, stock, intermediates, mid) then lo = mid else hi = mid - 1 end
  end
  return lo
end

-- recipes: { { outputItemID = n, yield = n, reagents = { ... } }, ... } -> intermediates map for Count.
-- Recipes without an output item (enchants) or without reagents are skipped; the first recipe per item wins.
function C.BuildIntermediates(recipes)
  local out = {}
  for _, r in ipairs(recipes or {}) do
    local id = r.outputItemID
    if id and out[id] == nil and type(r.reagents) == "table" and #r.reagents > 0 then
      out[id] = { reagents = r.reagents, yield = math.max(1, r.yield or 1) }
    end
  end
  return out
end
