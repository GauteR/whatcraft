-- Run: lua tests/test_dispatch.lua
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

dofile(addonRoot .. "/Dispatch.lua")
local D = WhatCraft.Dispatch

local m, rest = D.Route("enchanting bank off")
assert_eq(m .. "|" .. rest, "enchanting|bank off", "route splits module and rest")
m, rest = D.Route("  Enchanting  ")
assert_eq(m .. "|" .. rest, "enchanting|", "route lowercases, trims")
m, rest = D.Route("")
assert_eq(m, nil, "empty -> no module")
assert_eq(rest, "", "empty rest")

local got
D.Register("enchanting", function(args) got = args end)
assert_eq(D.Handle("enchanting scan"), true, "Handle known module")
assert_eq(got, "scan", "handler receives rest")
assert_eq(D.Handle("cooking"), false, "unknown module")
assert_eq(table.concat(D.List(), ","), "enchanting", "List loaded modules")

if failures > 0 then
  print(string.format("%d failure(s)", failures))
  os.exit(1)
end
