-- Run: lua tests/test_config_professions.lua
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

dofile(addonRoot .. "/Config.lua")
dofile(addonRoot .. "/Professions.lua")
local P, Config = WhatCraft.Professions, WhatCraft.Config

assert_eq(P.IsEnabled("Enchanting", Config, nil), true, "Enchanting on by default")
assert_eq(P.IsEnabled("Tailoring", Config, nil), true, "Tailoring on by default")
assert_eq(table.concat(P.ModuleNames(Config), ","), "enchanting,tailoring", "slash modules")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
