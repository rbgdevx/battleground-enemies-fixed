#!/usr/bin/env python3
"""Refresh BGE's hostile range data from its bundled LibRangeCheck release.

From the addon root, run python3 scripts/generate-range-data.py (requires Lua 5.2+).
"""

import os
from pathlib import Path
import stat
import subprocess
from tempfile import NamedTemporaryFile


# Evaluate the upstream Lua tables so their client conditions and item order are preserved.
EXPORT = r'''
local function readFile(path)
  local file = assert(io.open(path, "rb"))
  local text = assert(file:read("*a"))
  assert(file:close())
  return text
end

local source = readFile(arg[1])
local static = assert(source:match("%-%- << STATIC CONFIG(.-)%-%- >> END OF STATIC CONFIG"), "missing stock calibration")
local environment = { pairs = pairs, ipairs = ipairs, table = { insert = table.insert } }
local calibrate = assert(load([[
local isRetail, isEra, isForever, isTBC, isMists, isCata = ...
local tinsert = table.insert
]] .. static .. "\nreturn HarmItems, HarmSpells", "hostile calibration", "t", environment))

local function renderTable(data)
  local keys = {}
  for key in pairs(data) do
    keys[#keys + 1] = key
  end
  table.sort(keys)
  local lines = { "  return {" }
  for _, key in ipairs(keys) do
    local label = type(key) == "number" and ("[" .. key .. "]") or key
    lines[#lines + 1] = "    " .. label .. " = { " .. table.concat(data[key], ", ") .. " },"
  end
  lines[#lines + 1] = "  }"
  return table.concat(lines, "\n")
end

local lines = { "do", "local _, class = UnitClass(\"player\")",
  "local interface = select(4, GetBuildInfo())", "local forever = interface >= 16000 and interface < 20000" }
local definitions = {}
local function define(name, data)
  local body = renderTable(data)
  if not definitions[body] then
    definitions[body] = name
    lines[#lines + 1] = "local function " .. name .. "()\n" .. body .. "\nend"
  end
  return definitions[body]
end

local flavors = {
  { "forever and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE", "ForeverBeta", true, false, true, false, false, false },
  { "forever", "Forever", false, false, true, false, false, false },
  { "WOW_PROJECT_ID == WOW_PROJECT_CLASSIC", "Era", false, true, false, false, false, false },
  { "WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC", "TBC", false, false, false, true, false, false },
  { "WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC", "Mists", false, false, false, false, true, false },
  { nil, "Retail", true, false, false, false, false, false },
}
local branches = {}
for i, flavor in ipairs(flavors) do
  local items, spells = calibrate(table.unpack(flavor, 3, 8))
  assert(items and items[30] and spells and spells.DRUID, "incomplete calibration for " .. flavor[2])
  local clause = flavor[1] and ((i == 1 and "if " or "elseif ") .. flavor[1] .. " then") or "else"
  branches[#branches + 1] = clause
  branches[#branches + 1] = "  Data.RangeItems = " .. define("items" .. flavor[2], items) .. "()"
  branches[#branches + 1] = "  Data.RangeSpells = " .. define("spells" .. flavor[2], spells) .. "()[class] or {}"
end
lines[#lines + 1] = table.concat(branches, "\n") .. "\nend"
local generated = table.concat(lines, "\n"):gsub("\n", "\n  ") .. "\nend\n"
io.write(generated)
'''

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "libs/LibRangeCheck-3.0/LibRangeCheck-3.0.lua"
OUTPUT = ROOT / "Data.lua"
BEGIN = "-- BEGIN generated hostile range data\n"
END = "-- END generated hostile range data"


def main():
    original = OUTPUT.read_bytes()
    text = original.decode("utf-8")
    if text.count(BEGIN) != 1 or text.count(END) != 1:
        raise ValueError("Expected one marked range-data block in Data.lua")
    start = text.index(BEGIN) + len(BEGIN)
    stop = text.index(END, start)
    generated = subprocess.run(
        ["lua", "-", str(SOURCE)], input=EXPORT, capture_output=True, text=True
    )
    if generated.returncode:
        raise SystemExit(generated.stderr)
    updated = (text[:start] + generated.stdout + text[stop:]).encode("utf-8")
    if updated == original:
        return
    with NamedTemporaryFile(dir=OUTPUT.parent, delete=False) as temp:
        temp_path = Path(temp.name)
    try:
        temp_path.write_bytes(updated)
        temp_path.chmod(stat.S_IMODE(OUTPUT.stat().st_mode))
        os.replace(temp_path, OUTPUT)
    finally:
        temp_path.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
