# tools: offline runner and inspection tools for the terrain core

**Branch:** `submit/tools` &nbsp; **Base:** `main`

## Why
Iterating on terrain in game is slow. These tools run the same core outside the game.

## What changes
- `utg_run.py`: runs `pipeline.run` with lupa (LuaJIT by default, ~7x faster; `--lua52` for the game's runtime), writes a hillshade, a 16-bit heightmap, the report and full-resolution crops; `tools/cases` holds reference cases (`passes_default` verified identical to the game).
- `utg_iter.py`: pipeline once, then only the detail stage in a window, variants side by side.
- `compare.py`, `geo_view.py`, `detail_metrics.py`, `gully_metrics.py`.

## Slider
none

## Compatibility
Nothing in `mod/` changes.

## Cost
none

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).
