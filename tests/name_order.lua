-- A merged line's Includes in order (asked for in play): Roman numerals and numbers by what
-- they count, so the Emerald Tablet's volumes read Vol. I to Vol. X, the rest by name.
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local names = { "Emerald Tablet - Vol. X", "Emerald Tablet - Vol. IX", "Emerald Tablet - Thoth", "Emerald Tablet - Vol. IV", "Emerald Tablet - Vol. I",
  "Emerald Tablet - Vol. VIII", "Emerald Tablet - Vol. II", "Emerald Tablet - Tabula Smaragdina", "Emerald Tablet - Vol. V", "Emerald Tablet - Vol. III",
  "Emerald Tablet - Vol. VII", "Emerald Tablet - Vol. VI", "Book - Notes On Grand Alchemy 10", "Book - Notes On Grand Alchemy 2", "book - a cunning contraption" }
table.sort(names, PC.name_before)
check(table.concat(names, ", ") == "book - a cunning contraption, Book - Notes On Grand Alchemy 2, Book - Notes On Grand Alchemy 10, Emerald Tablet - Tabula Smaragdina, Emerald Tablet - Thoth, "
  .. "Emerald Tablet - Vol. I, Emerald Tablet - Vol. II, Emerald Tablet - Vol. III, Emerald Tablet - Vol. IV, Emerald Tablet - Vol. V, Emerald Tablet - Vol. VI, "
  .. "Emerald Tablet - Vol. VII, Emerald Tablet - Vol. VIII, Emerald Tablet - Vol. IX, Emerald Tablet - Vol. X", table.concat(names, ", "))
-- (in a merged line)
local lines = {}
for _, n in ipairs({ "Emerald Tablet - Vol. X", "Emerald Tablet - Vol. IX", "Emerald Tablet - Vol. V", "Emerald Tablet - Thoth" }) do
  lines[#lines + 1] = { key = n, name = n, lower = n:lower(), family = "tablet", count = 1, entities = {} }
end
local m = PC.items_merged(lines)[1]
check(table.concat(m.members, ", ") == "Emerald Tablet - Thoth, Emerald Tablet - Vol. V, Emerald Tablet - Vol. IX, Emerald Tablet - Vol. X", "a merged line's members so: " .. table.concat(m.members, ", "))
io.write("\nall checks passed\n")
