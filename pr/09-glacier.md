# Ice-age glaciers: U-shaped troughs, cirques and sharp ridges

**Branch:** `submit/glacier` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
Alpine valleys are glacial troughs, not river V-valleys.

## What changes
- New module `glacier.lua` (landform step 3d, `preset.glacier`): snow gathers above an ice-age snow line (85 % height percentile) and the ice flows down the drainage tree; where the flux is large enough the valley becomes a trough: a smooth floor at the channel's height and, within the ice depth (~110 m x sqrt of the area), the V profile remapped to a U.
- Cirques and sharp ridges between troughs follow by themselves. Only lowers, never below the channel: no puddles. Trough floors keep some surface detail; pass floors stay smooth.

## Slider
**Glaciers** (Rock and erosion; Mountain Range with Passes)

## Compatibility
Glaciers 0 %: bit-identical.

## Cost
+1.8 s (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![glacier](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/glacier.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Mountain Range with Passes: ice-age glacier troughs, cirques and ridges (Glaciers).
