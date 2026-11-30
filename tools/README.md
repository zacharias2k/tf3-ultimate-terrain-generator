# tools/ - offline runner for the UTG terrain core

`utg_run.py` runs the Lua core in `mod/content/scripts/ultimate_terrain_generator/core/` outside the game
(same code as the Studio window, Lua 5.2 via `lupa`). Not part of the mod; the game never loads this folder.

Setup (once):

    pip install lupa numpy pillow

Run:

    python tools/utg_run.py tools/cases/alpine_ref.json
    python tools/utg_run.py tools/cases/alpine_ref.json --size 8000 --name quick
    python tools/utg_run.py tools/cases/alpine_ref.json --set tune.gullies=0 --name no_gullies

Output in `tools/out/` (ignored by git):

- `<name>_shade.png` hillshade with height tint (water, lowland, upland, rock, snow above 330 m)
- `<name>_height.png` 16-bit heightmap, full 4 m resolution; metres = value / 16 - 1000
- `<name>_report.txt` the Report tab text, stage timings, height range
- `<name>.json` the settings used

Case files: `sizeX`, `sizeY` (metres) and `settings` as `pipeline.run` takes them
(see the header of `core/pipeline.lua`): mapType, relief 1-5, water 1-3, ships 0-2, side 0-5, seed, tune.
Slider values are multipliers: 100 % in the Studio = 1.0 here.

Timing (cloud VM, 1 core): 24 km Alpine map about 45 s, 6 km about 8 s.
