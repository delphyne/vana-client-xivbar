-- init.lua run against stand-ins for the client's API (in its own environment, so nothing leaks into the other
-- tests): a HUD that records its elements, a player the test changes, and frames the test runs.
local T = require("test.t")

local DEFAULTS = {
  theme = "ffxiv", compact = false, scale = 1, offset_x = 0, offset_y = 0, dim_tp_bar = true, font = "UI",
  text_size = 14, text_offset = 0, text_colour = { 253, 252, 250, 255 }, full_tp_colour = { 80, 180, 250, 255 },
  stroke_width = 2, stroke_colour = { 50, 50, 50, 200 }, bar_width = 132, bar_spacing = 18, bar_offset = 0,
  compact_bar_width = 116, compact_bar_spacing = 16, compact_bar_offset = 0,
}

local function client(opts)
  opts = opts or {}
  local c = { hud = {}, lines = {}, settings = {}, event = false, missing = opts.missing or {},
    me = { hp = 1000, mp = 500, tp = 0, hpp = 100, mpp = 50 },
    screen = { width = 1920, height = 1080, ui_scale = 1 } }
  for k, v in pairs(DEFAULTS) do c.settings[k] = v end
  for k, v in pairs(opts.settings or {}) do c.settings[k] = v end
  local handlers = {}

  local function element(kind)
    return function(id, spec)
      if kind == "image" and c.missing[spec.path] then error(('"%s": No such file'):format(spec.path)) end
      local copy = { kind = kind }
      for k, v in pairs(spec) do copy[k] = v end
      c.hud[id] = copy
    end
  end

  local env = setmetatable({
    chat = { add = function(text) c.lines[#c.lines + 1] = text end },
    settings = { get = function(key)
      assert(DEFAULTS[key] ~= nil, "no setting " .. key)
      return c.settings[key]
    end },
    events = { on = function(name, fn)
      handlers[name] = handlers[name] or {}
      table.insert(handlers[name], fn)
    end },
    hud = {
      image = element("image"), text = element("text"),
      set = function(id, fields)
        local el = assert(c.hud[id], "hud.set on an unknown element " .. id)
        for k, v in pairs(fields) do el[k] = v end
      end,
      clear = function() c.hud = {} end,
      screen = function() return c.screen end,
    },
    game = {
      player = function() return c.me end,
      info = function() return { event = c.event } end,
    },
  }, { __index = _G })

  local function fire(name, ...)
    for _, fn in ipairs(handlers[name] or {}) do fn(...) end
  end
  function c.frame(n)
    for _ = 1, n or 1 do fire("frame", 1 / 60) end
  end
  function c.set(key, value)
    c.settings[key] = value
    fire("settings_changed", key, value)
  end

  for name in pairs(package.loaded) do
    if name:match("^lib%.") then package.loaded[name] = nil end
  end
  assert(loadfile("init.lua", "t", env))()
  return c
end

return {
  ["the bars and numbers appear where the addon drew them"] = function()
    local c = client()
    c.frame()
    T.equal({ c.hud.background.x, c.hud.background.y, c.hud.background.visible }, { 724, 1020, true })
    T.equal(c.hud.background.path, "themes/ffxiv/bar_bg.png")
    T.equal({ c.hud.hp.x, c.hud.mp.x, c.hud.tp.x }, { 739, 899, 1059 })
    T.equal({ c.hud.hp_text.text, c.hud.mp_text.text, c.hud.tp_text.text }, { "1000", "500", "0" })
    T.equal({ c.hud.hp_text.align, c.hud.hp_text.x }, { "right", 871 })
  end,

  ["a fill eases to its percentage and stops there"] = function()
    local c = client()
    c.frame()
    T.equal(c.hud.hp.w, 14)  -- a tenth of 132, rounded up
    c.frame(200)
    T.equal({ c.hud.hp.w, c.hud.mp.w }, { 132, 66 })
    c.me.hpp, c.me.hp = 50, 500
    c.frame()
    T.equal({ c.hud.hp.w, c.hud.hp_text.text }, { 125, "500" })
    c.frame(200)
    T.equal(c.hud.hp.w, 66)
  end,

  ["an empty bar is hidden"] = function()
    local c = client()
    c.frame()
    T.equal(c.hud.tp.visible, false)
    c.me.tp = 300
    c.frame(200)
    T.equal({ c.hud.tp.visible, c.hud.tp.w }, { true, 39 })
  end,

  ["TP dims until it is full, then its number changes colour"] = function()
    local c = client()
    c.me.tp = 999
    c.frame(200)
    T.equal(c.hud.tp.colour, { 255, 255, 255, 180 })
    T.equal(c.hud.tp_text.colour, { 253, 252, 250, 255 })
    c.me.tp = 1000
    c.frame(200)
    T.equal(c.hud.tp.colour, { 255, 255, 255, 255 })
    T.equal(c.hud.tp_text.colour, { 80, 180, 250, 255 })
  end,

  ["Dim TP Bar off leaves the bar alone"] = function()
    local c = client({ settings = { dim_tp_bar = false } })
    c.me.tp = 500
    c.frame(200)
    T.equal(c.hud.tp.colour, { 255, 255, 255, 255 })
  end,

  ["everything hides during an event and before the vitals arrive"] = function()
    local c = client()
    c.frame(5)
    c.event = true
    c.frame()
    T.equal({ c.hud.background.visible, c.hud.hp.visible, c.hud.hp_text.visible }, { false, false, false })
    c.event = false
    c.frame()
    T.equal({ c.hud.background.visible, c.hud.hp.visible, c.hud.hp_text.visible }, { true, true, true })
    c.me = { }
    c.frame()
    T.equal(c.hud.background.visible, false)
  end,

  ["a changed setting or screen rebuilds the bars"] = function()
    local c = client()
    c.frame()
    c.set("compact", true)
    c.frame()
    T.equal(c.hud.background.path, "themes/ffxiv/bar_compact.png")
    T.equal(c.hud.background.x, 960 - 211)
    c.screen = { width = 3840, height = 2160, ui_scale = 2 }
    c.frame()
    T.equal({ c.hud.background.x, c.hud.background.w, c.hud.hp.h }, { 1920 - 422, 842, 16 })
  end,

  ["the ffxiv theme outlines its numbers in its own colour"] = function()
    local c = client()
    c.frame()
    T.equal(c.hud.hp_text.outline, { 80, 70, 30, 150 })
    c.set("theme", "ffxi")
    c.frame()
    T.equal(c.hud.hp_text.outline, { 50, 50, 50, 200 })
    c.set("stroke_width", 0)
    c.frame()
    T.equal(c.hud.hp_text.outline, false)
  end,

  ["a theme that cannot be drawn falls back to ffxiv, with one warning"] = function()
    local c = client({ settings = { theme = "mine" }, missing = { ["themes/mine/bar_bg.png"] = true } })
    c.frame(3)
    T.equal(c.hud.background.path, "themes/ffxiv/bar_bg.png")
    T.equal(#c.lines, 1)
    assert(c.lines[1]:find('theme "mine" cannot be drawn', 1, true), c.lines[1])
    c.set("compact", false)
    c.frame()
    T.equal(#c.lines, 1)
  end,
}
