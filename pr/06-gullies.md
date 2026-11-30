# Erosion texture: less regular gullies

**Branch:** `submit/gullies` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
The gully layer read as a regular pattern: side gullies filled ridges and valley floors, every gully had the same size and depth, and seams showed along ridge and valley lines.

## What changes
- Side gullies only on the flanks of the main gullies.
- Jittered positions, depth varying along each gully, gently bent gullies.
- Three gully sizes blended by relief and drained area; the layer fades where its direction field turns (no seams).

## Slider
Erosion (existing)

## Compatibility
Maps change wherever gullies are on; Erosion 0 % unchanged.

## Cost
+5.8 s (24.6 km, Lua 5.2) (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![gullies](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/gullies.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Erosion: gullies are less regular (varied size, depth and course; no seams on ridges and valley lines).
