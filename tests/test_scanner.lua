-- Run: lua tests/test_scanner.lua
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

dofile(addonRoot .. "/Stock.lua")
dofile(addonRoot .. "/Scanner.lua")
local Scanner = WhatCraft.Scanner

local function join(t) return table.concat(t, ",") end

-- Forever values seen in game: NUM_BAG_SLOTS 4, NUM_TOTAL_EQUIPPED_BAG_SLOTS 5 (bag 5 = reagent bag),
-- NUM_BANKBAGSLOTS nil. Bag 5 is the player's reagent bag, never bank.
assert_eq(join(Scanner.BagIds(4, 5)), "0,1,2,3,4,5", "BagIds includes the reagent bag when the client has one")
assert_eq(join(Scanner.BagIds(4, nil)), "0,1,2,3,4", "BagIds without a reagent bag constant")
assert_eq(join(Scanner.BagIds(nil, nil)), "0,1,2,3,4", "BagIds falls back to 4 bag slots")

local bank = Scanner.BankIds(4, 5, nil)
assert_eq(bank[1], -1, "BankIds starts with the main bank container")
assert_eq(bank[2], 6, "BankIds skips the player's reagent bag (5)")
for _, id in ipairs(bank) do
  assert_eq(id == 5, false, "BankIds never contains bag 5 (found " .. id .. ")")
end

local classic = Scanner.BankIds(4, nil, 7)
assert_eq(classic[2], 5, "BankIds without a reagent bag starts at 5")
assert_eq(classic[#classic], 11, "BankIds uses NUM_BANKBAGSLOTS when given")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
