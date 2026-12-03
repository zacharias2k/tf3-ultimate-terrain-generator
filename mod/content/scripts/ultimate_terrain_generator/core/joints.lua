--[[
joints.lua - rock walls break along vertical joints (pure Lua 5.2)
WHY (owner 2026-12-01)
  Layered rock is cut by near-vertical cracks (joints) in two sets that keep their direction over kilometres. A wall
  does not retreat as a smooth face: blocks fall out along the joints, so the wall edge zigzags, chimneys and gullies
  open where the joints run and towers stand between them. The runnels and the rock erosion alone give walls that
  follow the height contours too evenly.
HOW (basic version, coarse on purpose: 45 m joints only roughened the wall faces; owner 2026-12-01)
  Two joint sets per map, at a random direction and about 70 - 110 degrees apart. Within a set the joints are parallel
  lines SPACING metres apart, each shifted at random, wavy and broken into pieces (not every joint shows everywhere).
  Along a joint the rock is cut down towards the lower ground REACH metres further along the crack (at most CAP of that
  drop, at most DEPTH metres): where a joint crosses a wall the cut eats back from the wall foot into its top, so the
  wall edge zigzags and towers stand between the cuts. Gentle ground has no drop along the joint and keeps its shape.
  Each joint has its own width and depth (most are shallow notches, few deep cuts); the cross-section is a V, and a
  cut widens upwards like a funnel (v2's equal, straight-sided slots looked milled; owner 2026-12-01).
  A cut needs a wall on its way down along the joint (a step of 30 m at 42 - 54 degrees): on an even slope it would
  only cut a long scar.
  Runs before the rock erosion, so water, rockfall and scree work on the cuts. Computed on an 8 m grid.
USE (pipeline, before rockerosion.run)
  joints.run(H, Wf, Hf, mask, g, strength, seed, ctx)   -- strength 0: returns at once, heights untouched
]]
local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"

local M = {}
local floor, sqrt, max, min, abs, cos, sin, pi = math.floor, math.sqrt, math.max, math.min, math.abs, math.cos, math.sin, math.pi
local smoothstep = grid.smoothstep

M.SPACING = 180     -- metres between the joints of a set (each shifted by up to +-JITTER of that)
M.JITTER = 0.35
M.HALF_W = 25       -- metres: half-width of a cut (about 50 m across)
M.DEPTH = 70        -- metres at 100 %: the most a cut takes ...
M.REACH = 90        -- ... and how far along the joint it looks for lower ground (the cut eats back this far)
M.MAX_CUT = 40      -- metres: never deeper, whatever the strength (a joint notch, not a canyon)
M.CAP = 0.7         -- a cut takes at most this share of the drop to that lower ground
M.DROP0 = 25        -- metres of drop within REACH where cuts start ...
M.DROP1 = 60        -- ... and are full (gentle ground has no drop and keeps its shape)
M.WIDTH = { 0.4, 1.5 } -- each joint's width, times HALF_W
M.DEPTH_MIN = 0.15  -- each joint's depth: DEPTH_MIN .. 1 (squared: most stay shallow)
M.FUNNEL = 0.35     -- width at the wall foot (share of the full width) ...
M.FUNNEL_H = 150    -- ... full width this many metres of drop higher up
M.WALL_STEP = 30    -- metres: the way down along a joint is checked in steps of this ...
M.WALL_G = { 0.9, 1.4 } -- ... and a step this steep (42 .. 54 degrees) makes it a wall (cuts from none to full)
M.WAVE = 15         -- metres: the joints wander sideways this much ...
M.WAVE_WL = 400     -- ... over this wavelength
M.GAP_WL = 500      -- metres: a joint shows in pieces about this long ...
M.GAP = -0.1        -- ... where a noise along it is above this (about 60 % of its length)

function M.run(H, Wf, Hf, mask, g, strength, seed, ctx, debris)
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
		local wid, dep = {}, {}
		for k = 0, 1023 do
			shift[k] = (rng:next() * 2 - 1) * M.JITTER
			wid[k] = M.WIDTH[1] + (M.WIDTH[2] - M.WIDTH[1]) * rng:next() -- each joint its own width ...
			dep[k] = M.DEPTH_MIN + (1 - M.DEPTH_MIN) * rng:next() ^ 2 -- ... and depth: many shallow notches, few deep cuts
		end
		sets[n] = { c = cos(a), s = sin(a), shift = shift, wid = wid, dep = dep,
			wave = noise.perlin(noise.derive(seed, "joints wave " .. n)),
			gap = noise.perlin(noise.derive(seed, "joints gap " .. n)) }
	end
	local S, HW = M.SPACING, M.HALF_W
	-- notch depth of one set at (x, y): 0 .. 1
	-- cut of one set at (x, y), 0 .. 1; fw widens the cut (the funnel: narrow at the wall foot, wide higher up)
	local function notch(st, x, y, fw)
		local u = x * st.c + y * st.s + M.WAVE * st.wave(x / M.WAVE_WL, y / M.WAVE_WL) * 2
		local v = -x * st.s + y * st.c
		local best = 0
		local i0 = floor(u / S)
		for i = i0 - 1, i0 + 1 do
			local ii = i % 1024
			local hw = HW * st.wid[ii] * fw
			local d = abs(u - (i + 0.5 + st.shift[ii]) * S)
			if d < hw then
				-- V-shaped cross-section, broken into pieces by a noise along the joint (its own per joint)
				local q = (1 - d / hw) * st.dep[ii] * smoothstep(M.GAP, M.GAP + 0.2, st.gap(v / M.GAP_WL, i * 7.31))
				if q > best then best = q end
			end
		end
		return best
	end
	local D = min(M.DEPTH * strength, M.MAX_CUT)
	local R = M.REACH
	local function hAt(x, y) -- bilinear on the 4 m heights (unchanged: changes go to dH)
		local fx, fy = x / 4, y / 4
		local ix, iy = floor(fx), floor(fy)
		if ix < 0 or iy < 0 or ix > Wf - 2 or iy > Hf - 2 then return nil end
		local tx, ty = fx - ix, fy - iy
		local k = iy * Wf + ix + 1
		return (H[k] * (1 - tx) + H[k + 1] * tx) * (1 - ty) + (H[k + Wf] * (1 - tx) + H[k + Wf + 1] * tx) * ty
	end
	-- (the cuts are 10 - 75 m across: computed on every second node, an 8 m grid, and spread to the 4 m nodes
	--  bilinearly)
	local w8, h8 = floor((Wf - 1) / 2) + 1, floor((Hf - 1) / 2) + 1
	local C8 = {}
	local rows = h8 - 2
	for j8 = 1, h8 - 2 do
		local y = j8 * 8
		for i8 = 1, w8 - 2 do
			local x = i8 * 8
			local m = coarse(mask, x, y)
			if m > 0.3 then
				local k = 2 * j8 * Wf + 2 * i8 + 1
				local cut = 0
				for n = 1, 2 do
					local st = sets[n]
					-- lower ground along the joint, either way: the cut follows the crack, from the wall foot back
					-- into the top of the wall; a joint along the contour finds no drop and cuts nothing
					local tx, ty = -st.s * R, st.c * R
					local ha, hb = hAt(x + tx, y + ty), hAt(x - tx, y - ty)
					local sg = 1
					if (hb or H[k]) < (ha or H[k]) then sg = -1 end
					local low = min(ha or H[k], hb or H[k])
					local drop = H[k] - low
					-- only where the way down along the joint crosses a wall: the steepest WALL_STEP metres of it must
					-- reach WALL_G (a joint down an even slope cut a long scar into it; owner 2026-12-01)
					local wall = 0
					if drop > M.DROP0 then
						local hp, n = H[k], floor(R / M.WALL_STEP)
						for q = 1, n do
							local hq = hAt(x + sg * tx * q / n, y + sg * ty * q / n) or hp
							local gq = (hp - hq) / M.WALL_STEP
							if gq > wall then wall = gq end
							hp = hq
						end
						wall = smoothstep(M.WALL_G[1], M.WALL_G[2], wall)
					end
					if wall > 0 then
						-- the funnel: the drop grows with the height above the wall foot
						local fw = M.FUNNEL + (1 - M.FUNNEL) * smoothstep(M.DROP0, M.FUNNEL_H, drop)
						local q = notch(st, x, y, fw)
						if q > 0 then
							local c = q * wall * smoothstep(M.DROP0, M.DROP1, drop) * min(D, M.CAP * drop)
							if c > cut then cut = c end
						end
					end
				end
				if cut > 0 then C8[j8 * w8 + i8 + 1] = cut * smoothstep(0.3, 0.8, m) end
			end
		end
		if ctx and ctx.progress and (j8 - 1) % 128 == 0 then ctx.progress((j8 - 1) / rows) end
	end
	for j = 0, Hf - 1 do
		local jy = min(h8 - 2, floor(j / 2))
		local ty = j / 2 - jy
		for i = 0, Wf - 1 do
			local ix = min(w8 - 2, floor(i / 2))
			local kc = jy * w8 + ix + 1
			if C8[kc] or C8[kc + 1] or C8[kc + w8] or C8[kc + w8 + 1] then
				local tx = i / 2 - ix
				local c = ((C8[kc] or 0) * (1 - tx) + (C8[kc + 1] or 0) * tx) * (1 - ty)
					+ ((C8[kc + w8] or 0) * (1 - tx) + (C8[kc + w8 + 1] or 0) * tx) * ty
				local k = j * Wf + i + 1
				H[k] = H[k] - c
				if debris then debris[k] = (debris[k] or 0) + c end
			end
		end
	end
end

return M
