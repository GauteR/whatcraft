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

-- Forget
S.Forget(db, "Bob-Realm")
assert_eq(db.characters["Bob-Realm"], nil, "Forget removes character")

-- Age
assert_eq(S.Age(nil, 100), nil, "Age nil updated")
assert_eq(S.Age(100, 130), "30s", "Age seconds")
assert_eq(S.Age(0, 7200), "2h", "Age hours")
assert_eq(S.Age(0, 3 * 86400), "3d", "Age days")
assert_eq(S.Age(0, 600), "10m", "Age minutes")

-- FormatSources on a recipe breakdown: a source counts only when it covers every reagent
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = {}, bank = { [5] = 10 } } -- only one of three reagents
db.characters["Bob-Realm"] = { bags = { [5] = 2, [6] = 2, [7] = 2 }, bank = {} }
db.guilds["Guild-Realm"] = { items = { [5] = 30, [6] = 30, [7] = 30 } }
local recipe = { { id = 5, count = 1 }, { id = 6, count = 1 }, { id = 7, count = 1 } }
local ctx2 = { char = "Alice-Realm", guild = "Guild-Realm" }
local bd = S.Breakdown(recipe, db, ctx2)
local label = function(k) return k end
assert_eq(bd.bank, 0, "10 of one reagent alone craft nothing")
assert_eq(S.FormatSources(bd, label), "alts 2", "line shows only sources covering the whole recipe")
db.settings.gbank = true
bd = S.Breakdown(recipe, db, ctx2)
assert_eq(S.FormatSources(bd, label), "alts 2 | gbank 30", "format includes enabled gbank")
local paint = function(key, text) return "<" .. key .. ">" .. text .. "</>" end
assert_eq(S.FormatSources(bd, label, paint), "<alts>alts 2</> | <gbank>gbank 30</>", "format paints each source")
assert_eq(S.FormatSources(S.Breakdown(recipe, S.EnsureDB({}), { char = "X" }), label), nil, "nothing stored -> nil")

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

-- ReagentSources: per reagent the bags do not cover, the crafts each stored source allows,
-- capped at the crafts the whole pool can make (so no number exceeds the row's [N]).
local silk = { { ids = { 1 }, count = 3 }, { ids = { 2 }, count = 2 }, { ids = { 3 }, count = 3 } }
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [2] = 2 }, bank = {} }
db.characters["Bob-Realm"] = { bags = { [1] = 83, [3] = 5 }, bank = {} }
local me = { char = "Alice-Realm" }
assert_eq(S.Breakdown(silk, db, me).total, 1, "83 bolts but 5 thread (needs 3): 1 craft")
local rs = S.ReagentSources(silk, db, me)
assert_eq(#rs, 2, "leather is covered by bags: skipped")
assert_eq(rs[1].reagent, silk[1], "entry keeps its reagent")
assert_eq(rs[1].sources.alts, 1, "83 bolts = 27 crafts, capped at the pool's 1")
assert_eq(rs[2].sources.alts, 1, "5 thread = 1 craft")
assert_eq(rs[1].sources.bank, 0, "nothing in the bank")

db.characters["Alice-Realm"].bags[2] = 6
db.characters["Bob-Realm"].bags[3] = 9
assert_eq(S.Breakdown(silk, db, me).total, 3, "more leather and thread: 3 crafts")
rs = S.ReagentSources(silk, db, me)
assert_eq(rs[1].sources.alts, 3, "27 bolt crafts capped at 3")
assert_eq(rs[2].sources.alts, 3, "9 thread = 3 crafts")

local ids = { { ids = { 7, 8 }, count = 3 } }
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = {}, bank = { [7] = 3 } }
db.characters["Bob-Realm"] = { bags = { [8] = 3 }, bank = {} }
rs = S.ReagentSources(ids, db, me)
assert_eq(rs[1].sources.bank, 1, "quality variants pool per source (bank)")
assert_eq(rs[1].sources.alts, 1, "quality variants pool per source (alts)")
db.settings.alts = false
assert_eq(S.ReagentSources(ids, db, me)[1].sources.alts, 0, "disabled source counts 0")
db.settings.bank = false
assert_eq(S.ReagentSources(ids, db, me)[1], nil, "pool cannot craft -> nothing listed")
assert_eq(S.ReagentSources(silk, S.EnsureDB({}), { char = "X" })[1], nil, "nothing stored -> no entries")

-- FormatReagentSources: "Name: Bank 3 | Alts 2"
local multi = { sources = { bank = 3, alts = 2, gbank = 0 }, enabled = { bank = true, alts = true, gbank = true } }
assert_eq(S.FormatReagentSources(multi, "Cloth", label), "Cloth: bank 3 | alts 2", "several sources, zero left out")
assert_eq(S.FormatReagentSources(multi, "Cloth", label, paint), "Cloth: <bank>bank 3</> | <alts>alts 2</>", "paints each source")
assert_eq(S.FormatReagentSources({ sources = { bank = 0, alts = 0, gbank = 0 }, enabled = {} }, "X", label), nil, "no stock -> nil")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
