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
--
-- vendor (optional): { [itemID] = true } of items vendors always sell. They are treated as unlimited: they never
-- limit the count, in the recipe or in the sub-recipes of intermediates. A recipe made only of such items
-- has no limit, so it counts 0 (nothing to show).
function C.Count(reagents, stock, intermediates, vendor)
  if type(reagents) ~= "table" or type(stock) ~= "table" then return 0 end
  if type(vendor) == "table" and next(vendor) ~= nil then
    local kept = {}
    for _, r in ipairs(reagents) do
      if (r.count or 0) <= 0 then return 0 end
      if not C.IsVendor(r, vendor) then kept[#kept + 1] = r end
    end
    if #kept == 0 then return 0 end
    reagents = kept
  else
    vendor = nil
  end
  if type(intermediates) == "table" and next(intermediates) ~= nil then
    local n = C.CountExpanded(reagents, stock, intermediates, vendor)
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

-- True when the reagent (or any of its quality variants) is an item vendors always sell.
function C.IsVendor(r, vendor)
  if not vendor then return false end
  if r.ids then
    for _, id in ipairs(r.ids) do
      if vendor[id] then return true end
    end
    return false
  end
  return vendor[r.id] == true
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
local function Feasible(reagents, stock, intermediates, n, vendor)
  local demand, sample = {}, {}
  local function add(r, amount)
    if C.IsVendor(r, vendor) then return end -- bought on demand
    local k = Key(r)
    demand[k] = (demand[k] or 0) + amount
    sample[k] = r
  end
  for _, r in ipairs(reagents) do
    local sub = Recipe(r, intermediates)
    local need = r.count * n
    if sub then
      local held = Have(r, stock)
      add(r, math.min(need, held)) -- held units are used first and are not free for conversions
      local deficit = need - held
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
function C.CountExpanded(reagents, stock, intermediates, vendor)
  local any, total, maxYield = false, 0, 1
  for _, r in ipairs(reagents) do
    if (r.count or 0) <= 0 then return 0 end
    if Recipe(r, intermediates) then any = true end
  end
  for _, sub in pairs(intermediates) do maxYield = math.max(maxYield, sub.yield or 1) end
  if not any then return nil end
  for _, v in pairs(stock) do total = total + v end
  -- every craft consumes at least one item, and a conversion turns one item into up to maxYield
  local lo, hi = 0, total * maxYield
  while lo < hi do
    local mid = math.floor((lo + hi + 1) / 2)
    if Feasible(reagents, stock, intermediates, mid, vendor) then lo = mid else hi = mid - 1 end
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

-- Lesser/greater essence pairs. The client converts them by right-click (3 lesser = 1 greater,
-- 1 greater = 3 lesser), which is not a recipe, so RecipeList cannot find it. Item ids per essence type:
-- magic, astral, mystic, nether, eternal, planar.
C.ESSENCE_PAIRS = {
  { lesser = 10938, greater = 10939 },
  { lesser = 10998, greater = 11082 },
  { lesser = 11134, greater = 11135 },
  { lesser = 11174, greater = 11175 },
  { lesser = 16202, greater = 16203 },
  { lesser = 22447, greater = 22446 },
}

-- pairs -> recipe list for BuildIntermediates (both directions).
function C.EssenceRecipes(pairs_)
  local out = {}
  for _, p in ipairs(pairs_ or {}) do
    out[#out + 1] = { outputItemID = p.greater, yield = 1, reagents = { { id = p.lesser, count = 3 } } }
    out[#out + 1] = { outputItemID = p.lesser, yield = 3, reagents = { { id = p.greater, count = 1 } } }
  end
  return out
end
