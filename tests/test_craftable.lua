-- Run: lua tests/test_craftable.lua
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

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
