-- Run: lua tests/test_stock.lua
local root = arg[0]:match("^(.*)[/\\]") or "."
local addonRoot = root .. "/../whatcraft-enchanting"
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

-- ReagentSources: stock of one reagent (all quality variants) per source
db = S.EnsureDB({})
db.characters["Alice-Realm"] = { bags = { [5] = 1 }, bank = { [5] = 12, [6] = 2 } }
db.characters["Bob-Realm"] = { bags = { [6] = 4 }, bank = { [5] = 1 } }
db.guilds["Guild-Realm"] = { items = { [5] = 30 } }
local src = S.ReagentSources({ 5, 6 }, db, { char = "Alice-Realm", guild = "Guild-Realm" })
assert_eq(src.bags, 1, "reagent bags")
assert_eq(src.bank, 14, "reagent bank sums variants")
assert_eq(src.alts, 5, "reagent alts")
assert_eq(src.gbank, 30, "reagent gbank value kept")
assert_eq(src.enabled.gbank, false, "reagent gbank disabled by default")

-- FormatSources: only enabled, non-zero stored sources; nil when nothing stored
local label = function(k) return k end
assert_eq(S.FormatSources(src, label), "bank 14 · alts 5", "format skips bags and disabled gbank")
db.settings.gbank = true
src = S.ReagentSources({ 5, 6 }, db, { char = "Alice-Realm", guild = "Guild-Realm" })
assert_eq(S.FormatSources(src, label), "bank 14 · alts 5 · gbank 30", "format includes enabled gbank")
local paint = function(key, text) return "<" .. key .. ">" .. text .. "</>" end
assert_eq(S.FormatSources(src, label, paint), "<bank>bank 14</> · <alts>alts 5</> · <gbank>gbank 30</>", "format paints each source")
assert_eq(S.FormatSources({ bank = 0, alts = 0, gbank = 0, enabled = { bank = true, alts = true, gbank = true } }, label), nil, "nothing stored -> nil")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
