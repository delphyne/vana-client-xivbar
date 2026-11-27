# vana-client-xivbar

XIV Bar for [vana-client](https://github.com/lenonk/vana-client): your HP, MP and TP as three bars at the bottom of
the screen, each with its number, in the look of Final Fantasy XIV or XI. It is a port of the Windower addon
[xivbar](https://github.com/Windower/Lua/tree/live/addons/xivbar) by Edeon, and uses that addon's images.

## What it does

- **Three bars.** HP, MP and TP, centred near the bottom of the screen. Each fill slides to its new value rather than
  jumping.
- **Three themes.** `ffxiv`, `ffxi` and `ffxiv-legacy`, and a compact layout of each for a small window.
- **TP at a glance.** The TP bar is dimmer until you have 1000 TP, and its number changes colour once you do.
- **Out of the way.** The bars hide during cutscenes and NPC conversations, and with the rest of the interface.

It has no commands and asks for no permissions.

## Settings

In the Mods window (`/lua settings xivbar`), or with `/lua set xivbar <key> <value>`.

| Setting | Key | Default | What it does |
| --- | --- | --- | --- |
| Theme | `theme` | `ffxiv` | `ffxiv`, `ffxi` or `ffxiv-legacy`. |
| Compact | `compact` | off | A narrower set of bars. |
| Size | `scale` | 1.0 | The bars' size, as a multiple of the interface's own scale. |
| Offset X | `offset_x` | 0 | Moves the bars left (negative) or right from the middle of the screen. |
| Offset Y | `offset_y` | 0 | Moves the bars up (negative) or down from their place near the bottom. |
| Dim TP Bar | `dim_tp_bar` | on | Draws the TP bar dimmer below 1000 TP. |
| Font | `font` | `UI` | `UI` (the interface's own), `Game`, `Regular` or `Bold`. |
| Text Size | `text_size` | 14 | The size of the numbers. |
| Text Offset | `text_offset` | 0 | Moves the numbers left (negative) or right. |
| Text Colour | `text_colour` | 253, 252, 250 | The numbers' colour. |
| Full TP Colour | `full_tp_colour` | 80, 180, 250 | The TP number's colour at 1000 TP and above. |
| Text Outline | `stroke_width` | 2 | The width of the outline round the numbers; 0 for none. |
| Text Outline Colour | `stroke_colour` | 50, 50, 50, 200 | The outline's colour. The `ffxiv` theme always uses its own. |
| Bar Width, Spacing, Offset | `bar_width`, `bar_spacing`, `bar_offset` | 132, 18, 0 | Where the fills sit inside the background image. For a theme of your own. |
| Compact Bar Width, Spacing, Offset | `compact_bar_width`, `compact_bar_spacing`, `compact_bar_offset` | 116, 16, 0 | The same, with Compact on. |

Offsets and widths are in the addon's units (Windower's UI pixels), which the client's interface scale and the Size
setting multiply.

## A theme of your own

1. Make a folder in `themes/`, say `themes/mine/`.
2. Put five PNGs in it: `bar_bg.png` (the background, drawn 472 by 24), `bar_compact.png` (the compact background,
   421 by 24), and `hp_fg.png`, `mp_fg.png`, `tp_fg.png` (the fills, each stretched to the bar's width and 8 high).
   The bundled themes are the pattern.
3. `/lua set xivbar theme mine` (the Theme row only lists the bundled three).
4. Set Bar Width, Bar Spacing and Bar Offset to fit your background.

A theme with a missing image is reported once in the chat log, and `ffxiv` is drawn instead.

## Install

```sh
make install
```

`make install` runs `make check` (below), then links this folder into vana-client's mods folder as `xivbar`:
`~/.local/share/vana-client/mods` on Linux (`$XDG_DATA_HOME` if set), `~/Library/Application Support/vana-client/mods`
on macOS (`MODS_DIR=...` overrides). It is a link, so `/lua reload xivbar` loads an edit. Then in the client: Config →
Settings → Mods, switch on **XIV Bar**, and `/lua load xivbar`.

The client's own HP, MP and TP display stays as it is.

## Differences from the Windower addon

- Settings live in the Mods window rather than in `data/settings.xml`, and a change shows at once: no reload.
- Everything is scaled by the client's interface scale (and the Size setting), where the addon drew in Windower's UI
  pixels.
- The background is drawn at the bundled images' size (472 by 24, compact 421 by 24) rather than at the image's own,
  so a custom background of another size is stretched to that.
- Each number is right-aligned to the right end of its bar; the addon started it part way along the bar. Text Offset
  still moves it.
- The numbers use one of the client's fonts (the Font setting) rather than any installed font, and their size is
  matched to the addon's point sizes by eye.
- The fills slide at the same speed whatever the frame rate; the addon moved them once per rendered frame.
- The numbers come from the client's own state (`game.player`), so no packets are read.

## Development

| Target | What it does |
| --- | --- |
| `make check` | `luac -p` on every Lua file, `tools/check-globals.sh` (no stray globals; `lib/` may use Lua's own names only), `tools/check.py` on `mod.toml`, then the tests. |
| `make test` | `lua test/run.lua`: every `test/test_*.lua`. `lua test/run.lua lib` runs one. |
| `make stubs` | LuaLS stubs of the client's API (`vana-client lua-stubs`) into `stubs/`, and a `.luarc.json` for the editor. |
| `make uninstall` | Removes the link. |

| File | What it holds |
| --- | --- |
| `init.lua` | The glue to the client: the HUD images and texts, the settings, the frame handler. |
| `lib/layout.lua` | The theme's files and geometry, and where each bar and number goes (the addon's `theme.lua` and `ui.lua`). |
| `lib/ease.lua` | How a fill moves towards its value, and TP as a percentage. |
| `themes/` | The addon's images, unchanged. |

## Licence

BSD 3-clause, as the addon: see [LICENSE](LICENSE). The images in `themes/` are Edeon's.
