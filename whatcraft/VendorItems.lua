WhatCraft = WhatCraft or {}
WhatCraft.VendorItems = {}
local V = WhatCraft.VendorItems

-- Items every trainer or general vendor always sells. Counted as unlimited stock (Craftable.Count `vendor`).
-- Item ids: all verified in game 2026-12-24 with C_Item.GetItemInfo (the global GetItemInfo does not exist on
-- Forever). Check a new id the same way before adding it.
V.ITEMS = {
  { id = 2320, name = "Coarse Thread" },
  { id = 2321, name = "Fine Thread" },
  { id = 4291, name = "Silken Thread" },
  { id = 8343, name = "Heavy Silken Thread" },
  { id = 14341, name = "Rune Thread" },
  { id = 4470, name = "Simple Wood" },
  { id = 3371, name = "Empty Vial" },
  { id = 3372, name = "Leaded Vial" },
  { id = 8925, name = "Crystal Vial" },
  { id = 18256, name = "Imbued Vial" },
}

local set
-- { [itemID] = true }, built on first use.
function V.Set()
  if set then return set end
  set = {}
  for _, item in ipairs(V.ITEMS) do set[item.id] = true end
  return set
end
