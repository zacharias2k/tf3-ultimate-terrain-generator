# Passes: Number of passes (1 to 5)

**Branch:** `submit/pass-count` &nbsp; **Base:** `submit/base` &nbsp; **Depends on:** #1

## Why
Two passes are fixed; larger maps or harder maps want more or fewer.

## What changes
- Mountain Range with Passes and Alpine: another count spreads the passes evenly over the width, each jittered by its own random stream; the two original draws are always taken, so with 2 passes the map is unchanged.
- Studio: TUNE entries with `count = N` show whole steps as a count.

## Slider
**Number of passes** (Passes; shown as 1-5, default 2)

## Compatibility
2 passes: bit-identical.

## Cost
none

## Before / after
![pass-count](https://raw.githubusercontent.com/zacharias2k/tf3-ultimate-terrain-generator/pr-docs/pr/media/pass-count.png)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Number of passes is a setting (1 to 5).
