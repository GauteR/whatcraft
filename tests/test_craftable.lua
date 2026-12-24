-- Run: lua tests/test_craftable.lua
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
local C = WhatCraft.Craftable

assert_eq(C.Count({ { id = 1, count = 2 }, { id = 2, count = 1 } }, { [1] = 5, [2] = 9 }), 2, "min over reagents")
assert_eq(C.Count({ { id = 1, count = 2 } }, { [1] = 1 }), 0, "not enough -> 0")
assert_eq(C.Count({ { id = 1, count = 1 }, { id = 2, count = 1 } }, { [1] = 9 }), 0, "missing reagent -> 0")
assert_eq(C.Count({}, { [1] = 9 }), 0, "empty reagent list -> 0")
assert_eq(C.Count(nil, {}), 0, "nil reagents -> 0")
assert_eq(C.Count({ { id = 1, count = 1 } }, nil), 0, "nil stock -> 0")
assert_eq(C.Count({ { id = 1, count = 0 } }, { [1] = 9 }), 0, "zero needed ignored -> 0")
-- alternative item ids (quality variants) pool their stock
assert_eq(C.Count({ { ids = { 1, 2 }, count = 2 } }, { [1] = 1, [2] = 3 }), 2, "ids pooled")
assert_eq(C.Count({ { ids = { 1, 2 }, count = 2 }, { id = 3, count = 1 } }, { [1] = 4, [3] = 1 }), 1, "ids + plain reagent")

-- Intermediate crafts: a reagent with a known sub-recipe is covered by crafting it from raw mats.
-- Items: 10 = bolt (made from 2 x cloth 20, yield 1), 30 = thread, 40 = other raw mat.
local bolt = { [10] = { reagents = { { id = 20, count = 2 } }, yield = 1 } }
local needBolts = { { id = 10, count = 2 } }
assert_eq(C.Count(needBolts, { [20] = 8 }, bolt), 2, "loose cloth only -> crafts bolts (8 cloth = 4 bolts = 2 crafts)")
assert_eq(C.Count(needBolts, { [20] = 8 }), 0, "no intermediates map -> old behaviour")
assert_eq(C.Count(needBolts, { [20] = 8 }, {}), 0, "empty intermediates map -> old behaviour")
assert_eq(C.Count(needBolts, { [10] = 2, [20] = 4 }, bolt), 2, "held bolts plus craftable bolts add up")
assert_eq(C.Count(needBolts, { [10] = 4 }, bolt), 2, "held bolts only, intermediates map given")
assert_eq(C.Count(needBolts, { [20] = 3 }, bolt), 0, "not enough cloth for the missing bolts -> 0")
assert_eq(C.Count(needBolts, {}, bolt), 0, "nothing in stock -> 0")
-- yield above one rounds the crafts needed up
local yield2 = { [10] = { reagents = { { id = 20, count = 3 } }, yield = 2 } }
assert_eq(C.Count({ { id = 10, count = 3 } }, { [20] = 6 }, yield2), 1, "yield 2: 3 bolts needs 2 crafts = 6 cloth")
assert_eq(C.Count({ { id = 10, count = 3 } }, { [20] = 5 }, yield2), 0, "yield 2: 5 cloth is not enough for 3 bolts")
assert_eq(C.Count({ { id = 10, count = 1 } }, { [20] = 6 }, yield2), 4, "yield 2: 6 cloth = 2 crafts = 4 bolts")
-- the recipe's own raw reagents limit the count too
assert_eq(C.Count({ { id = 10, count = 1 }, { id = 30, count = 1 } }, { [20] = 8, [30] = 2 }, bolt), 2, "thread limits")
-- quality variants pool for reagents and sub-reagents
local pooled = { [10] = { reagents = { { ids = { 21, 22 }, count = 2 } }, yield = 1 } }
assert_eq(C.Count(needBolts, { [21] = 3, [22] = 5 }, pooled), 2, "sub-reagent ids pooled")
assert_eq(C.Count({ { ids = { 10, 11 }, count = 2 } }, { [11] = 2, [20] = 2 }, bolt), 1, "reagent ids: held variant plus crafted")
-- raw mats shared by two reagents are not counted twice
local shared = {
  { id = 10, count = 1 }, -- bolt, 2 cloth each
  { id = 20, count = 2 }, -- cloth itself
}
assert_eq(C.Count(shared, { [20] = 8 }, bolt), 2, "shared cloth: n crafts need 4n cloth, 8 cloth -> 2")
assert_eq(C.Count(shared, { [20] = 7 }, bolt), 1, "shared cloth: 7 cloth -> 1")
assert_eq(C.Count(shared, { [10] = 1, [20] = 6 }, bolt), 2, "shared cloth with a held bolt")

-- BuildIntermediates: output item -> { reagents, yield } from schematic-like recipes
local recipes = {
  { outputItemID = 10, yield = 1, reagents = { { id = 20, count = 2 } } },
  { outputItemID = 11, yield = 2, reagents = { { ids = { 21, 22 }, count = 3 } } },
  { outputItemID = nil, yield = 1, reagents = { { id = 20, count = 1 } } }, -- enchant: no output item
  { outputItemID = 12, yield = 1, reagents = {} }, -- no reagents: skipped
}
local idx = C.BuildIntermediates(recipes)
assert_eq(idx[10].yield, 1, "index: yield")
assert_eq(idx[10].reagents[1].id, 20, "index: reagents kept")
assert_eq(idx[11].yield, 2, "index: yield 2")
assert_eq(idx[12], nil, "index: recipe without reagents skipped")
assert_eq(next(C.BuildIntermediates({ recipes[3] })), nil, "index: recipe without output item skipped")
assert_eq(next(C.BuildIntermediates(nil)), nil, "index: nil input -> empty")
local dup = C.BuildIntermediates({
  { outputItemID = 10, yield = 1, reagents = { { id = 20, count = 2 } } },
  { outputItemID = 10, yield = 1, reagents = { { id = 99, count = 9 } } },
})
assert_eq(dup[10].reagents[1].id, 20, "index: first recipe per output wins")
-- the index feeds Count
assert_eq(C.Count({ { id = 10, count = 1 } }, { [20] = 6 }, idx), 3, "index works in Count")

-- Essence conversions (right-click, not a recipe): 3 lesser = 1 greater, 1 greater = 3 lesser
local conv = C.BuildIntermediates(C.EssenceRecipes({ { lesser = 11174, greater = 11175 } }))
assert_eq(conv[11175].yield, 1, "conversion: greater yield 1")
assert_eq(conv[11175].reagents[1].id .. "x" .. conv[11175].reagents[1].count, "11174x3", "conversion: greater from 3 lesser")
assert_eq(conv[11174].yield, 3, "conversion: lesser yield 3")
assert_eq(conv[11174].reagents[1].id .. "x" .. conv[11174].reagents[1].count, "11175x1", "conversion: lesser from 1 greater")
local needLesser = { { id = 11174, count = 1 } }
assert_eq(C.Count(needLesser, { [11174] = 3 }, conv), 3, "3 lesser, no greater")
assert_eq(C.Count(needLesser, { [11174] = 3, [11175] = 2 }, conv), 9, "3 lesser + 2 greater = 9 crafts")
assert_eq(C.Count(needLesser, { [11175] = 2 }, conv), 6, "greater only -> lesser")
assert_eq(C.Count({ { id = 11175, count = 1 } }, { [11174] = 7 }, conv), 2, "lesser only -> greater")
assert_eq(C.Count({ { id = 11174, count = 2 }, { id = 11175, count = 1 } }, { [11174] = 3, [11175] = 2 }, conv), 1,
  "recipe needing both: held greater is not also spent on conversions")
assert_eq(next(C.EssenceRecipes(nil)), nil, "no pairs -> no recipes")
-- an existing real recipe for the same item wins over the conversion
local mixed = C.EssenceRecipes({ { lesser = 11174, greater = 11175 } })
table.insert(mixed, 1, { outputItemID = 11175, yield = 1, reagents = { { id = 99, count = 1 } } })
local merged = C.BuildIntermediates(mixed)
assert_eq(merged[11175].reagents[1].id, 99, "real recipe wins")

-- Vendor materials (4th argument): items vendors always sell never limit the count.
local vendor = { [3] = true, [4] = true }
local withThread = { { id = 1, count = 2 }, { id = 3, count = 1 } }
assert_eq(C.Count(withThread, { [1] = 6 }, nil, vendor), 3, "vendor reagent with none in stock does not limit")
assert_eq(C.Count(withThread, { [1] = 6 }), 0, "no vendor set -> old behaviour")
assert_eq(C.Count(withThread, { [1] = 6 }, nil, {}), 0, "empty vendor set -> old behaviour")
assert_eq(C.Count(withThread, { [1] = 1 }, nil, vendor), 0, "other reagents still limit")
assert_eq(C.Count({ { id = 3, count = 1 }, { id = 4, count = 2 } }, {}, nil, vendor), 0, "only vendor reagents -> 0 (no count shown)")
assert_eq(C.Count({ { ids = { 5, 3 }, count = 1 }, { id = 1, count = 1 } }, { [1] = 4 }, nil, vendor), 4, "ids with one vendor id is vendor-supplied")
assert_eq(C.Count({ { ids = { 5, 6 }, count = 1 }, { id = 1, count = 1 } }, { [1] = 4 }, nil, vendor), 0, "ids with no vendor id still limit")
-- expanded path: thread is a plain reagent next to a craftable bolt
assert_eq(C.Count({ { id = 10, count = 2 }, { id = 3, count = 1 } }, { [20] = 8 }, bolt, vendor), 2, "vendor thread beside crafted bolts")
-- vendor item as sub-reagent of an intermediate
local boltThread = { [10] = { reagents = { { id = 20, count = 2 }, { id = 3, count = 1 } }, yield = 1 } }
assert_eq(C.Count(needBolts, { [20] = 8 }, boltThread, vendor), 2, "vendor sub-reagent of a conversion does not limit")
assert_eq(C.Count(needBolts, { [20] = 8 }, boltThread), 0, "vendor sub-reagent limits without the set")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
