--[[
cirques.lua - the ice age on the finished rock (pure Lua 5.2): pipeline, after the rock steps, before the scree.

WHY
  Ice-age glaciers shape the high massifs, which exist only after the rock steps: so troughs and cirques are ground
  late, on the 4 m heights. Only lowers. Strength: preset glacier x Glaciers (pipeline); 0 = none.
HOW
  1. Drainage on a CELL grid (block means of the 4 m heights): pits filled (priority flood), each cell drains to its
     lowest neighbour; the snow area above the ice-age snow line (TROUGH.ELA) gathers down the drainage.
  2. Troughs (TROUGH, troughs) on that grid; the cut applied to the 4 m heights (ground smooth in 4).
  3. Cirques at high valley heads and where high valleys join (not inside troughs), sized by the snow area of their
     valley: a horseshoe, round behind and open downhill, carved in GROW_PASSES growing passes, the back wall eating
     back up the slope; ridges (convex at the cirque's scale) stay. Below each, a fading outflow trough.
  4. Grinding: everything the ice lowered is pulled toward a blurred surface (bumps off, dips filled, same depth;
     never above the ground before the ice, not on steep walls).
USE
  cirques.run(H, Wf, Hf, strength, seed, ctx)
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"
local hydrology = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/hydrology.lua"

local M = {}
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min
local bilerp, smoothstep = grid.bilerp, grid.smoothstep

-- the 4 m nodes of coarse cell c (cells of f nodes; the last of the n - 1 cells runs on to the end, N nodes)
local function span(c, n, f, N) return c * f, (c == n - 2) and N - 1 or c * f + f - 1 end

M.CELL = 32         -- metres: drainage grid (and the troughs')
M.KEEP_DETAIL = 0.08 -- share of the rock detail kept where the ice ground
M.POLISH = { 0.5, 8 } -- metres the ice lowered: from the first the detail is ground off, fully from the second
M.GRIND_R = 4       -- 4 m nodes: grinding toward a blurred surface (two box passes of this radius, ~70 m) ...
M.GRIND_SLOPE = { 0.3, 0.6 } -- ... full below the first slope (17 deg), none above the second (31 deg): only the floors,
                             -- the mountains keep their walls
M.TROUGH_SKIP = 10  -- metres: no cirque where the trough cut this much
M.HEAD_BELOW = 0.15 -- cirques sit down to this share of (top - snow line) below the snow line ...
M.MIN_HIGH = 0.35   -- ... but never below this share of the highest land
M.HEAD_AREA = 0.06e6 -- m^2 of snow area a valley has gathered where its cirque sits
M.R_K = 0.6         -- cirque radius: this x sqrt(snow area), from ...
M.R_MIN = 150       -- ... (metres)
M.R_MAX = 1100      -- ... to
M.SPACE = 1.0       -- cirques at least this x (sum of the radii) apart
M.UPHILL = 0.5      -- centre: this x the radius up the slope from the head
M.START = 0.6       -- first pass at this x the radius, growing to the full radius over ...
M.GROW_PASSES = 4   -- ... this many passes, the centre moving up the slope by ...
M.RETREAT = 0.15    -- ... this x the radius each pass
M.WOBBLE = 0.3      -- the edge wanders by this share (rounded, not round)
M.CARVE = 16        -- metres: grid the cirques are carved on
M.STEP = 22         -- metres carved per pass at the floor (x strength), less and less up the back wall
M.UP = 0.45         -- the carving fades out this many radii of height above the floor
M.FLOOR = 0.12      -- the floor falls to the opening at this slope ...
M.DISH = 0.1        -- ... and rises by this x the radius towards the walls
M.RIDGE = 0.03      -- cells more convex than this per metre of radius are not carved (ridges, spurs)
M.OUT = 1.5         -- outflow trough: this x the radius long ...
M.OUT_W = 0.35      -- ... this x the radius half-wide ...
M.OUT_D = 0.12      -- ... and this x the radius deep at the outlet (x strength), fading out
M.KEEP = 5          -- metres: nothing is carved below this (no puddles by the water)

-- the troughs (ice-age glaciers down the drainage): snow gathers above the ice-age snow line and melts below it; the
-- ice flows down the drainage (order / recv, outlets first). Where enough ice flows, the valley becomes a trough: a flat
-- floor following the valley's fall, U-shaped walls up to the shoulder. Lowers H in place (never raises).
local TR = {}
M.TROUGH = TR
TR.ELA = 0.85      -- ice-age snow line: height percentile of the land without ice ...
TR.ELA_DROP = 0.2  -- ... lowered by this per unit of strength (the slider is the strength of the ice age)
TR.MELT = 5        -- melting below the snow line: cells of area lost per node at sea level (tongue length)
TR.FLOOR = 650     -- metres: floor half-width for 1 km^2 of net accumulation area (times sqrt) ...
TR.MAX = 1200      -- ... at most
TR.DEPTH = 110     -- metres: ice depth above the floor for 1 km^2 (times sqrt) ...
TR.DMAX = 220      -- ... at most
TR.WALL = 1.0      -- wall slope from the floor's edge ...
TR.SHOULDER = 1.6  -- ... up to this x the ice depth above the floor
TR.REACH = 4       -- the ice reaches this many depths sideways beyond the floor
TR.U = 2.5         -- U shape within the ice: height share u becomes u^U
TR.RELAX = 4       -- smoothing passes of the floor and wall position
TR.FLOW_SMOOTH = 25 -- passes smoothing the floor along the flow (it follows the valley's general fall) ...
TR.MIN_FALL = 0.03 -- ... and it falls at least this down the valley (no flat plates over filled pits)
TR.MIN = 0.6e6     -- m^2: net accumulation area a channel needs to count as a glacier

local function elaShare(strength) return TR.ELA - TR.ELA_DROP * (strength or 1) end

local function troughs(H, g, sea, water, channel, order, recv, glacier, ctx)
	local w, h, cell = g.w, g.h, g.cell
	local n = w * h
	local function land(k) return not sea[k] and not water[k] end
	local hmax = -math.huge
	for k = 1, n do if land(k) then hmax = max(hmax, H[k]) end end
	local ela = grid.percentile(H, w, h, elaShare(glacier), land)
	local range = max(hmax - ela, 1)
	-- net accumulation area down the drainage: gain above the snow line (full from a quarter of the way to the top),
	-- loss below it growing with the depth under the snow line
	local Q, area = {}, cell * cell
	for k = 1, n do Q[k] = 0 end
	for idx = #order, 1, -1 do
		local c = order[idx]
		if not sea[c] then
			Q[c] = max(0, Q[c] + area * (H[c] > ela and min(1, 4 * (H[c] - ela) / range) or TR.MELT * (H[c] - ela) / ela))
			local r = recv[c]
			if r > 0 and Q[c] > 0 then Q[r] = Q[r] + Q[c] end
		end
	end
	local seeds = { n = 0, x = {}, y = {}, node = {}, z = {}, off = {}, D = {} }
	local sid = {}
	for k = 1, n do
		if channel[k] and Q[k] >= TR.MIN then
			local id = seeds.n + 1
			seeds.n, seeds.node[id], seeds.z[id], sid[k] = id, k, H[k], id
			seeds.x[id], seeds.y[id] = ((k - 1) % w) * cell, floor((k - 1) / w) * cell
			seeds.off[id] = min(TR.MAX, TR.FLOOR * sqrt(Q[k] / 1e6)) * glacier -- (floor half-width)
			seeds.D[id] = min(TR.DMAX, TR.DEPTH * sqrt(Q[k] / 1e6)) * glacier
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
	for _ = 1, TR.FLOW_SMOOTH do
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
			local z = seeds.z[b] + TR.MIN_FALL * sqrt(dx * dx + dy * dy)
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
	for _ = 1, TR.RELAX do
		grid.blur(Fz, w, h, 2, isFixed, ctx)
		grid.blur(Cw, w, h, 2, nil, ctx)
		grid.blur(Dw, w, h, 2, nil, ctx)
	end
	-- within the ice (height share u of the depth D) the V becomes a U (u^U); and the ice widens the valley: a flat
	-- floor out to its edge, walls rising at WALL from there up to the shoulder
	for k = 1, n do
		local D = Dw[k]
		local u = D > 1 and (H[k] - Fz[k]) / D or 2
		local reach = 1 - smoothstep(0.75, 1, Cw[k] / max(1, TR.REACH * D))
		local T = (u > 0 and u < 1 and reach > 0) and H[k] + reach * (Fz[k] + D * u ^ TR.U - H[k]) or H[k]
		if D > 1 and reach > 0 then
			local tw = Fz[k] + TR.WALL * max(0, Cw[k])
			local wsh = 1 - smoothstep(0.7 * TR.SHOULDER * D, TR.SHOULDER * D, H[k] - Fz[k])
			if tw < T and wsh > 0 then T = T + reach * wsh * (tw - T) end
		end
		if land(k) and T < H[k] - 0.01 then H[k] = T end
	end
end

function M.run(H, Wf, Hf, strength, seed, ctx)
	if not strength or strength <= 0 then return end
	local C = M.CELL
	local f = floor(C / 4)
	local w, h = floor((Wf - 1) / f) + 1, floor((Hf - 1) / f) + 1
	local n = w * h
	-- the cell's height: the mean of the 4 m nodes around it (a point sample of the rough rock aliased)
	local G = {}
	local hf = floor(f / 2)
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local sum, cnt = 0, 0
			for jj = max(0, j * f - hf), min(Hf - 1, j * f + hf) do
				local row = jj * Wf + 1
				for ii = max(0, i * f - hf), min(Wf - 1, i * f + hf) do sum = sum + H[row + ii]; cnt = cnt + 1 end
			end
			G[j * w + i + 1] = sum / cnt
		end
	end
	local function land(k) return G[k] > 0.5 end
	local ela = grid.percentile(G, w, h, elaShare(strength), land)
	local top = -math.huge
	for k = 1, n do if land(k) then top = max(top, G[k]) end end
	if top <= ela then return end
	local floorLine = max(ela - M.HEAD_BELOW * (top - ela), M.MIN_HIGH * top)

	-- 1. drainage: priority flood from the map edge and the water; snow area down it
	local sea, outlets = {}, {}
	for k = 1, n do
		local i, j = (k - 1) % w, floor((k - 1) / w)
		sea[k] = not land(k)
		if not sea[k] and (i == 0 or j == 0 or i == w - 1 or j == h - 1) then outlets[#outlets + 1] = k end
	end
	local fl = hydrology.flood(G, { w = w, h = h }, sea, outlets, ctx)
	local Fz, recv, order = fl.filled, fl.recv, fl.order
	local A = {}
	for k = 1, n do A[k] = (land(k) and G[k] > ela) and C * C or 0 end
	for q = #order, 1, -1 do
		local c = order[q]
		local r = recv[c]
		if r and r > 0 then A[r] = A[r] + A[c] end
	end

	-- 2. troughs, carved on the filled surface (no pit deepened), applied to the 4 m heights as a lowering
	local tr, H0 = {}, {} -- H0: the 4 m heights before the ice (lowered nodes only)
	local Hc, water, chan = {}, {}, {}
	for k = 1, n do Hc[k] = Fz[k]; water[k] = false; chan[k] = land(k) end
	troughs(Hc, { w = w, h = h, cell = C }, sea, water, chan, order, recv, strength, ctx)
	local any = false
	for k = 1, n do tr[k] = min(0, Hc[k] - Fz[k]); if tr[k] < -0.5 then any = true end end
	if any then
		-- (cell by cell: only the cells with a cut corner)
		for jy = 0, h - 2 do
			local ja, jb = span(jy, h, f, Hf)
			for ix = 0, w - 2 do
				local k = jy * w + ix + 1
				if tr[k] < -0.05 or tr[k + 1] < -0.05 or tr[k + w] < -0.05 or tr[k + w + 1] < -0.05 then
					local ia, ib = span(ix, w, f, Wf)
					for j = ja, jb do
						local ty, row = j / f - jy, j * Wf + 1
						for i = ia, ib do
							local q = row + i
							local d = bilerp(tr, w, k, i / f - ix, ty)
							if d < -0.05 and H[q] > 0.5 then
								if not H0[q] then H0[q] = H[q] end
								H[q] = max(min(H[q], M.KEEP), H[q] + d)
							end
						end
					end
				end
			end
		end
		for k = 1, n do if tr[k] < 0 then G[k] = G[k] + tr[k] end end
	end

	-- 3. cirques: at high valley heads and confluences, not inside troughs
	local isC, hasUp, nUp = {}, {}, {}
	for k = 1, n do if land(k) and A[k] >= M.HEAD_AREA and G[k] >= floorLine and tr[k] >= -M.TROUGH_SKIP then isC[k] = true end end
	for k = 1, n do if isC[k] and recv[k] > 0 then hasUp[recv[k]] = true; nUp[recv[k]] = (nUp[recv[k]] or 0) + 1 end end
	local heads = {}
	for k = 1, n do
		if isC[k] and recv[k] > 0 and (not hasUp[k] or (nUp[k] or 0) >= 2) then
			-- the way the ice leaves: a few cells down the drainage
			local e = k
			for _ = 1, 4 do if recv[e] > 0 then e = recv[e] end end
			local dx, dy = ((e - 1) % w - (k - 1) % w) * C, (floor((e - 1) / w) - floor((k - 1) / w)) * C
			local l = sqrt(dx * dx + dy * dy)
			if l > 0 then
				-- its size: the snow area down to where another valley joins or it leaves the cirque level
				local b = k
				while recv[b] > 0 and G[recv[b]] >= floorLine and (nUp[recv[b]] or 0) <= 1 do b = recv[b] end
				heads[#heads + 1] = { k = k, x = ((k - 1) % w) * C, y = floor((k - 1) / w) * C, dx = dx / l, dy = dy / l,
					area = A[b], z = G[k] }
			end
		end
	end
	table.sort(heads, function(a, b) return a.area > b.area or (a.area == b.area and a.k < b.k) end)
	local cs = {}
	for _, hd in ipairs(heads) do
		local r = max(M.R_MIN, min(M.R_MAX, M.R_K * sqrt(hd.area)))
		local ok = true
		for _, o in ipairs(cs) do
			local dx, dy = hd.x - o.hx, hd.y - o.hy
			if dx * dx + dy * dy < (M.SPACE * (r + o.R)) ^ 2 then ok = false; break end
		end
		if ok then
			cs[#cs + 1] = { k = hd.k, hx = hd.x, hy = hd.y, R = r, dx = hd.dx, dy = hd.dy, z = hd.z,
				x = hd.x - hd.dx * M.UPHILL * r, y = hd.y - hd.dy * M.UPHILL * r }
		end
	end
	M.lastCount = #cs -- (for tests)

	if #cs > 0 then
		-- convexity at the cirque scale (the node's own height smoothed too: ribs of the rock detail are no ridges)
		local B, Sz = {}, {}
		for k = 1, n do B[k] = G[k]; Sz[k] = G[k] end
		local rc = max(1, floor(M.R_MIN / C / 2 + 0.5))
		grid.blur(B, w, h, rc, nil, ctx)
		grid.blur(B, w, h, rc, nil, ctx)
		grid.blur(Sz, w, h, 1, nil, ctx)
		local function convex(x, y)
			local fx, fy = max(0, min(w - 1.001, x / C)), max(0, min(h - 1.001, y / C))
			local ix, iy = floor(fx), floor(fy)
			local k = iy * w + ix + 1
			return bilerp(Sz, w, k, fx - ix, fy - iy) - bilerp(B, w, k, fx - ix, fy - iy)
		end
		local wob = noise.perlin(noise.derive(seed, "cirques"))
		-- (carved on a CARVE m grid - a cirque is hundreds of metres, smooth - and added to the 4 m heights bilinearly;
		--  each grid node's height the mean of the 4 m nodes around it)
		local fc = floor(M.CARVE / 4)
		local wc, hc = floor((Wf - 1) / fc) + 1, floor((Hf - 1) / fc) + 1
		local hfc = floor(fc / 2)
		for pass = 1, M.GROW_PASSES do
			local D, FZ, Zm = {}, {}, {}
			local bi0, bi1, bj0, bj1 = wc, -1, hc, -1
			for _, c in ipairs(cs) do
				local r = c.R * (M.START + (1 - M.START) * (pass - 1) / max(1, M.GROW_PASSES - 1))
				local Rb = r * (1 + M.WOBBLE) * 1.6
				local i0, i1 = max(0, floor((c.x - Rb) / M.CARVE)), min(wc - 1, floor((c.x + Rb) / M.CARVE) + 1)
				local j0, j1 = max(0, floor((c.y - Rb) / M.CARVE)), min(hc - 1, floor((c.y + Rb) / M.CARVE) + 1)
				bi0, bi1, bj0, bj1 = min(bi0, i0), max(bi1, i1), min(bj0, j0), max(bj1, j1)
				for j = j0, j1 do
					local y = j * M.CARVE
					for i = i0, i1 do
						local x = i * M.CARVE
						local kc = j * wc + i + 1
						local z = Zm[kc]
						if not z then
							local sum, cnt = 0, 0
							for jj = max(0, j * fc - hfc), min(Hf - 1, j * fc + hfc) do
								for ii = max(0, i * fc - hfc), min(Wf - 1, i * fc + hfc) do
									sum = sum + H[jj * Wf + ii + 1]; cnt = cnt + 1
								end
							end
							z = sum / cnt
							Zm[kc] = z
						end
						if z > 0.5 then
							-- horseshoe: round behind, stretched and widening downhill
							local px, py = x - c.x, y - c.y
							local along = (px * c.dx + py * c.dy) / r
							local side = (-px * c.dy + py * c.dx) / r
							local a2 = along > 0 and along / 1.5 or along
							local sw = along > 0 and side * (1 + 0.5 * along) or side
							local d = sqrt(a2 * a2 + sw * sw)
							if d * (1 - M.WOBBLE) < 1 then d = d * (1 + M.WOBBLE * wob(x / 150, y / 150)) end -- (|wob| <= 1)
							-- (not inside troughs: fading out from half to 1.5 x TROUGH_SKIP of trough cut)
							local fx, fy = min(w - 1.001, x / C), min(h - 1.001, y / C)
							local ix, iy = floor(fx), floor(fy)
							local gate = min(1, max(0, 1.5 + bilerp(tr, w, iy * w + ix + 1, fx - ix, fy - iy) / M.TROUGH_SKIP))
							if d < 1 and gate > 0 and convex(x, y) < M.RIDGE * r then
								local floorZ = c.z - M.FLOOR * max(0, along) * r + M.DISH * r * d * d
								local hr = (z - floorZ) / r
								local gup = hr <= 0 and 0 or max(0, 1 - hr / M.UP)
								local dz = M.STEP * strength * (1 - d * d * d) * (0.3 + 0.7 * gup) * gate
								if dz > (D[kc] or 0) then D[kc], FZ[kc] = dz, floorZ end
							end
						end
					end
				end
			end
			-- onto the 4 m nodes: the carving bilinear, never below the cirque's floor
			local jlo, jhi = max(0, bj0 * fc), min(Hf - 1, (bj1 + 1) * fc)
			local ilo, ihi = max(0, bi0 * fc), min(Wf - 1, (bi1 + 1) * fc)
			for jy = min(hc - 2, floor(jlo / fc)), min(hc - 2, floor(jhi / fc)) do
				local ja, jb = span(jy, hc, fc, Hf)
				for ix = min(wc - 2, floor(ilo / fc)), min(wc - 2, floor(ihi / fc)) do
					local kc = jy * wc + ix + 1
					if D[kc] or D[kc + 1] or D[kc + wc] or D[kc + wc + 1] then
						local ia, ib = span(ix, wc, fc, Wf)
						local d00, d10, d01, d11 = D[kc] or 0, D[kc + 1] or 0, D[kc + wc] or 0, D[kc + wc + 1] or 0
						local fz = max(FZ[kc] or -1e9, FZ[kc + 1] or -1e9, FZ[kc + wc] or -1e9, FZ[kc + wc + 1] or -1e9)
						for j = max(jlo, ja), min(jhi, jb) do
							local ty = j / fc - jy
							for i = max(ilo, ia), min(ihi, ib) do
								local tx = i / fc - ix
								local dz = ((d00 * (1 - tx) + d10 * tx) * (1 - ty) + (d01 * (1 - tx) + d11 * tx) * ty)
								local k = j * Wf + i + 1
								dz = min(dz, max(0, H[k] - fz))
								if dz > 0.01 and H[k] > 0.5 then
									if not H0[k] then H0[k] = H[k] end
									H[k] = max(min(H[k], M.KEEP), H[k] - dz)
								end
							end
						end
					end
				end
			end
			for _, c in ipairs(cs) do -- the back wall eats back, but not past the ridge
				local nx, ny = c.x - c.dx * M.RETREAT * c.R, c.y - c.dy * M.RETREAT * c.R
				if convex(nx, ny) < M.RIDGE * c.R then c.x, c.y = nx, ny end
			end
			if ctx and ctx.tick then ctx.tick() end
		end
		-- outflow: a shallow trough down the drainage, fading out
		for _, c in ipairs(cs) do
			local len, hw, dep = M.OUT * c.R, M.OUT_W * c.R, M.OUT_D * c.R * strength
			local q, s = c.k, 0
			local px, py = c.hx, c.hy
			while q and q > 0 and s < len do
				local x, y = ((q - 1) % w) * C, floor((q - 1) / w) * C
				s = s + sqrt((x - px) ^ 2 + (y - py) ^ 2)
				px, py = x, y
				local fo = 1 - s / len
				if fo <= 0 then break end
				local i0, i1 = max(0, floor((x - hw) / 4)), min(Wf - 1, floor((x + hw) / 4) + 1)
				local j0, j1 = max(0, floor((y - hw) / 4)), min(Hf - 1, floor((y + hw) / 4) + 1)
				for j = j0, j1 do
					for i = i0, i1 do
						local qq = sqrt((i * 4 - x) ^ 2 + (j * 4 - y) ^ 2) / hw
						local k = j * Wf + i + 1
						if qq < 1 and H[k] > 0.5 then
							local dz = dep * fo * (1 - qq * qq)
							if not H0[k] then H0[k] = H[k] end
							-- (deepest along the path; a node passed twice is not lowered twice)
							if H0[k] - H[k] < dz then H[k] = max(min(H[k], M.KEEP), H0[k] - dz) end
						end
					end
				end
				q = recv[q]
			end
		end
	end

	-- 4. grinding toward a blurred surface (the blur keeps the mean: same depth)
	if next(H0) then
		-- (blurred only over the lowered nodes' box plus the blur's reach: the same values, less work)
		local i0, i1, j0, j1 = Wf, -1, Hf, -1
		for k in pairs(H0) do
			local i, j = (k - 1) % Wf, floor((k - 1) / Wf)
			i0, i1, j0, j1 = min(i0, i), max(i1, i), min(j0, j), max(j1, j)
		end
		local m = 2 * M.GRIND_R + 1
		i0, i1, j0, j1 = max(0, i0 - m), min(Wf - 1, i1 + m), max(0, j0 - m), min(Hf - 1, j1 + m)
		local bw, bh = i1 - i0 + 1, j1 - j0 + 1
		local S = {}
		for j = 0, bh - 1 do
			local src, dst = (j0 + j) * Wf + i0, j * bw
			for i = 1, bw do S[dst + i] = H[src + i] end
		end
		grid.boxBlur(S, bw, bh, M.GRIND_R, nil, ctx)
		grid.boxBlur(S, bw, bh, M.GRIND_R, nil, ctx)
		local p0, p1, s0, s1 = M.POLISH[1], M.POLISH[2], M.GRIND_SLOPE[1], M.GRIND_SLOPE[2]
		for k, z0 in pairs(H0) do
			local i, j = (k - 1) % Wf, floor((k - 1) / Wf)
			if i > 0 and j > 0 and i < Wf - 1 and j < Hf - 1 then
				local wl = min(1, max(0, (z0 - H[k] - p0) / (p1 - p0)))
				local q = (j - j0) * bw + (i - i0) + 1
				local gx, gy = (S[q + 1] - S[q - 1]) / 8, (S[q + bw] - S[q - bw]) / 8
				local ws = min(1, max(0, (s1 - sqrt(gx * gx + gy * gy)) / (s1 - s0)))
				local wt = wl * ws * (1 - M.KEEP_DETAIL)
				if wt > 0 and H[k] > 0.5 then H[k] = max(min(H[k], M.KEEP), min(z0, H[k] + wt * (S[q] - H[k]))) end
			end
		end
	end
end

return M
