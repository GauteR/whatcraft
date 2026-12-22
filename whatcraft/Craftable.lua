WhatCraft = WhatCraft or {}
WhatCraft.Craftable = {}
local C = WhatCraft.Craftable

-- reagents: { { id = itemID | ids = { itemID, ... }, count = needed }, ... }
-- `ids` lists interchangeable items (quality variants) whose stock is pooled.
-- stock: { [itemID] = n }
function C.Count(reagents, stock)
  if type(reagents) ~= "table" or type(stock) ~= "table" then return 0 end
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
