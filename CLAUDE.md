# Working in this repo

- The repo root is the mod folder (`mod.toml`, `init.lua`, `themes/`). `make install` links it into the client's mods
  folder (`~/.local/share/vana-client/mods/xivbar` on Linux, `~/Library/Application Support/vana-client/mods/xivbar`
  on macOS), so an edit is live after `/lua reload xivbar` in game; tell the user when one is needed.
- `make check` before handing over: Lua syntax and stray globals on every Lua file, `tools/check.py` on `mod.toml`
  (setting `values` / `options` lengths, at most 201 values in an `int` / `number` row, no command named `lua` or
  `mods`), then the tests. The host's Lua may be 5.5; the client runs 5.4: avoid 5.5-only syntax.
- Keep logic that does not need the client in `lib/` (Lua's own names only; check-globals enforces it) with tests in
  `test/test_*.lua`; `init.lua` is the glue to the client's API, and `test/test_init.lua` runs it against stand-ins.
- The API is vana-client's: `../vana-client/docs/modding/reference/` (our fork, delphyne/vana-client; upstream
  lenonk/vana-client). Settings are read-only from Lua (`settings.get`).
- The Windower addon (`addons/xivbar` in Windower/Lua; a checkout is at `../windower-Lua`) is the model for the look
  and the numbers; the README lists where the port differs. The images in `themes/` are the addon's, unchanged, and
  `LICENSE` carries its notice: keep both.
- Nothing here has been seen in the game yet: the text sizes and the numbers' vertical place were worked out from the
  addon's numbers, not from a screenshot.
- The sibling ports (`../vana-client-enemybar2`, `../vana-client-pop`, `../vana-client-randommount`,
  `../vana-client-ahbuddy`) share this layout: keep the Makefile, `tools/` and `test/run.lua` in step.
- The client logs to `vana-client.log` in its data folder (Lua errors included).
