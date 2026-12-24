-- Run: lua tests/test_stock.lua
local root = arg[0]:match("^(.*)[/\\]") or "."
local addonRoot = root .. "/../whatcraft"
local failures = 0
local function assert_eq(actual, expected, message)
  if actual ~= expected then
    failures = failures + 1
    print(string.format("FAIL: %s\n  expected: %s\n  actual:   %s", message, tostring(expected), tostring(actual)))
  else
    print("PASS: " .. message)
  end
end

dofile(addonRoot .. "/Craftable.lua")
dofile(addonRoot .. "/Stock.lua")
local S = WhatCraft.Stock

-- Snapshot
local snap = S.Snapshot({ { id = 10, count = 3 }, { id = 10, count = 2 }, { id = 11, count = 1 }, { id = nil, count = 4 } })
assert_eq(snap[10], 5, "Snapshot sums same item")
assert_eq(snap[11], 1, "Snapshot keeps other item")

-- Merge
local m = S.Merge({ [1] = 2 }, { [1] = 3, [2] = 1 }, nil)
assert_eq(m[1], 5, "Merge sums")
assert_eq(m[2], 1, "Merge unions")

-- CharacterKey
assert_eq(S.CharacterKey("Alice", "Realm One"), "Alice-RealmOne", "CharacterKey strips realm spaces")

-- EnsureDB
local db = S.EnsureDB(nil)
assert_eq(db.version, 1, "EnsureDB version")
assert_eq(type(db.characters), "table", "EnsureDB characters")
assert_eq(db.settings.gbank, false, "gbank default off")
assert_eq(db.settings.bank, true, "bank default on")
assert_eq(db.settings.alts, true, "alts default on")
local db2 = S.EnsureDB({ settings = { gbank = true } })
assert_eq(db2.settings.gbank, true, "EnsureDB keeps set value")
assert_eq(db2.settings.bank, true, "EnsureDB fills missing")
assert_eq(type(db.settings.professions), "table", "EnsureDB professions table")
assert_eq(S.EnsureDB({ settings = { professions = { Enchanting = "off" } } }).settings.professions.Enchanting, "off", "EnsureDB keeps profession mode")

-- Sources
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [1] = 1 }, bank = { [1] = 10, [2] = 4 }, updated = 100 }
db.characters["Bob-Realm"] = { bags = { [1] = 2 }, bank = { [1] = 3 }, updated = 50 }
db.guilds["Guild-Realm"] = { items = { [2] = 20 }, updated = 10 }
local ctx = { char = "Alice-Realm", guild = "Guild-Realm" }
assert_eq(S.ForSource(db, "bank", ctx)[1], 10, "bank = current char bank")
assert_eq(S.ForSource(db, "alts", ctx)[1], 5, "alts = other chars bags+bank")
assert_eq(S.ForSource(db, "alts", ctx)[2], nil, "alts excludes current char")
assert_eq(S.ForSource(db, "gbank", ctx)[2], 20, "gbank = guild items")
assert_eq(S.ForSource(db, "gbank", { char = "Alice-Realm" })[2], nil, "no guild -> empty")
assert_eq(S.ForSource(db, "bags", ctx)[1], 1, "bags = current char bags")

-- Pool respects settings; gbank default off
local pool = S.Pool(db, ctx)
assert_eq(pool[1], 1 + 10 + 5, "pool = bags + bank + alts")
assert_eq(pool[2], 4, "pool excludes gbank by default")
db.settings.gbank = true
assert_eq(S.Pool(db, ctx)[2], 24, "pool includes gbank when on")
db.settings.alts = false
assert_eq(S.Pool(db, ctx)[1], 11, "pool excludes alts when off")

-- Breakdown
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = {}, bank = { [1] = 4, [2] = 2 } }
db.characters["Bob-Realm"] = { bags = { [1] = 6 }, bank = { [2] = 6 } }
local reagents = { { id = 1, count = 2 }, { id = 2, count = 1 } }
local b = S.Breakdown(reagents, db, { char = "Alice-Realm" })
assert_eq(b.bank, 2, "breakdown bank")
assert_eq(b.alts, 3, "breakdown alts")
assert_eq(b.total, 5, "total pools sources (min(10/2, 8/1)... = 5)")
assert_eq(b.enabled.gbank, false, "breakdown reports gbank disabled")

-- extra = what stored sources add beyond the bags (the game already shows the bag count)
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [1] = 2, [2] = 3 }, bank = { [1] = 4 } }
b = S.Breakdown(reagents, db, { char = "Alice-Realm" })
assert_eq(b.bags, 1, "breakdown bags only")
assert_eq(b.total, 3, "total bags + bank (min(6/2, 3))")
assert_eq(b.extra, 2, "extra = total - bags")
db.characters["Alice-Realm"] = { bags = { [1] = 10, [2] = 5 }, bank = {} }
assert_eq(S.Breakdown(reagents, db, { char = "Alice-Realm" }).extra, 0, "everything in bags -> extra 0")

-- Intermediate crafts pass through Breakdown and Contributions (bolt 10 = 2 x cloth 20)
local bolt = { [10] = { reagents = { { id = 20, count = 2 } }, yield = 1 } }
local needBolt = { { id = 10, count = 1 } }
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [20] = 4 }, bank = { [20] = 2 } }
b = S.Breakdown(needBolt, db, { char = "Alice-Realm" }, bolt)
assert_eq(b.bags, 2, "breakdown bags expands bolts")
assert_eq(b.bank, 1, "breakdown bank expands bolts")
assert_eq(b.total, 3, "breakdown total expands bolts")
assert_eq(S.Breakdown(needBolt, db, { char = "Alice-Realm" }).total, 0, "breakdown without map unchanged")
local ci = S.Contributions(needBolt, db, { char = "Alice-Realm" }, bolt)
assert_eq(ci.total, 3, "contributions total expands bolts")
assert_eq(ci.parts[1].key .. ci.parts[1].count .. ci.parts[2].key .. ci.parts[2].count, "bags2bank1", "contributions per source")

-- Forget
S.Forget(db, "Bob-Realm")
assert_eq(db.characters["Bob-Realm"], nil, "Forget removes character")

-- Age
assert_eq(S.Age(nil, 100), nil, "Age nil updated")
assert_eq(S.Age(100, 130), "30s", "Age seconds")
assert_eq(S.Age(0, 7200), "2h", "Age hours")
assert_eq(S.Age(0, 3 * 86400), "3d", "Age days")
assert_eq(S.Age(0, 600), "10m", "Age minutes")

-- KeepOnEmpty: a read with no slots (bags not loaded, e.g. at logout) must not replace a good snapshot
local old = { [1] = 5 }
local new = { [2] = 1 }
assert_eq(S.KeepOnEmpty(old, new, 0), old, "no slots read -> keep old snapshot")
assert_eq(next(S.KeepOnEmpty(old, {}, 12)), nil, "genuinely empty bags replace the old snapshot")
assert_eq(S.KeepOnEmpty(old, new, 12), new, "slots read -> new snapshot")
assert_eq(S.KeepOnEmpty(nil, new, 0), nil, "nothing stored and nothing readable -> nil")

-- Guild bank tabs: an unloaded tab (empty read) must not wipe a stored one, unless it is the displayed tab
local stored = { [1] = 4 }
assert_eq(S.ReplaceTab(stored, {}, false), stored, "empty read of a background tab keeps stored data")
assert_eq(next(S.ReplaceTab(stored, {}, true)), nil, "empty displayed tab replaces stored data")
assert_eq(S.ReplaceTab(stored, { [2] = 1 }, false)[2], 1, "non-empty read replaces stored data")
assert_eq(next(S.ReplaceTab(nil, {}, false)), nil, "nothing stored, empty read -> empty")
local merged = S.MergeTabs({ [1] = { [5] = 2 }, [3] = { [5] = 1, [6] = 4 } })
assert_eq(merged[5], 3, "MergeTabs sums across tabs")
assert_eq(merged[6], 4, "MergeTabs unions items")

-- Rows for the options page: stored characters and guilds
local rdb = S.EnsureDB({})
rdb.characters["Bob-Realm"] = { bags = { [1] = 1, [2] = 1 }, bank = { [3] = 1 }, updated = 70 }
rdb.characters["Alice-Realm"] = { bags = { [1] = 1 }, bank = {}, updated = 100 }
rdb.guilds["Guild-Realm"] = { items = { [1] = 5, [2] = 1 }, updated = 40 }
local rows = S.CharacterRows(rdb, 160, "Alice-Realm")
assert_eq(#rows, 2, "two stored characters")
assert_eq(rows[1].key, "Alice-Realm", "rows sorted by key")
assert_eq(rows[1].current, true, "current character flagged")
assert_eq(rows[2].bags, 2, "bag item kinds")
assert_eq(rows[2].bank, 1, "bank item kinds")
assert_eq(rows[2].age, "1m", "age text")
local grows = S.GuildRows(rdb, 160)
assert_eq(#grows, 1, "one stored guild")
assert_eq(grows[1].kinds, 2, "guild item kinds")
assert_eq(grows[1].age, "2m", "guild age")

-- Contributions: the pooled crafts and what each source adds to them (bags, then bank, alts, gbank)
local one = { { id = 1, count = 1 } }
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [1] = 2 }, bank = { [1] = 1 } }
db.characters["Bob-Realm"] = { bags = { [1] = 2 }, bank = {} }
local me = { char = "Alice-Realm" }
local c = S.Contributions(one, db, me)
assert_eq(c.total, 5, "pooled crafts")
local function show(parts)
  local out = {}
  for _, p in ipairs(parts) do out[#out + 1] = p.key .. p.count end
  return table.concat(out, ",")
end
local allSources = c
assert_eq(show(c.parts), "bags2,bank1,alts2", "each source's addition sums to the total")
db.settings.alts = false
c = S.Contributions(one, db, me)
assert_eq(c.total .. ":" .. show(c.parts), "3:bags2,bank1", "disabled source adds nothing")

-- Mats split over sources: 83 bolts + 5 thread on an alt, leather in bags -> 1 craft from the alts
local silk = { { ids = { 1 }, count = 3 }, { ids = { 2 }, count = 2 }, { ids = { 3 }, count = 3 } }
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [2] = 2 }, bank = {} }
db.characters["Bob-Realm"] = { bags = { [1] = 83, [3] = 5 }, bank = {} }
c = S.Contributions(silk, db, me)
assert_eq(c.total .. ":" .. show(c.parts), "1:alts1", "bottleneck thread gives 1 craft, all from alts")
assert_eq(S.Contributions(silk, S.EnsureDB({}), { char = "X" }), nil, "nothing craftable -> nil")

-- FormatContributions: "Crafts: bags: 2 bank: 1 alts: 2"
local function lbl(k) return k end
assert_eq(S.FormatContributions(allSources, "Crafts", lbl),
  "Crafts: bags: 2 bank: 1 alts: 2", "format")
local paint2 = function(key, text) return "<" .. key .. ">" .. text .. "</>" end
assert_eq(S.FormatContributions({ total = 2, parts = { { key = "bank", count = 2 } } }, "T", lbl, paint2),
  "T: <bank>bank: 2</>", "paints each source")

-- Vendor materials pass through Breakdown and Contributions (thread 3 is sold by vendors)
local thread = { [3] = true }
local needThread = { { id = 20, count = 2 }, { id = 3, count = 1 } }
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [20] = 4 }, bank = { [20] = 2 } }
b = S.Breakdown(needThread, db, { char = "Alice-Realm" }, nil, thread)
assert_eq(b.bags, 2, "breakdown bags ignores vendor reagent")
assert_eq(b.bank, 1, "breakdown bank ignores vendor reagent")
assert_eq(b.total, 3, "breakdown total ignores vendor reagent")
assert_eq(S.Breakdown(needThread, db, { char = "Alice-Realm" }).total, 0, "breakdown without vendor set unchanged")
local cv = S.Contributions(needThread, db, { char = "Alice-Realm" }, nil, thread)
assert_eq(cv.total, 3, "contributions total ignores vendor reagent")
assert_eq(cv.parts[1].key .. cv.parts[1].count .. cv.parts[2].key .. cv.parts[2].count, "bags2bank1", "contributions parts add up to the total")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
