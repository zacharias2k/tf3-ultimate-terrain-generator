# Studio: build the debug row only when it is shown

**Branch:** `submit/fix-debug-row-warnings` &nbsp; **Base:** `main`

## Why
With Debug tools off, the debug row was still built on every render and dropped; the UI logs every unattached element, several lines per frame while generating, which floods `stdout.txt`.

## What changes
- The row's label and buttons are only created when Debug tools are on.

## Slider
none

## Compatibility
No terrain change.

## Cost
none (less logging)

## Tested
Offline with the repository's terrain core under LuaJIT (heightmaps compared bit for bit) and timed under Lua 5.2, the game's runtime; Mountain Range with Passes, Alpine and Great River Valley; reference map 24.6 km (`passes_default`, verified identical to the game). Checked in game as part of the combined build (all effects together).

## Suggested CHANGELOG line
- Fixed: `stdout.txt` filled with UI warnings while generating with Debug tools off.
