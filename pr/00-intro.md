# Draft: first message to the author (issue or mod.io message)

**Title:** Alpine terrain features for UTG - offered back as pull requests

Hi TangoEchoXray,

thank you for Ultimate Terrain Generator. I have been using it as the base for alpine maps in Transport Fever 3 and built a set of terrain features on top of your engine. They are yours to take if you want them: I have prepared them as small pull requests on my fork (zacharias2k/tf3-ultimate-terrain-generator), one feature per PR.

How they are built:
- Each feature has its own slider in the Terrain parameters, and **at 0 % the map is exactly as before** (heightmaps compared bit for bit against r4).
- Your code is extended, not rewritten: about 100 of your lines are touched (mostly the Studio's progress text and slider headings), the rest are new steps and modules that hook into your pipeline.
- Overview, order, before/after images and timings: https://github.com/zacharias2k/tf3-ultimate-terrain-generator/blob/pr-docs/pr/README.md.

What is in it: progress text and slider groups in the Studio, two small fixes, offline tools, less regular gullies, a rising foreland, sharper peaks, glacier troughs, higher and natural passes (a col with a valley up each side) with a pass count, and a rock chain (hard and soft rock, rock walls, scree, rock beds, rock erosion).

Three questions before I open the PRs:
1. Would you like pull requests here, or do you prefer another way? The README says this repository holds released versions.
2. The repository has no licence. May I keep publishing my fork and, later, a derived alpine version, and under which licence would you like that?
3. New sliders default to 100 %. Pass height and Pass valleys move away from railway-grade passes; I can make them opt-in (default 0 %) if that fits your design better.

Thanks again for the solid foundation - without it this would have been months of groundwork.

zacharias
