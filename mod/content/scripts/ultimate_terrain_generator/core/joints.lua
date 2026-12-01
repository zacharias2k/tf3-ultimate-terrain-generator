--[[
joints.lua - rock walls break along vertical joints (pure Lua 5.2)
WHY (owner 2026-12-01)
  Layered rock is cut by near-vertical cracks (joints) in two sets that keep their direction over kilometres. A wall
  does not retreat as a smooth face: blocks fall out along the joints, so the wall edge zigzags, chimneys and gullies
  open where the joints run and towers stand between them. The runnels and the rock erosion alone give walls that
  follow the height contours too evenly.
HOW (first, basic version)
  Two joint sets per map, at a random direction and about 70 - 110 degrees apart. Within a set the joints are parallel
  lines SPACING metres apart, each shifted at random, slightly wavy and broken into pieces (not every joint shows
  everywhere). On steep rock (the landform's rock mask times a slope ramp from the 4 m heights) a joint cuts a notch
  DEPTH metres deep and about 2 x HALF_W wide into the wall; the notch fades out at the top and the foot of the wall
  with the slope ramp and is never deeper than 60 % of the drop 12 m further down, and only joints that run roughly down the wall cut (one along the wall would leave a groove
  that holds water). Runs before the rock erosion, so water and rockfall follow the
  notches.
USE (pipeline, before rockerosion.run)
  joints.run(H, Wf, Hf, mask, g, strength, seed, ctx)   -- strength 0: returns at once, heights untouched
]]
local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"

local M = {}
local floor, sqrt, max, min, abs, cos, sin, pi = math.floor, math.sqrt, math.max, math.min, math.abs, math.cos, math.sin, math.pi
local smoothstep = grid.smoothstep

M.SPACING = 45      -- metres between the joints of a set (each shifted by up to +-JITTER of that)
M.JITTER = 0.35
M.HALF_W = 7        -- metres: half-width of a notch (the 4 m grid needs about 3 nodes across)
M.DEPTH = 10        -- metres at 100 %
M.WAVE = 6          -- metres: the joints wander sideways this much ...
M.WAVE_WL = 180     -- ... over this wavelength
M.GAP_WL = 250      -- metres: a joint shows in pieces about this long ...
M.GAP = -0.1        -- ... where a noise along it is above this (about 60 % of its length)
M.DOWN = 12         -- metres down the fall line, and ...
M.CAP = 0.6         -- ... the share of the drop there that a notch may take at most
M.SLOPE0 = 0.7      -- m/m: walls start here (35 degrees) ...
M.SLOPE1 = 1.2      -- ... and are fully jointed from here (50 degrees)

function M.run(H, Wf, Hf, mask, g, strength, seed, ctx)
	if not strength or strength <= 0 or not mask then return end
	local wc, hc, cellC = g.w, g.h, g.cell
	local function coarse(arr, x, y)
		local fx, fy = x / cellC, y / cellC
		local ic, jc = min(floor(fx), wc - 2), min(floor(fy), hc - 2)
		local tx, ty = min(1, fx - ic), min(1, fy - jc)
		local k = jc * wc + ic + 1
		return (arr[k] * (1 - tx) + arr[k + 1] * tx) * (1 - ty) + (arr[k + wc] * (1 - tx) + arr[k + wc + 1] * tx) * ty
	end
	local rng = noise.rng(noise.derive(seed, "joints"))
	local a1 = rng:next() * pi
	local a2 = a1 + (rng:range(70, 110)) * pi / 180
	local sets = {}
	for n, a in ipairs({ a1, a2 }) do
		local shift = {}
		for k = 0, 1023 do shift[k] = (rng:next() * 2 - 1) * M.JITTER end
		sets[n] = { c = cos(a), s = sin(a), shift = shift,
			wave = noise.perlin(noise.derive(seed, "joints wave " .. n)),
			gap = noise.perlin(noise.derive(seed, "joints gap " .. n)) }
	end
	local S, HW = M.SPACING, M.HALF_W
	-- notch depth of one set at (x, y): 0 .. 1
	local function notch(st, x, y)
		local u = x * st.c + y * st.s + M.WAVE * st.wave(x / M.WAVE_WL, y / M.WAVE_WL) * 2
		local v = -x * st.s + y * st.c
		local best = 0
		local i0 = floor(u / S)
		for i = i0 - 1, i0 + 1 do
			local d = abs(u - (i + 0.5 + st.shift[i % 1024]) * S)
			if d < HW then
				-- broken into pieces: a noise along the joint (its own per joint)
				local t = 1 - d / HW
				local q = t * t * (3 - 2 * t) * smoothstep(M.GAP, M.GAP + 0.2, st.gap(v / M.GAP_WL, i * 7.31))
				if q > best then best = q end
			end
		end
		return best
	end
	local D = M.DEPTH * strength
	local s0, s1 = M.SLOPE0, M.SLOPE1
	local dH = {}
	local rows = Hf - 4
	for j = 2, Hf - 3 do
		local y = j * 4
		local row = j * Wf + 1
		for i = 2, Wf - 3 do
			local x = i * 4
			local m = coarse(mask, x, y)
			if m > 0.3 then
				local k = row + i
				local gx = (H[k + 2] - H[k - 2]) * 0.0625
				local gy = (H[k + 2 * Wf] - H[k - 2 * Wf]) * 0.0625
				local sl = sqrt(gx * gx + gy * gy)
				if sl > s0 then
					local w = smoothstep(0.3, 0.8, m) * smoothstep(s0, s1, sl)
					-- only joints that run down the wall cut chimneys; one along the wall would leave a groove that
					-- holds water (weight by how well the joint follows the fall line)
					local q = 0
					for n = 1, 2 do
						local st = sets[n]
						local al = smoothstep(0.35, 0.75, abs(-st.s * gx + st.c * gy) / sl)
						if al > 0 then q = max(q, al * notch(st, x, y)) end
					end
					if q > 0 then
						-- never deeper than most of the drop to the ground DOWN metres down the fall line: at the foot of
						-- the wall the notch runs out instead of ending in a hollow
						local di = floor(i - gx / sl * M.DOWN / 4 + 0.5)
						local dj = floor(j - gy / sl * M.DOWN / 4 + 0.5)
						local cap = 0
						if di >= 0 and di < Wf and dj >= 0 and dj < Hf then cap = max(0, (H[k] - H[dj * Wf + di + 1]) * M.CAP) end
						dH[k] = -min(D * w * q, cap)
					end
				end
			end
		end
		if ctx and ctx.progress and (j - 2) % 256 == 0 then ctx.progress((j - 2) / rows) end
	end
	for k, d in pairs(dH) do H[k] = H[k] + d end
end

return M
