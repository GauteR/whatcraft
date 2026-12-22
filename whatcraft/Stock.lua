WhatCraft = WhatCraft or {}
WhatCraft.Stock = {}
local S = WhatCraft.Stock

local SOURCES = { "bank", "alts", "gbank" }
S.SOURCES = SOURCES

function S.CharacterKey(name, realm)
  return tostring(name) .. "-" .. tostring(realm or ""):gsub("%s", "")
end

-- slots: { { id = itemID, count = n }, ... } -> { [itemID] = total }
function S.Snapshot(slots)
  local out = {}
  for _, s in ipairs(slots or {}) do
    if s.id then out[s.id] = (out[s.id] or 0) + (s.count or 1) end
  end
  return out
end

-- The client reports no slots while bags are unreadable (login, logout); keep the old snapshot then.
function S.KeepOnEmpty(old, new, slotCount)
  if (slotCount or 0) > 0 then return new end
  return old
end

function S.ReplaceTab(old, new, isCurrent)
  if isCurrent or next(new) ~= nil then return new end
  return old or new
end

function S.MergeTabs(tabs)
  local out = {}
  for _, tab in pairs(tabs or {}) do out = S.Merge(out, tab) end
  return out
end

function S.Merge(...)
  local out = {}
  for i = 1, select("#", ...) do
    local t = select(i, ...)
    if t then
      for id, n in pairs(t) do out[id] = (out[id] or 0) + n end
    end
  end
  return out
end

function S.EnsureDB(db)
  if type(db) ~= "table" then db = {} end
  db.version = db.version or 1
  db.characters = db.characters or {}
  db.guilds = db.guilds or {}
  db.settings = db.settings or {}
  db.settings.professions = db.settings.professions or {}
  local defaults = (WhatCraft.Config and WhatCraft.Config.SOURCES) or { bank = true, alts = true, gbank = false }
  for _, key in ipairs(SOURCES) do
    if db.settings[key] == nil then db.settings[key] = defaults[key] and true or false end
  end
  return db
end

local function kinds(t)
  local n = 0
  for _ in pairs(t or {}) do n = n + 1 end
  return n
end

-- Options page rows: stored characters (sorted by key) and guilds.
function S.CharacterRows(db, now, currentKey)
  local rows = {}
  for key, c in pairs(db.characters) do
    rows[#rows + 1] = { key = key, bags = kinds(c.bags), bank = kinds(c.bank), age = S.Age(c.updated, now),
      current = key == currentKey }
  end
  table.sort(rows, function(a, b) return a.key < b.key end)
  return rows
end

function S.GuildRows(db, now)
  local rows = {}
  for key, g in pairs(db.guilds) do
    rows[#rows + 1] = { key = key, kinds = kinds(g.items), age = S.Age(g.updated, now) }
  end
  table.sort(rows, function(a, b) return a.key < b.key end)
  return rows
end

function S.ForSource(db, source, ctx)
  local chars = db.characters
  local me = ctx and ctx.char and chars[ctx.char]
  if source == "bags" then
    return S.Merge(me and me.bags)
  elseif source == "bank" then
    return S.Merge(me and me.bank)
  elseif source == "alts" then
    local out = {}
    for key, c in pairs(chars) do
      if key ~= (ctx and ctx.char) then out = S.Merge(out, c.bags, c.bank) end
    end
    return out
  elseif source == "gbank" then
    local g = ctx and ctx.guild and db.guilds[ctx.guild]
    return S.Merge(g and g.items)
  end
  return {}
end

-- Own bags are always pooled; other sources only when enabled.
function S.Pool(db, ctx)
  local out = S.ForSource(db, "bags", ctx)
  for _, key in ipairs(SOURCES) do
    if db.settings[key] then out = S.Merge(out, S.ForSource(db, key, ctx)) end
  end
  return out
end

function S.Breakdown(reagents, db, ctx)
  local out = { enabled = {} }
  for _, key in ipairs(SOURCES) do
    out.enabled[key] = db.settings[key] and true or false
    out[key] = WhatCraft.Craftable.Count(reagents, S.ForSource(db, key, ctx))
  end
  out.bags = WhatCraft.Craftable.Count(reagents, S.ForSource(db, "bags", ctx))
  out.total = WhatCraft.Craftable.Count(reagents, S.Pool(db, ctx))
  -- What the stored sources add beyond the bags (the game already shows the bag count).
  out.extra = math.max(0, out.total - out.bags)
  return out
end

-- "Bank 3 | Alts 2": enabled stored sources whose stock covers the whole recipe (Breakdown counts); nil if none.
-- `paint(key, text)` optionally wraps each part (used for per-source colors).
function S.FormatSources(src, label, paint)
  local parts = {}
  for _, key in ipairs(SOURCES) do
    if src.enabled[key] and (src[key] or 0) > 0 then
      local part = label(key) .. " " .. src[key]
      parts[#parts + 1] = paint and paint(key, part) or part
    end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, " | ")
end

local function ItemCount(stock, reagent)
  if reagent.ids then
    local n = 0
    for _, id in ipairs(reagent.ids) do n = n + (stock[id] or 0) end
    return n
  end
  return stock[reagent.id] or 0
end

-- Where to fetch each reagent the bags do not cover: one entry per such reagent that an enabled stored
-- source holds enough of for a craft: { reagent, sources = { bank = n, alts = n, gbank = n }, enabled },
-- n = crafts that source's stock of this reagent allows (floor(items / needed)), at most the pool's crafts.
function S.ReagentSources(reagents, db, ctx)
  local stocks, enabled = {}, {}
  for _, key in ipairs(SOURCES) do
    enabled[key] = db.settings[key] and true or false
    stocks[key] = S.ForSource(db, key, ctx)
  end
  local bags = S.ForSource(db, "bags", ctx)
  -- No number may exceed the crafts the whole pool can make (the row's [N]); a pool that cannot
  -- craft at all lists nothing.
  local cap = WhatCraft.Craftable.Count(reagents, S.Pool(db, ctx))
  local out = {}
  if cap <= 0 then return out end
  for _, r in ipairs(reagents or {}) do
    if ItemCount(bags, r) < (r.count or 0) then
      local entry, any = { reagent = r, sources = {}, enabled = enabled }, false
      for _, key in ipairs(SOURCES) do
        local n = enabled[key] and math.min(cap, math.floor(ItemCount(stocks[key], r) / r.count)) or 0
        entry.sources[key] = n
        if n > 0 then any = true end
      end
      if any then out[#out + 1] = entry end
    end
  end
  return out
end

-- "Name: Bank 3 | Alts 2" for one ReagentSources entry; nil if no enabled source holds any.
function S.FormatReagentSources(entry, name, label, paint)
  local parts = {}
  for _, key in ipairs(SOURCES) do
    local n = entry.sources[key] or 0
    if n > 0 then
      local part = label(key) .. " " .. n
      parts[#parts + 1] = paint and paint(key, part) or part
    end
  end
  if #parts == 0 then return nil end
  return name .. ": " .. table.concat(parts, " | ")
end

function S.Forget(db, key)
  local had = db.characters[key] ~= nil
  db.characters[key] = nil
  return had
end

function S.Age(updated, now)
  if not updated then return nil end
  local d = math.max(0, now - updated)
  if d >= 86400 then return math.floor(d / 86400) .. "d" end
  if d >= 3600 then return math.floor(d / 3600) .. "h" end
  if d >= 60 then return math.floor(d / 60) .. "m" end
  return d .. "s"
end
