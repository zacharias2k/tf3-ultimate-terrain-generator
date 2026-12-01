--[[
glacier.lua - ice-age glacier troughs (pure Lua 5.2), called by cirques.lua on its drainage grid.

M.carve(H, g, sea, water, channel, order, recv, strength, ctx) lowers H in place (never raises). Snow gathers above the
ice-age snow line and melts below it; the ice flows down the drainage (order / recv, outlets first). Where enough ice
flows, the valley becomes a trough: a flat floor following the valley's fall, U-shaped walls up to the shoulder.
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"

local M = {}

local sqrt, floor, min, max = math.sqrt, math.floor, math.min, math.max
local smoothstep = grid.smoothstep

M.ELA = 0.85      -- ice-age snow line: height percentile of the land without ice ...
M.ELA_DROP = 0.2  -- ... lowered by this per unit of strength (the slider is the strength of the ice age)
M.MELT = 5        -- melting below the snow line: cells of area lost per node at sea level (tongue length)
M.FLOOR = 650     -- metres: floor half-width for 1 km^2 of net accumulation area (times sqrt) ...
M.MAX = 1200      -- ... at most
M.DEPTH = 110     -- metres: ice depth above the floor for 1 km^2 (times sqrt) ...
M.DMAX = 220      -- ... at most
M.WALL = 1.0      -- wall slope from the floor's edge ...
M.SHOULDER = 1.6  -- ... up to this x the ice depth above the floor
M.REACH = 4       -- the ice reaches this many depths sideways beyond the floor
M.U = 2.5         -- U shape within the ice: height share u becomes u^U
M.RELAX = 4       -- smoothing passes of the floor and wall position
M.FLOW_SMOOTH = 25 -- passes smoothing the floor along the flow (it follows the valley's general fall) ...
M.MIN_FALL = 0.03 -- ... and it falls at least this down the valley (no flat plates over filled pits)
M.MIN = 0.6e6     -- m^2: net accumulation area a channel needs to count as a glacier

function M.elaShare(strength) return M.ELA - M.ELA_DROP * (strength or 1) end

function M.carve(H, g, sea, water, channel, order, recv, glacier, ctx)
	local w, h, cell = g.w, g.h, g.cell
	local n = w * h
	local function land(k) return not sea[k] and not water[k] end
	local hmax = -math.huge
	for k = 1, n do if land(k) then hmax = max(hmax, H[k]) end end
	local ela = grid.percentile(H, w, h, M.elaShare(glacier), land)
	local range = max(hmax - ela, 1)
	-- net accumulation area down the drainage: gain above the snow line (full from a quarter of the way to the top),
	-- loss below it growing with the depth under the snow line
	local Q, area = {}, cell * cell
	for k = 1, n do Q[k] = 0 end
	for idx = #order, 1, -1 do
		local c = order[idx]
		if not sea[c] then
			Q[c] = max(0, Q[c] + area * (H[c] > ela and min(1, 4 * (H[c] - ela) / range) or M.MELT * (H[c] - ela) / ela))
			local r = recv[c]
			if r > 0 and Q[c] > 0 then Q[r] = Q[r] + Q[c] end
		end
	end
	local seeds = { n = 0, x = {}, y = {}, node = {}, z = {}, off = {}, D = {} }
	local sid = {}
	for k = 1, n do
		if channel[k] and Q[k] >= M.MIN then
			local id = seeds.n + 1
			seeds.n, seeds.node[id], seeds.z[id], sid[k] = id, k, H[k], id
			seeds.x[id], seeds.y[id] = ((k - 1) % w) * cell, floor((k - 1) / w) * cell
			seeds.off[id] = min(M.MAX, M.FLOOR * sqrt(Q[k] / 1e6)) * glacier -- (floor half-width)
			seeds.D[id] = min(M.DMAX, M.DEPTH * sqrt(Q[k] / 1e6)) * glacier
		end
	end
	if seeds.n == 0 then return end
	-- the floor: smoothed along the flow, then falling at least MIN_FALL from the outlets up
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
		local a, r = sid[c], recv[c]
		local b = r and r > 0 and sid[r]
		if a and b then
			local dx, dy = ((c - 1) % w - (r - 1) % w) * cell, (floor((c - 1) / w) - floor((r - 1) / w)) * cell
			local z = seeds.z[b] + M.MIN_FALL * sqrt(dx * dx + dy * dy)
			if z > seeds.z[a] then seeds.z[a] = z end
		end
	end
	-- floor height, distance beyond the floor's edge and ice depth from the nearest glacier point, relaxed (the points'
	-- floor heights held), so there are no steps where the nearest point changes
	local best, cost = grid.nearestSeed(w, h, cell, seeds, nil, ctx)
	local Fz, Cw, Dw, fixed = {}, {}, {}, {}
	for k = 1, n do
		local s = best[k]
		Fz[k] = s > 0 and seeds.z[s] or H[k]
		Cw[k] = s > 0 and max(0, cost[k]) or 1e6
		Dw[k] = s > 0 and seeds.D[s] or 0
	end
	for id = 1, seeds.n do fixed[seeds.node[id]] = true end
	local function isFixed(k) return fixed[k] end
	for _ = 1, M.RELAX do
		grid.blur(Fz, w, h, 2, isFixed, ctx)
		grid.blur(Cw, w, h, 2, nil, ctx)
		grid.blur(Dw, w, h, 2, nil, ctx)
	end
	-- within the ice (height share u of the depth D) the V becomes a U (u^U); and the ice widens the valley: a flat
	-- floor out to its edge, walls rising at WALL from there up to the shoulder
	for k = 1, n do
		local D = Dw[k]
		local u = D > 1 and (H[k] - Fz[k]) / D or 2
		local reach = 1 - smoothstep(0.75, 1, Cw[k] / max(1, M.REACH * D))
		local T = (u > 0 and u < 1 and reach > 0) and H[k] + reach * (Fz[k] + D * u ^ M.U - H[k]) or H[k]
		if D > 1 and reach > 0 then
			local tw = Fz[k] + M.WALL * max(0, Cw[k])
			local wsh = 1 - smoothstep(0.7 * M.SHOULDER * D, M.SHOULDER * D, H[k] - Fz[k])
			if tw < T and wsh > 0 then T = T + reach * wsh * (tw - T) end
		end
		if land(k) and T < H[k] - 0.01 then H[k] = T end
	end
end

return M
