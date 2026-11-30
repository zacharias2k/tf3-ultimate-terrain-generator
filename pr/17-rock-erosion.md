# Rock erosion: water and rockfall on steep rock

**Branch:** `submit/rock-erosion` &nbsp; **Base:** `submit/strata` &nbsp; **Depends on:** #16

## Why
Steep rock is cut by couloirs and cleared by rockfall; without it the walls look freshly built.

## What changes
- New module `rockerosion.lua`: on the 4 m map where the rock beds are strong (512 m tiles with a 64 m margin, 8 m cells), gathering water cuts soft rock and joints, rockfall clears the steepest faces, hard rock resists; each tile is pit-filled (priority flood), so no puddles.

## Slider
**Rock erosion** (Rock and erosion, next to Erosion; needs Rock beds)

## Compatibility
Rock erosion 0 %: bit-identical.

## Cost
+18 s (about 7 s less with #18) (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![rock-erosion](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/rock-erosion.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Couloirs and rockfall on steep rock (Rock erosion).
