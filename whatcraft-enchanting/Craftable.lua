WhatCraft = WhatCraft or {}
WhatCraft.Craftable = {}
local C = WhatCraft.Craftable

-- reagents: { { id = itemID, count = needed }, ... }; stock: { [itemID] = n }
function C.Count(reagents, stock)
  if type(reagents) ~= "table" or type(stock) ~= "table" then return 0 end
  local best
  for _, r in ipairs(reagents) do
    local need = r.count or 0
    if need <= 0 then return 0 end
    local n = math.floor((stock[r.id] or 0) / need)
    if best == nil or n < best then best = n end
  end
  return best or 0
end
