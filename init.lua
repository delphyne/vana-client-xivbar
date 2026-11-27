-- XIV Bar: your HP, MP and TP as three bars at the bottom of the screen, in the look of Final Fantasy XIV or XI. A
-- port of the Windower addon xivbar (Edeon) to vana-client.
--
-- The places and the bars' movement live in lib/ (plain Lua, tested under test/); this file is the glue to the
-- client: game.player for the numbers, HUD images and texts for the bars, settings for the options.
local layout = require("lib.layout")
local ease = require("lib.ease")

local FALLBACK_THEME = "ffxiv"
-- The alpha of a TP bar that is not full yet, with Dim TP Bar on.
local DIM_ALPHA = 180
-- hud.text's size is a multiple of the UI's text; the addon's sizes are points, and 12 of them make about one.
local POINTS = 12
local FONTS = { ui = false, game = "game", regular = "regular", bold = "bold" }

local function rgba(c, alpha)
  c = type(c) == "table" and c or {}
  return { c[1] or c.r or 255, c[2] or c.g or 255, c[3] or c.b or 255, alpha or c[4] or c.a or 255 }
end

local function options()
  local get = settings.get
  return {
    theme = tostring(get("theme")),
    compact = get("compact") and true or false,
    scale = tonumber(get("scale")) or 1,
    offset_x = get("offset_x"), offset_y = get("offset_y"),
    bar_width = get("bar_width"), bar_spacing = get("bar_spacing"), bar_offset = get("bar_offset"),
    compact_bar_width = get("compact_bar_width"), compact_bar_spacing = get("compact_bar_spacing"),
    compact_bar_offset = get("compact_bar_offset"),
    dim_tp_bar = get("dim_tp_bar") and true or false,
    font = FONTS[tostring(get("font")):lower()] or nil,
    text_size = get("text_size"), text_offset = get("text_offset"),
    text_colour = rgba(get("text_colour")), full_tp_colour = rgba(get("full_tp_colour")),
    stroke_width = get("stroke_width"), stroke_colour = rgba(get("stroke_colour")),
  }
end

local ui = {
  built = nil,    -- what the elements were built for: the screen and the settings' serial
  serial = 0,     -- bumped when a setting changes
  o = nil, theme = nil, at = nil,
  shown = nil,    -- whether the bars are on screen
  widths = { hp = 0, mp = 0, tp = 0 },  -- each bar's fill, in the addon's pixels
  drawn = {},     -- what each element last showed, so nothing is set twice
  warned = {},    -- the themes already reported as broken
}

local function images(theme, at)
  hud.image("background", { x = at.background.x, y = at.background.y, w = at.background.w, h = at.background.h,
    path = theme.background, visible = false })
  for _, name in ipairs(layout.BARS) do
    hud.image(name, { x = at[name].x, y = at[name].y, w = 1, h = at[name].h, path = theme.bars[name], layer = 1,
      visible = false })
  end
end

-- Creates every element, hidden, for this screen and these settings.
local function build(screen)
  local o = options()
  local theme = layout.theme(o)
  local k = screen.ui_scale * o.scale
  local at = layout.place(theme, o, screen.width, screen.height, k)
  hud.clear()
  local ok, err = pcall(images, theme, at)
  if not ok then
    -- A theme whose files are missing (a custom one named with /lua set): say so once and draw the default.
    if not ui.warned[o.theme] then
      ui.warned[o.theme] = true
      chat.add(("[xivbar] theme %q cannot be drawn (%s); using %s"):format(o.theme, tostring(err), FALLBACK_THEME),
        { colour = 167 })
    end
    o.theme = FALLBACK_THEME
    theme = layout.theme(o)
    at = layout.place(theme, o, screen.width, screen.height, k)
    hud.clear()
    images(theme, at)
  end
  local outline = o.stroke_width > 0 and rgba(theme.stroke_colour) or false
  for _, name in ipairs(layout.BARS) do
    hud.text(name .. "_text", { x = at[name].text_x, y = at[name].text_y, text = "", align = "right", layer = 2,
      size = o.text_size / POINTS * o.scale, colour = o.text_colour, font = o.font, outline = outline,
      outline_width = math.max(0.5, math.min(4, o.stroke_width)), visible = false })
  end
  ui.o, ui.theme, ui.at = o, theme, at
  ui.shown, ui.drawn = false, {}
end

local function show(on)
  if ui.shown == on then return end
  ui.shown = on
  hud.set("background", { visible = on })
  for _, name in ipairs(layout.BARS) do
    hud.set(name .. "_text", { visible = on })
    if not on then hud.set(name, { visible = false }) end
  end
  ui.drawn = {}
end

-- One bar: its fill eased towards `percent`, its number, and for TP the colours of a full bar.
local function draw(name, current, percent, steps)
  local o, theme = ui.o, ui.theme
  local width = ease.advance(ui.widths[name], ease.target(percent, theme.bar_width), theme.bar_width, steps)
  ui.widths[name] = width
  local full = name == "tp" and current >= 1000
  local alpha = (name == "tp" and o.dim_tp_bar and not full) and DIM_ALPHA or 255
  local sig = width .. "|" .. alpha
  if ui.drawn[name] ~= sig then
    ui.drawn[name] = sig
    hud.set(name, { visible = width > 0, w = math.max(1, width * ui.at.k), h = ui.at[name].h,
      colour = { 255, 255, 255, alpha } })
  end
  sig = current .. "|" .. tostring(full)
  if ui.drawn[name .. "_text"] ~= sig then
    ui.drawn[name .. "_text"] = sig
    hud.set(name .. "_text", { text = tostring(current), colour = full and o.full_tp_colour or o.text_colour })
  end
end

local tick = ease.clock()

events.on("frame", function(dt)
  local screen = hud.screen()
  local built = table.concat({ screen.width, screen.height, screen.ui_scale, ui.serial }, "|")
  if ui.built ~= built then
    ui.built = built
    build(screen)
  end
  local me = game.player()
  -- Hidden until the server has sent our vitals, and during events (cutscenes, NPC talk), as the addon hid on
  -- status 4.
  if not me or not me.hp or game.info().event then
    show(false)
    return
  end
  show(true)
  local steps = tick(dt)
  draw("hp", me.hp, me.hpp or 0, steps)
  draw("mp", me.mp or 0, me.mpp or 0, steps)
  draw("tp", me.tp or 0, ease.tp_percent(me.tp or 0), steps)
end)

events.on("settings_changed", function()
  ui.serial = ui.serial + 1
end)
