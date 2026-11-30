# Geology: rock hardness bands, core and inclusions

**Branch:** `submit/geology` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
Without rock types every slope weathers the same; hard and soft rock are what makes walls, ledges and wide soft valleys.

## What changes
- New module `geology.lua`: a hardness field on the coarse grid (map types with `preset.geology`): bands parallel to the main crest, a core of its own, variation within a unit, regionally neutral; plutons and hard lenses; soft pockets at the pass cols.
- landform: hard rock keeps steeper channels, hillsides, slope limits and taller hills; soft rock is cleared into wider valleys; hard rock is rough.

## Slider
**Rock layers** (Rock and erosion; Mountain Range with Passes)

## Compatibility
Rock layers 0 %: bit-identical. Only on map types that opt in (other types got puddles from the steeper hard rock).

## Cost
+3.6 s (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![geology](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/geology.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Mountain Range with Passes: bands of hard and soft rock shape the slopes (Rock layers).
