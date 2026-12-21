-- Run: lua tests/test_core.lua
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

dofile(addonRoot .. "/Core.lua")
local Core = WhatCraft.EnchantingCore

local cmd, a, b = Core.ParseArg("")
assert_eq(cmd, "status", "empty -> status")
cmd, a, b = Core.ParseArg("  bank off ")
assert_eq(cmd .. "/" .. a .. "/" .. b, "source/bank/off", "source off")
cmd, a, b = Core.ParseArg("GBANK")
assert_eq(cmd .. "/" .. a .. "/" .. tostring(b), "source/gbank/toggle", "source default toggles")
cmd, a = Core.ParseArg("forget Bob-Realm")
assert_eq(cmd .. "/" .. a, "forget/Bob-Realm", "forget with name")
assert_eq((Core.ParseArg("scan")), "scan", "scan")
assert_eq((Core.ParseArg("DEBUG")), "debug", "debug")
assert_eq((Core.ParseArg("trace")), "trace", "trace")
assert_eq((Core.ParseArg("layout")), "layout", "layout")
assert_eq((Core.ParseArg("options")), "options", "options")
assert_eq((Core.ParseArg("OPTIONS")), "options", "options case-insensitive")
assert_eq((Core.ParseArg("banana")), "help", "unknown -> help")
assert_eq((Core.ParseArg("bank maybe")), "help", "bad value -> help")

assert_eq(Core.ApplyToggle(false, "on"), true, "on")
assert_eq(Core.ApplyToggle(true, "off"), false, "off")
assert_eq(Core.ApplyToggle(true, "toggle"), false, "toggle true")
assert_eq(Core.ApplyToggle(false, "toggle"), true, "toggle false")
assert_eq(Core.ApplyToggle(true, "xyz"), nil, "invalid -> nil")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
