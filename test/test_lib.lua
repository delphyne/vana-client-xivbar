-- lib/layout.lua and lib/ease.lua against the addon's numbers.
local T = require("test.t")
local layout = require("lib.layout")
local ease = require("lib.ease")

local function opts(over)
  local o = {
    theme = "ffxiv", compact = false, offset_x = 0, offset_y = 0, text_offset = 0,
    bar_width = 132, bar_spacing = 18, bar_offset = 0,
    compact_bar_width = 116, compact_bar_spacing = 16, compact_bar_offset = 0,
    stroke_colour = { 50, 50, 50, 200 },
  }
  for key, v in pairs(over or {}) do o[key] = v end
  return o
end

return {
  ["the theme names its five images"] = function()
    local t = layout.theme(opts({ theme = "ffxi" }))
    T.equal(t.background, "themes/ffxi/bar_bg.png")
    T.equal(t.bars, { hp = "themes/ffxi/hp_fg.png", mp = "themes/ffxi/mp_fg.png", tp = "themes/ffxi/tp_fg.png" })
    T.equal({ t.total_width, t.bar_width, t.bar_spacing }, { 472, 132, 18 })
  end,

  ["compact takes the compact image and geometry"] = function()
    local t = layout.theme(opts({ compact = true, compact_bar_offset = 3 }))
    T.equal(t.background, "themes/ffxiv/bar_compact.png")
    T.equal({ t.total_width, t.background_width, t.bar_width, t.bar_spacing, t.bar_offset }, { 422, 421, 116, 16, 3 })
  end,

  ["only the ffxiv theme forces its outline"] = function()
    T.equal(layout.theme(opts()).stroke_colour, { 80, 70, 30, 150 })
    T.equal(layout.theme(opts({ theme = "ffxi" })).stroke_colour, { 50, 50, 50, 200 })
  end,

  ["the bars sit where the addon put them on a 1920x1080 screen"] = function()
    local o = opts()
    local at = layout.place(layout.theme(o), o, 1920, 1080, 1)
    -- x = 1920 / 2 - 472 / 2 = 724, y = 1080 - 60 = 1020
    T.equal(at.background, { x = 724, y = 1020, w = 472, h = 24 })
    T.equal({ at.hp.x, at.mp.x, at.tp.x }, { 724 + 15, 724 + 25 + 150, 724 + 35 + 300 })
    T.equal({ at.hp.y, at.hp.h }, { 1022, 8 })
    -- Each number's right edge is its bar's right end.
    T.equal({ at.hp.text_x, at.mp.text_x, at.tp.text_x }, { 724 + 15 + 132, 724 + 25 + 150 + 132, 724 + 35 + 300 + 132 })
  end,

  ["offsets and the scale move and size everything"] = function()
    local o = opts({ offset_x = 10, offset_y = -20, text_offset = 5 })
    local at = layout.place(layout.theme(o), o, 2000, 1000, 2)
    -- x = 1000 - 472 + 20 = 548, y = 1000 - 120 - 40 = 840
    T.equal(at.background, { x = 548, y = 840, w = 944, h = 48 })
    T.equal({ at.hp.x, at.hp.y, at.hp.h }, { 548 + 30, 844, 16 })
    T.equal(at.hp.text_x, 548 + (15 + 132 + 5) * 2)
  end,

  ["a percentage fills that part of the bar, rounded down"] = function()
    T.equal({ ease.target(100, 132), ease.target(50, 132), ease.target(1, 132), ease.target(0, 132) }, { 132, 66, 1, 0 })
  end,

  ["TP is full at 1000 and stays full above it"] = function()
    T.equal({ ease.tp_percent(0), ease.tp_percent(500), ease.tp_percent(1000), ease.tp_percent(3000) }, { 0.0, 50.0, 100.0, 100 })
  end,

  ["a step closes a tenth of the gap, at least a pixel"] = function()
    T.equal(ease.step(0, 100, 132), 10)
    T.equal(ease.step(100, 0, 132), 90)
    T.equal(ease.step(99, 100, 132), 100)
    T.equal(ease.step(1, 0, 132), 0)
    T.equal(ease.step(50, 50, 132), 50)
  end,

  ["steps always arrive and never overshoot"] = function()
    local w = 0
    for _ = 1, 200 do w = ease.advance(w, 132, 132, 1) end
    T.equal(w, 132)
    T.equal(ease.advance(132, 0, 132, 1000), 0)
    T.equal(ease.advance(10, 20, 132, 0), 10)
  end,

  ["the clock turns frame time into steps at 60 a second"] = function()
    local tick = ease.clock()
    T.equal(tick(1 / 60), 1)
    T.equal(tick(1 / 120), 0)
    T.equal(tick(1 / 120), 1)
    T.equal(tick(5), 10)  -- a long frame is capped
  end,
}
