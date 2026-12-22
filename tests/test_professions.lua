-- Run: lua tests/test_professions.lua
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

dofile(addonRoot .. "/Professions.lua")
local P = WhatCraft.Professions

local config = { PROFESSIONS = { Enchanting = true, Tailoring = false } }

assert_eq(P.IsSupported("Enchanting", config), true, "listed name is supported")
assert_eq(P.IsSupported("Tailoring", config), true, "flag false is still supported")
assert_eq(P.IsSupported("Mining", config), false, "unknown name is not supported")
assert_eq(P.IsSupported(nil, config), false, "nil name")
assert_eq(P.IsSupported("Enchanting", nil), false, "nil config")

assert_eq(table.concat(P.Names(config), ","), "Enchanting,Tailoring", "Names sorted")
assert_eq(table.concat(P.ModuleNames(config), ","), "enchanting,tailoring", "ModuleNames lowercased")

assert_eq(P.Mode(nil, "Enchanting"), "auto", "no db -> auto")
assert_eq(P.Mode({ settings = {} }, "Enchanting"), "auto", "missing professions table -> auto")
assert_eq(P.Mode({ settings = { professions = { Enchanting = "off" } } }, "Enchanting"), "off", "stored off")
assert_eq(P.Mode({ settings = { professions = { Enchanting = "banana" } } }, "Enchanting"), "auto", "invalid -> auto")

local function db(mode) return { settings = { professions = { X = mode } } } end
assert_eq(P.IsEnabled("Enchanting", config, nil), true, "auto follows flag true")
assert_eq(P.IsEnabled("Tailoring", config, nil), false, "auto follows flag false")
assert_eq(P.IsEnabled("Enchanting", config, { settings = { professions = { Enchanting = "off" } } }), false, "off hides")
assert_eq(P.IsEnabled("Tailoring", config, { settings = { professions = { Tailoring = "on" } } }), true, "on forces over flag false")
assert_eq(P.IsEnabled("Mining", config, { settings = { professions = { Mining = "on" } } }), false, "unknown never enabled")
assert_eq(P.IsEnabled(nil, config, nil), false, "nil name never enabled")

assert_eq(P.NextMode("auto"), "on", "cycle auto -> on")
assert_eq(P.NextMode("on"), "off", "cycle on -> off")
assert_eq(P.NextMode("off"), "auto", "cycle off -> auto")
assert_eq(P.NextMode("banana"), "auto", "cycle invalid -> auto")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
