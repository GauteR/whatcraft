-- Run: lua tests/test_vendor_items.lua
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

dofile(addonRoot .. "/VendorItems.lua")
local V = WhatCraft.VendorItems

local seen, bad, dup = {}, 0, 0
for _, item in ipairs(V.ITEMS) do
  if type(item.id) ~= "number" or type(item.name) ~= "string" then bad = bad + 1 end
  if seen[item.id] then dup = dup + 1 end
  seen[item.id] = true
end
assert_eq(bad, 0, "every entry has a numeric id and a name")
assert_eq(dup, 0, "no duplicate ids")
assert_eq(#V.ITEMS >= 10, true, "threads, simple wood and vials are listed")

local set = V.Set()
assert_eq(set[2321], true, "Fine Thread is a vendor item")
assert_eq(set[4470], true, "Simple Wood is a vendor item")
assert_eq(set[999999], nil, "unknown item is not")
assert_eq(V.Set(), set, "set is built once")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
