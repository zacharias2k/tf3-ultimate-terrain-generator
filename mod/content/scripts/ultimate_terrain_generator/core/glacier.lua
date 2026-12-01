--[[
glacier.lua - ice-age glaciers (pure Lua 5.2): landform.lua step 3d, Mountain Range with Passes (preset.glacier).

M.carve(H, g, sea, water, channel, order, recv, strength, ctx) lowers the coarse heights H in place (never raises) and
returns ice: per node 0..1, how much a glacier shaped it (landform.lua keeps some surface detail on trough floors).
order / recv: the drainage (hydrology.flood); channel: channel nodes (landform step 1a); strength: preset x slider.
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"

local M = {}

local sqrt, floor, min, max = math.sqrt, math.floor, math.min, math.max
local smoothstep = grid.smoothstep

M.ELA = 0.85    -- ice-age snow line: height percentile of the land (3d) at the weakest ice age ...
M.ELA_DROP = 0.2 -- ... lowered by this per unit of Glaciers (100 %: 0.65, 200 %: 0.45). Glaciers v2 (owner 2026-12-01):
                 -- the slider is the strength of the ice age; a high snow line gave ice only on the summits, and on
                 -- maps up to about 10 km no glacier at all
M.ELA_LOW = 0.1  -- ... and from 100 % on down to this at 500 % (owner 2026-12-01: slider up to 500 %)
function M.elaShare(strength)
	local s = strength or 1
	if s <= 1 then return M.ELA - M.ELA_DROP * s end
	return max(M.ELA_LOW, M.ELA - M.ELA_DROP - (M.ELA - M.ELA_DROP - M.ELA_LOW) * (s - 1) / 4)
end
M.MELT = 5    -- melting below the snow line: cells of area lost per node at sea level (tongue length)
M.FLOOR = 380  -- metres: trough floor half-width for 1 km^2 of net accumulation area (times sqrt)
M.MAX = 900    -- metres: widest floor half-width
M.WALL = 1.0   -- trough wall slope at the outer edge of the wall zone (45 degrees)
M.FLOOR_WIDE = 650 -- (wide) floor half-width for 1 km^2 (v1: FLOOR; too narrow on the finished land, owner 2026-12-01) ...
M.MAX_WIDE = 1200  -- ... at most
M.FLOW_SMOOTH = 25 -- (wide) passes smoothing the floor along the flow
M.MIN_FALL = 0.03 -- (wide) trough floors fall at least this down the valley
M.SHOULDER = 1.6 -- (wide) the walls rise up to this x the ice depth above the floor
M.MIN_WALL = 200 -- metres: narrowest wall zone
M.DEPTH = 110  -- metres: ice depth above the trough floor for 1 km^2 net accumulation area (times sqrt)
M.DMAX = 220   -- metres: deepest ice
M.REACH = 4    -- the ice reaches this many depths sideways beyond the floor
M.U = 2.5      -- U shape within the ice: height share u becomes u^U
M.FLOOR_ROUGH = 0.5 -- surface detail on trough floors (share of the hill country's)
M.RELAX = 4    -- smoothing passes of the trough floor and wall position
M.MIN = 0.6e6 -- m^2: net accumulation area a channel needs to count as a glacier

function M.carve(H, g, sea, water, channel, order, recv, glacier, ctx, small, wide)
	local w, h, cell = g.w, g.h, g.cell
	local n = w * h
	local hmin, hmax = math.huge, -math.huge
	for k = 1, n do
		if not sea[k] and not water[k] then hmin, hmax = min(hmin, H[k]), max(hmax, H[k]) end
	end
	-- the snow line as a height percentile of the land (not a share of the span: a raised foreland would pull it down
	-- and fill the foreland valleys with ice)
	local ela = grid.percentile(H, w, h, M.elaShare(glacier), function(k) return not sea[k] and not water[k] end)
	local range = max(hmax - ela, 1)
	local Q, area = {}, cell * cell
	for k = 1, n do Q[k] = 0 end
	for idx = #order, 1, -1 do -- sources first: each node passes its ice to its receiver
		local c = order[idx]
		if not sea[c] then
			-- net accumulation: up to one cell of area per node near the top, melting below the snow line
			-- gain above the snow line (full from a quarter of the way to the top), loss below it growing with the depth
			-- under the snow line: MELT cells of area per node at sea level
			local q = Q[c] + area * (H[c] > ela and min(1, 4 * (H[c] - ela) / range) or M.MELT * (H[c] - ela) / ela)
			Q[c] = max(0, q)
			local r = recv[c]
			if r > 0 and Q[c] > 0 then Q[r] = Q[r] + Q[c] end
		end
	end
	-- only real glaciers: channel nodes with at least MIN of net accumulation area upstream
	local seeds = { n = 0, x = {}, y = {}, node = {}, z = {}, half = {}, L = {}, D = {} }
	for k = 1, n do
		-- (river nodes too: a trough floor lies at the river, else the river cut a gorge into it later)
		if channel[k] and Q[k] >= M.MIN then
			local id = seeds.n + 1
			local half = min(wide and M.MAX_WIDE or M.MAX, (wide and M.FLOOR_WIDE or M.FLOOR) * sqrt(Q[k] / 1e6)) * min(1, glacier) -- (v2: above 100 % only the snow line sinks; both together doubled the effect)
			seeds.n, seeds.node[id], seeds.z[id], seeds.half[id] = id, k, H[k], half
			seeds.x[id], seeds.y[id] = ((k - 1) % w) * cell, floor((k - 1) / w) * cell
			seeds.L[id] = max(M.MIN_WALL, 1.5 * half) -- wall zone
			seeds.D[id] = min(M.DMAX, M.DEPTH * sqrt(Q[k] / 1e6)) * min(1, glacier)
		end
	end
	-- (wide, v2: the trough floor falls down the valley at least MIN_FALL: on the filled surface it took over the
	--  level of every filled pit and came out as flat plates - owner 2026-12-01. From the outlets up (order: outlets
	--  first) each floor point lies at least MIN_FALL x distance above the one it drains to)
	if wide and seeds.n > 0 then
		local sid = {}
		for id = 1, seeds.n do sid[seeds.node[id]] = id end
		-- the floor follows the valley's general fall, not every step of the old floor: the floor heights are smoothed
		-- along the ice's flow (each with the one below and the ones above it, FLOW_SMOOTH passes; owner 2026-12-01)
		local down, ups = {}, {}
		for id = 1, seeds.n do
			local r = recv[seeds.node[id]]
			local b = r and r > 0 and sid[r]
			if b then down[id] = b; ups[b] = ups[b] or {}; ups[b][#ups[b] + 1] = id end
		end
		for _ = 1, M.FLOW_SMOOTH do
			local nz = {}
			for id = 1, seeds.n do
				local sum, c = seeds.z[id], 1
				if down[id] then sum = sum + seeds.z[down[id]]; c = c + 1 end
				if ups[id] then for _, u in ipairs(ups[id]) do sum = sum + seeds.z[u]; c = c + 1 end end
				nz[id] = sum / c
			end
			seeds.z = nz
		end
		for idx = 1, #order do
			local c = order[idx]
			local a = sid[c]
			local r = recv[c]
			local b = r and r > 0 and sid[r]
			if a and b then
				local dx = ((c - 1) % w - (r - 1) % w) * cell
				local dy = (floor((c - 1) / w) - floor((r - 1) / w)) * cell
				local z = seeds.z[b] + M.MIN_FALL * math.sqrt(dx * dx + dy * dy)
				if z > seeds.z[a] then seeds.z[a] = z end
			end
		end
	end
	local ice = {}
	for k = 1, n do ice[k] = 0 end
	if seeds.n > 0 then
		-- the trough surface: a floor that runs smoothly between the glacier points (their heights held fixed while
		-- the rest is relaxed: no steps where the nearest point changes, no hollows) and walls rising from the floor's
		-- edge (the distance beyond it relaxed too). Taking each node's nearest point as it is drew steps and cliffs.
		seeds.off = seeds.half
		local best, cost = grid.nearestSeed(w, h, cell, seeds, nil, ctx)
		local Fz, Cw, Lw, Dw, fixed = {}, {}, {}, {}, {}
		for k = 1, n do
			local sId = best[k]
			Fz[k] = sId > 0 and seeds.z[sId] or H[k]
			Cw[k] = sId > 0 and max(0, cost[k]) or 1e6
			Lw[k] = sId > 0 and seeds.L[sId] or M.MIN_WALL
			Dw[k] = sId > 0 and seeds.D[sId] or 0
		end
		for id = 1, seeds.n do fixed[seeds.node[id]] = true end
		local function isFixed(k) return fixed[k] end
		for _ = 1, M.RELAX do
			grid.blur(Fz, w, h, 2, isFixed, ctx)
			grid.blur(Cw, w, h, 2, nil, ctx)
			grid.blur(Lw, w, h, 2, nil, ctx)
			grid.blur(Dw, w, h, 2, nil, ctx)
		end
		local T = {}
		-- the ice filled the valley up to D (DEPTH x sqrt(Q), relaxed like the floor) above the floor. Within
		-- the ice the valley's V becomes a U: a height u (share of D) is remapped to u^U, so the floor
		-- widens and flattens and the walls steepen up to the ice line (the trough shoulder), where they meet the
		-- untouched hillside above. The old trough profile dished out whole slopes instead (owner, 2026-11-30)
		local pU = M.U
		for k = 1, n do
			local D = Dw[k]
			local u = D > 1 and (H[k] - Fz[k]) / D or 2
			-- only inside the ice's reach: within REACH x D of the floor's edge (fading out over the last quarter);
			-- the nearest glacier is found for every node of the map, also far beyond any ice
			local reach = 1 - smoothstep(0.75, 1, Cw[k] / max(1, M.REACH * D))
			T[k] = (u > 0 and u < 1 and reach > 0) and H[k] + reach * (Fz[k] + D * u ^ pU - H[k]) or H[k]
			if wide and D > 1 and reach > 0 then
				-- (v2, wide = true: the ice also widens the valley - a flat floor out to the floor's edge, walls rising at
				-- WALL from there, up to the shoulder SHOULDER x D above the floor. The u-remap alone only reshaped the
				-- land within the ice's height, so troughs came out deep but narrow; owner 2026-12-01)
				local tw = Fz[k] + M.WALL * max(0, Cw[k])
				local wsh = 1 - smoothstep(0.7 * M.SHOULDER * D, M.SHOULDER * D, H[k] - Fz[k])
				if tw < T[k] and wsh > 0 then T[k] = T[k] + reach * wsh * (tw - T[k]) end
			end
		end
		for k = 1, n do
			if not sea[k] and not water[k] and T[k] < H[k] - 0.01 then
				-- polished smooth on the floor only; the walls keep their rough rock
				local u = (H[k] - Fz[k]) / Dw[k]
				ice[k] = 1 - smoothstep(0.15, 0.45, u)
				H[k] = T[k]
			end
		end
	end
	return ice
end

return M
