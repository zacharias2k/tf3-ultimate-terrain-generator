# Studio: 100 ms of terrain work per frame instead of 25 ms

**Branch:** `submit/frame-budget` &nbsp; **Base:** `main`

## Why
Each frame the game also draws the editor scene (10-15 ms). With 25 ms of work per frame about a third of the generate time went to drawing.

## What changes
- `FRAME_BUDGET` 0.025 -> 0.1 s: about a tenth goes to drawing; the editor still runs at 8-10 fps while generating.

## Slider
none

## Compatibility
No terrain change.

## Cost
generate ~25 % faster in game

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- **Studio:** generating is about a quarter faster (more work per frame).
