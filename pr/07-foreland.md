# Mountain Range with Passes: foreland rises towards the range

**Branch:** `submit/foreland` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
Right up to the range the land stayed as low as the coast, so the mountains rose from a flat plain.

## What changes
- landform step 2c: the land between the rivers rises with the distance to low ground towards the range (`preset.foreland`); rivers stay low and cut valleys into it.
- The raised land keeps surface detail (a glassy smooth ramp showed the game's rock texture tiling).

## Slider
**Foreland rise** (Landscape, default 100 %, max 300 %; Mountain Range with Passes only)

## Compatibility
Foreland rise 0 %: heightmap bit-identical to before.

## Cost
+2.7 s (24.6 km map, game runtime Lua 5.2; base ~28 s)

## Before / after
![foreland](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/foreland.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Mountain Range with Passes: the foothills climb steadily towards the range (Foreland rise).
