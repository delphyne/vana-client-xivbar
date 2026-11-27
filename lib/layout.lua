-- Where everything goes: the addon's theme.lua and ui.lua (ui:position) as one function of the options and the
-- screen. The addon worked in Windower's UI pixels; here every length is multiplied by `k`, the window pixels per UI
-- unit, so the bars keep their proportions on any display.
local M = {}

M.BARS = { "hp", "mp", "tp" }

-- The addon's fixed numbers.
local BAR_HEIGHT = 8
local BG_HEIGHT = 24
local BG_WIDTH, BG_WIDTH_COMPACT = 472, 421  -- the background images' own sizes
local TOTAL_WIDTH, TOTAL_WIDTH_COMPACT = 472, 422  -- what the addon centres on
local FROM_BOTTOM = 60
local BAR_LEFT = { 15, 25, 35 }
-- The ffxiv theme always draws its numbers with this outline, whatever the settings say.
local FFXIV_STROKE = { 80, 70, 30, 150 }

-- The theme's choices: which files, how wide a bar is, the outline of the numbers.
--   o: theme, compact, bar_width, bar_spacing, bar_offset, compact_bar_width, compact_bar_spacing,
--      compact_bar_offset, stroke_colour
function M.theme(o)
  local dir = "themes/" .. o.theme .. "/"
  local t = {
    background = dir .. (o.compact and "bar_compact.png" or "bar_bg.png"),
    bars = { hp = dir .. "hp_fg.png", mp = dir .. "mp_fg.png", tp = dir .. "tp_fg.png" },
    background_width = o.compact and BG_WIDTH_COMPACT or BG_WIDTH,
    total_width = o.compact and TOTAL_WIDTH_COMPACT or TOTAL_WIDTH,
    bar_width = o.compact and o.compact_bar_width or o.bar_width,
    bar_spacing = o.compact and o.compact_bar_spacing or o.bar_spacing,
    bar_offset = o.compact and o.compact_bar_offset or o.bar_offset,
    stroke_colour = o.theme == "ffxiv" and FFXIV_STROKE or o.stroke_colour,
  }
  return t
end

-- The places, in window pixels.
--   t: M.theme's result; o: offset_x, offset_y, text_offset; width, height: the window; k: pixels per UI unit
-- Returns { background = {x, y, w, h}, hp = {x, y, h, text_x, text_y}, mp = ..., tp = ..., k = k }: a bar's x and y
-- are its left end and top, text_x the right edge of its number: the bar's right end.
function M.place(t, o, width, height, k)
  local x = width / 2 - t.total_width * k / 2 + o.offset_x * k
  local y = height - FROM_BOTTOM * k + o.offset_y * k
  local out = {
    k = k,
    background = { x = math.floor(x), y = math.floor(y), w = t.background_width * k, h = BG_HEIGHT * k },
  }
  local pitch = t.bar_width + t.bar_spacing
  for i, name in ipairs(M.BARS) do
    out[name] = {
      x = math.floor(x + (BAR_LEFT[i] + t.bar_offset + pitch * (i - 1)) * k),
      y = math.floor(y + 2 * k),
      h = BAR_HEIGHT * k,
      -- The number ends where the bar does. (The addon started it 50 or 55 into the bar and let it run right.)
      text_x = math.floor(x + (BAR_LEFT[i] + t.bar_offset + pitch * (i - 1) + t.bar_width + o.text_offset) * k),
      text_y = math.floor(y + 2 * k),
    }
  end
  return out
end

return M
