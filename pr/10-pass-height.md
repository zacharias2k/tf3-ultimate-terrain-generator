# Passes: Pass height - higher, narrower, steeper passes

**Branch:** `submit/pass-height` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
The passes were broad, low valleys at railway grade (2.5-6 %), which takes the challenge out of crossing the range.

## What changes
- The pass floor may climb up to 20 % and follows the ground; the range keeps more height on the axis and the notch is narrower (Mountain Range with Passes); the pass sides rise steeper.
- Tighter bends (~700 m) on top of the broad ones; where the floor lies above the ground it is filled to the floor only (no berm).
- `shapes`: `setup()` now receives the tune table.

## Slider
**Pass height** (Passes; Mountain Range with Passes and Alpine)

## Compatibility
Pass height 0 %: bit-identical. **Design note:** this moves away from the railway-grade passes of DESIGN 3; if you want that as the default, set the slider's default to 0 % (opt-in).

## Cost
none measurable

## Before / after
![pass-height](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/pass-height.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Passes: higher, narrower and steeper with Pass height.
