-- A Mix page's line at the list's bottom edge (seen in play): a line's slider could be set
-- while its bar wasn't drawn, the bar's box being a pixel taller than its picture and only
-- drawn once wholly above the list's bottom. The list rarely has a whole number of lines in
-- view, so there was such a line at most scroll positions. Now a bar is drawn cut at the
-- list's bottom, as far as it is in view: every line whose picture is drawn has its bar.
-- (The top has no such line: what is scrolled above the list is drawn and hidden behind the
-- panel's top part.)
dofile("tests/support/stubs.lua")
load_mod()
print = function() end
PC.text.substance.word = {}
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function step(n) for _ = 1, n or 1 do frame_num = frame_num + 1; OnWorldPostUpdate(); end_of_frame() end end
settings["potion_cellar.page"] = "mix_flask"
tap(KEY_CELLAR); step(2)
for _, s in ipairs(PC.substances()) do
  if s.icon == "flask" then for _, id in ipairs(s.ids) do PC.amounts[id] = 500 end end
end
step(2)
local LINE, IDS = PC.widgets.ID.LINE_ICON, 5
-- (the list's bottom: the divider under it)
local function list_bottom() for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == PC.widgets.ID.BOTTOM_DIVIDER then return w[4] end end end
local missing, cut, past, positions = {}, 0, 0, 0
for s = 0, 60 do
  PC.ui.list_goal, PC.ui.list_scroll = s, s
  step()
  local by_id, bottom = {}, list_bottom()
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] then by_id[w[6]] = w end end
  for id, w in pairs(by_id) do
    if id >= LINE and id < LINE + IDS * 1000 and (id - LINE) % IDS == 0 then
      local bar = by_id[id + 3]
      if not bar then missing[#missing + 1] = "scrolled " .. s .. ": the line at " .. w[4] end
      if bar then
        local h = bar.sy * 20
        if bar[4] + h > bottom + 0.001 then past = past + 1 end
        if bar[4] + 19 > bottom then cut = cut + 1 end
      end
    end
  end
  positions = positions + 1
end
check(#missing == 0, "every line whose picture is drawn has its bar, at " .. positions .. " scroll positions" .. (#missing > 0 and (": " .. table.concat(missing, "; ")) or ""))
check(cut > 0 and past == 0, "the bars at the bottom edge cut there (" .. cut .. " of them), none reaching past it")
io.write("\nall checks passed\n")
