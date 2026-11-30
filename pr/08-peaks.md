# Sharper peaks

**Branch:** `submit/peaks` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
The landform smoothing rounds every summit and crest.

## What changes
- landform step 9: on the high ground (above the 80 % height percentile, full from 97 %) whatever stands above a ~0.5 km blur is raised further. Only convex ground is raised: no puddles.

## Slider
**Sharp peaks** (Landscape, all map types)

## Compatibility
Sharp peaks 0 %: bit-identical.

## Cost
+0.5 s (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![peaks](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/peaks.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Sharper summits and crests (Sharp peaks).
