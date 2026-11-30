# Scree cones below the rock walls

**Branch:** `submit/talus` &nbsp; **Base:** `submit/rock-walls` &nbsp; **Depends on:** #14

## Why
Below every rock wall lies the rock that fell from it.

## What changes
- detail.upsample records the wall faces on a 16 m grid; `detail.talus` piles cones at the angle of repose (~33 degrees) from each wall's foot (half the wall height), added where they lie above the ground, only on ground gentler than the cone, at most 25 m thick. Only raises: no puddles.

## Slider
**Scree** (Rock and erosion; needs Rock walls)

## Compatibility
Scree 0 %: equal to #14 within 1e-13 m (the wall height is computed in two steps).

## Cost
+8.2 s (~1.7 s less with #18) (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![talus](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/talus.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Scree cones below the rock walls (Scree).
