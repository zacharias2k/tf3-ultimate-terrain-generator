--[[
cirques.lua - cirques (Kare) on the finished rock (pure Lua 5.2): pipeline, after the rock steps, before the scree.

WHY (owner 2026-12-01)
  A cirque is a small glacier that stays in its hollow: snow gathers above the ice-age snow line, and the ice grinds a
  high valley head into an armchair - a floor falling gently to the outlet, a steep rounded back wall up to the ridge,
  open downhill, where the ice leaves and wears the valley below a little. Earlier tries failed: stamped into every
  hollow they made holes, a free ice simulation crept down every valley floor, and placed in the coarse landform (with
  the glacier troughs) they missed the high massifs, whose valleys are only shaped later. So this runs late, on the
  finished heights, and the scree comes after it (the back walls shed scree too).
HOW
  1. Drainage on a CELL grid read from the 4 m heights: pits filled (priority flood), every cell drains to the lowest
     neighbour on the filled surface; the snow area above the ice-age snow line (ELA percentile of the land) gathers
     down the drainage.
  2. Places: high valley heads - the first cell down each valley that has gathered HEAD_AREA of snow area, above the
     floor line (HEAD_BELOW below the snow line). Largest first, SPACE apart; size R_K x sqrt(snow area).
  3. Shape on the 4 m grid: a horseshoe (round behind, open and narrowing downhill), wobbly edge, centred up the slope
     from the head; it carves the floor (the head's height, falling to the opening, dished towards the walls) and less
     and less up the back wall; GROW_PASSES passes, growing, the centre moving up the slope; ridges and spurs (convex at
     the cirque's scale) are not carved.
  4. Outflow: down the drainage from the head for OUT x radius, a shallow trough fading out (the ice leaving).
  5. The back walls become scree sources for detail.talus (walls.h on its 16 m grid).
  Only lowers. Strength: preset glacier x Glaciers (pipeline); 0 = none.
USE
  cirques.run(H, Wf, Hf, walls, strength, seed, ctx)
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"
local noise = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/noise.lua"
local glacier = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/glacier.lua"

local M = {}
local floor, sqrt, max, min, abs = math.floor, math.sqrt, math.max, math.min, math.abs

M.CELL = 32         -- metres: drainage grid (and the troughs')
M.KEEP_DETAIL = 0.08 -- share of the rock detail kept on polished trough floors
M.POLISH = { 0.5, 8 } -- metres the trough cut: from the first the rock detail is ground off, fully from the second
M.GRIND_R = 4         -- 4 m nodes: last grinding of everything the ice lowered (troughs, cirques, outflows) toward a
                      -- blurred surface (two box passes of this radius, ~70 m); bumps off, dips filled, same depth
M.GRIND_SLOPE = { 0.7, 1.4 } -- slopes: full grinding below the first, none above the second (walls stay walls)
M.TROUGH_SKIP = 10  -- metres: cirques are neither placed nor carved where the trough cut this much
M.TROUGHS = true    -- Glaciers v2: the troughs are ground here, late (landform's early troughs are off)
M.ELA = nil         -- ice-age snow line: glacier.elaShare(strength), the same as the troughs
M.HEAD_BELOW = 0.15 -- cirques sit down to this share of (top - snow line) below the snow line
M.MIN_HIGH = 0.35   -- ... but never below this share of the highest land
M.HEAD_AREA = 0.06e6 -- m^2 of snow area a valley has gathered where its cirque sits
M.R_K = 0.6         -- cirque radius: this x sqrt(snow area) ...
M.R_MIN = 150       -- ... from (metres)
M.R_MAX = 1100      -- ... to
M.SPACE = 1.0       -- cirques at least this x (sum of the radii) apart
M.UPHILL = 0.5      -- centre: this x the radius up the slope from the head
M.START = 0.6       -- first pass at this x the radius, growing to the full radius over ...
M.GROW_PASSES = 4   -- ... this many passes, the centre moving up the slope by ...
M.RETREAT = 0.15    -- ... this x the radius each pass
M.WOBBLE = 0.3      -- the edge wanders by this share (rounded, not round)
M.STEP = 22         -- metres carved per pass at the floor (x strength), less and less up the back wall
M.UP = 0.45         -- the carving fades out this many radii of height above the floor
M.FLOOR = 0.12      -- the floor falls to the opening at this slope ...
M.DISH = 0.1        -- ... and rises by this x the radius towards the walls
M.RIDGE = 0.03      -- cells more convex than this per metre of radius are not carved (ridges, spurs)
M.OUT = 1.5         -- outflow trough: this x the radius long ...
M.OUT_W = 0.35      -- ... this x the radius half-wide ...
M.OUT_D = 0.12      -- ... and this x the radius deep at the outlet (x strength), fading out
M.KEEP = 5          -- metres: nothing is carved below this (no puddles by the water)
M.WALL_DROP = 8     -- metres: cells lowered this much on ground steeper than WALL_SLOPE feed the scree
M.WALL_SLOPE = 1.0
M.WALL_BASE = 5     -- nodes (4 m): the wall slope is measured over this many either way (20 m)

-- binary heap of (key, value)
local function heapPush(hk, hv, k, v)
	local i = #hk + 1
	hk[i], hv[i] = k, v
	while i > 1 do
		local p = floor(i / 2)
		if hk[p] <= hk[i] then break end
		hk[p], hk[i], hv[p], hv[i] = hk[i], hk[p], hv[i], hv[p]
		i = p
	end
end
local function heapPop(hk, hv)
	local n = #hk
	local k, v = hk[1], hv[1]
	hk[1], hv[1] = hk[n], hv[n]
	hk[n], hv[n] = nil, nil
	n = n - 1
	local i = 1
	while true do
		local l, r, s = 2 * i, 2 * i + 1, i
		if l <= n and hk[l] < hk[s] then s = l end
		if r <= n and hk[r] < hk[s] then s = r end
		if s == i then break end
		hk[s], hk[i], hv[s], hv[i] = hk[i], hk[s], hv[i], hv[s]
		i = s
	end
	return k, v
end

function M.run(H, Wf, Hf, walls, strength, seed, ctx)
	if not strength or strength <= 0 then return end
	local C = M.CELL
	local f = floor(C / 4)
	local w, h = floor((Wf - 1) / f) + 1, floor((Hf - 1) / f) + 1
	local n = w * h
	-- the cell's height: the mean of the 4 m nodes around it (a point sample of the rough rock aliased: the troughs and
	-- the polished floors came out in 32 m squares)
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
	local ela = grid.percentile(G, w, h, glacier.elaShare(strength), land)
	local top = -math.huge
	for k = 1, n do if land(k) then top = max(top, G[k]) end end
	if top <= ela then return end
	local floorLine = max(ela - M.HEAD_BELOW * (top - ela), M.MIN_HIGH * top) -- (a strong ice age's snow line lies
	-- low; cirques by the coast dug puddles)

	-- 1. drainage: priority flood from the map edge and the water
	local Fz, recv, done, order = {}, {}, {}, {}
	local hk, hv = {}, {}
	for k = 1, n do
		local i, j = (k - 1) % w, floor((k - 1) / w)
		if not land(k) or i == 0 or j == 0 or i == w - 1 or j == h - 1 then
			done[k] = true; Fz[k] = G[k]; recv[k] = 0; heapPush(hk, hv, G[k], k)
		end
	end
	local DI, DJ = { -1, 0, 1, -1, 1, -1, 0, 1 }, { -1, -1, -1, 0, 0, 1, 1, 1 }
	while #hk > 0 do
		local z, c = heapPop(hk, hv)
		order[#order + 1] = c
		local ci, cj = (c - 1) % w, floor((c - 1) / w)
		for d = 1, 8 do
			local ni, nj = ci + DI[d], cj + DJ[d]
			if ni >= 0 and nj >= 0 and ni < w and nj < h then
				local nk = nj * w + ni + 1
				if not done[nk] then
					done[nk] = true
					Fz[nk] = max(G[nk], z + 0.001)
					recv[nk] = c
					heapPush(hk, hv, Fz[nk], nk)
				end
			end
		end
		if ctx and ctx.tick and #order % 65536 == 0 then ctx.tick() end
	end
	-- snow area down the drainage (sources first: reverse flood order)
	local A = {}
	for k = 1, n do A[k] = (land(k) and G[k] > ela) and C * C or 0 end
	for q = #order, 1, -1 do
		local c = order[q]
		local r = recv[c]
		if r and r > 0 then A[r] = A[r] + A[c] end
	end

	-- 1b. troughs (glacier.lua's trough, on this grid and the finished heights): the ice flows down the drainage, gains
	--     above the snow line, melts below; where enough ice flows, the valley gets a U-shaped trough. Carved on the
	--     filled surface (no pit is deepened), applied to the 4 m heights as a lowering only (bilinear)
	local tr = {}
	local H0 = {} -- the 4 m heights before the ice (lowered nodes only): new walls shed scree
	if M.TROUGHS then
		local Hc, sea, water, chan, ordUp = {}, {}, {}, {}, {}
		for k = 1, n do Hc[k] = Fz[k]; sea[k] = not land(k); water[k] = false; chan[k] = land(k) end
		glacier.carve(Hc, { w = w, h = h, cell = C }, sea, water, chan, order, recv, strength, ctx, false, true)
		local any = false
		for k = 1, n do tr[k] = min(0, Hc[k] - Fz[k]); if tr[k] < -0.5 then any = true end end
		local Tc = {}
		for k = 1, n do Tc[k] = Hc[k] end
		grid.blur(Tc, w, h, 2, nil, ctx) -- (no 32 m facets on the polished floors)
		grid.blur(Tc, w, h, 2, nil, ctx) -- (owner 2026-12-01: the ice grinds bumps off more, at the same depth)
		grid.blur(Tc, w, h, 1, nil, ctx)
		if any then
			for j = 0, Hf - 1 do
				local fy = j / f
				local jy = min(h - 2, floor(fy))
				local ty = fy - jy
				local row = j * Wf + 1
				for i = 0, Wf - 1 do
					local fx = i / f
					local ix = min(w - 2, floor(fx))
					local tx = fx - ix
					local k = jy * w + ix + 1
					local d = (tr[k] * (1 - tx) + tr[k + 1] * tx) * (1 - ty) + (tr[k + w] * (1 - tx) + tr[k + w + 1] * tx) * ty
					if d < -0.05 then
						local q = row + i
						if H[q] > 0.5 then
							-- where the ice cut deep, the rock detail of the old slope (ribs, runnels, pillars) is ground off
							-- down to the trough surface: added to it, it stood on the new floor as spikes ('stalagmites',
							-- owner 2026-12-01); where it cut little, the detail stays
							local T = (Tc[k] * (1 - tx) + Tc[k + 1] * tx) * (1 - ty) + (Tc[k + w] * (1 - tx) + Tc[k + w + 1] * tx) * ty
							local wpol = min(1, max(0, (-d - M.POLISH[1]) / (M.POLISH[2] - M.POLISH[1])))
							local z1 = H[q] + d
							-- (a little of the detail stays: polished rock, not plastic)
							local Gi = (Fz[k] * (1 - tx) + Fz[k + 1] * tx) * (1 - ty) + (Fz[k + w] * (1 - tx) + Fz[k + w + 1] * tx) * ty
							-- (bumps ground off and dips evened out to the trough surface - the ice leaves a smooth floor, at
							--  the same depth; owner 2026-12-01: 'grind unevenness more aggressively')
							local z2 = min(H[q], T + M.KEEP_DETAIL * (z1 - T))
							if not H0[q] then H0[q] = H[q] end
							H[q] = max(min(H[q], M.KEEP), z1 + wpol * (z2 - z1))
						end
					end
				end
			end
			-- the ice ground away the rock walls on the trough floor: no scree from them (their cones piled up as humps in
			-- the middle of the troughs; owner 2026-12-01)
			if walls and walls.h then
				local WH, ww, wh = walls.h, walls.w, walls.hgt
				for wk in pairs(WH) do
					local i, j = ((wk - 1) % ww) * 16, floor((wk - 1) / ww) * 16
					local ci, cj = max(0, min(w - 1, floor(i / C + 0.5))), max(0, min(h - 1, floor(j / C + 0.5)))
					if tr[cj * w + ci + 1] < -M.TROUGH_SKIP then WH[wk] = nil end
				end
			end
			-- the cirques work on the troughed land
			for k = 1, n do if tr[k] < 0 then G[k] = G[k] + tr[k] end end
		end
	end

	-- 2. places: the first cell down each high valley with HEAD_AREA of snow area
	local isC, hasUp = {}, {}
	-- (not where a trough was ground: a cirque there sat as a second bowl below or inside the trough head - bowls
	--  below bowls, owner 2026-12-01; the trough's head is already the cirque of that valley)
	for k = 1, n do if land(k) and A[k] >= M.HEAD_AREA and G[k] >= floorLine and not ((tr[k] or 0) < -M.TROUGH_SKIP) then isC[k] = true end end
	local nUp = {}
	for k = 1, n do if isC[k] and recv[k] > 0 then hasUp[recv[k]] = true; nUp[recv[k]] = (nUp[recv[k]] or 0) + 1 end end
	local heads = {}
	for k = 1, n do
		-- valley heads, and confluences of high valleys: there the bowls of several heads merge into one large cirque
		-- (placed first, the largest win; with heads only, all cirques came out small - owner 2026-12-01)
		if isC[k] and recv[k] > 0 and (not hasUp[k] or (nUp[k] or 0) >= 2) then
			-- the way the ice leaves: a few cells down the drainage (one step is only one of eight directions)
			local e = k
			for _ = 1, 4 do if recv[e] > 0 then e = recv[e] end end
			local dx, dy = ((e - 1) % w - (k - 1) % w) * C, (floor((e - 1) / w) - floor((k - 1) / w)) * C
			local l = sqrt(dx * dx + dy * dy)
			if l > 0 then
				-- its size: the snow area its valley gathers down to where another valley joins or it leaves the
				-- cirque level (at the head itself every valley has just HEAD_AREA: all came out the smallest)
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
	if #cs == 0 then return end

	-- convexity at the cirque scale on the drainage grid (ridges stay)
	local B = {}
	for k = 1, n do B[k] = G[k] end
	local rc = max(1, floor(M.R_MIN / C / 2 + 0.5))
	grid.blur(B, w, h, rc, nil, ctx)
	grid.blur(B, w, h, rc, nil, ctx)
	-- the node's own height for that test is smoothed too (over SMOOTH_Z): the raw 4 m height includes the ribs and
	-- pillars of the rock detail, which counted as ridges and were left standing between carved gullies - spikes
	-- ('stalagmites', owner 2026-12-01)
	local Sz = {}
	for k = 1, n do Sz[k] = G[k] end
	grid.blur(Sz, w, h, 1, nil, ctx)
	local function smoothZ(x, y)
		local fx, fy = max(0, min(w - 1.001, x / C)), max(0, min(h - 1.001, y / C))
		local ix, iy = floor(fx), floor(fy)
		local tx, ty = fx - ix, fy - iy
		local k = iy * w + ix + 1
		return (Sz[k] * (1 - tx) + Sz[k + 1] * tx) * (1 - ty) + (Sz[k + w] * (1 - tx) + Sz[k + w + 1] * tx) * ty
	end
	local function convex(x, y) -- > 0 where the land is higher than around (bilinear on the drainage grid)
		local z = smoothZ(x, y)
		local fx, fy = max(0, min(w - 1.001, x / C)), max(0, min(h - 1.001, y / C))
		local ix, iy = floor(fx), floor(fy)
		local tx, ty = fx - ix, fy - iy
		local k = iy * w + ix + 1
		local b = (B[k] * (1 - tx) + B[k + 1] * tx) * (1 - ty) + (B[k + w] * (1 - tx) + B[k + w + 1] * tx) * ty
		return z - b
	end

	-- 3. shape on the 4 m grid
	local wob = noise.perlin(noise.derive(seed, "cirques"))
	for pass = 1, M.GROW_PASSES do
		local dH = {}
		for _, c in ipairs(cs) do
			local r = c.R * (M.START + (1 - M.START) * (pass - 1) / max(1, M.GROW_PASSES - 1))
			local Rb = r * (1 + M.WOBBLE) * 1.6
			local i0, i1 = max(0, floor((c.x - Rb) / 4)), min(Wf - 1, floor((c.x + Rb) / 4) + 1)
			local j0, j1 = max(0, floor((c.y - Rb) / 4)), min(Hf - 1, floor((c.y + Rb) / 4) + 1)
			for j = j0, j1 do
				local y = j * 4
				for i = i0, i1 do
					local x = i * 4
					local k = j * Wf + i + 1
					local z = H[k]
					if z > 0.5 then
						local px, py = x - c.x, y - c.y
						local along = (px * c.dx + py * c.dy) / r
						local side = (-px * c.dy + py * c.dx) / r
						local a2 = along > 0 and along / 1.5 or along
						local sw = along > 0 and side * (1 + 0.5 * along) or side
						local d = sqrt(a2 * a2 + sw * sw) * (1 + M.WOBBLE * wob(x / 150, y / 150))
						local trq = 0
						do local ci, cj = max(0, min(w - 1, floor(x / C + 0.5))), max(0, min(h - 1, floor(y / C + 0.5))); trq = tr[cj * w + ci + 1] or 0 end
						if d < 1 and trq > -M.TROUGH_SKIP and convex(x, y) < M.RIDGE * r then
							local fl = 1 - d * d * d
							local floorZ = c.z - M.FLOOR * max(0, along) * r + M.DISH * r * d * d
							local hr = (z - floorZ) / r
							local gup = hr <= 0 and 0 or max(0, 1 - hr / M.UP)
							local dz = min(M.STEP * strength * fl * (0.3 + 0.7 * gup), max(0, z - floorZ))
							if dz > (dH[k] or 0) then dH[k] = dz end
						end
					end
				end
			end
		end
		for k, d in pairs(dH) do
			if not H0[k] then H0[k] = H[k] end
			H[k] = max(min(H[k], M.KEEP), H[k] - d) -- never down to the water
		end
		for _, c in ipairs(cs) do -- the back wall eats back, but not past the ridge
			local nx, ny = c.x - c.dx * M.RETREAT * c.R, c.y - c.dy * M.RETREAT * c.R
			local i, j = max(0, min(Wf - 1, floor(nx / 4 + 0.5))), max(0, min(Hf - 1, floor(ny / 4 + 0.5)))
			if convex(nx, ny) < M.RIDGE * c.R then c.x, c.y = nx, ny end
		end
		if ctx and ctx.tick then ctx.tick() end
	end

	-- 4. outflow: a shallow trough down the drainage, fading out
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
					if qq < 1 then
						local k = j * Wf + i + 1
						if H[k] > 0.5 then
							local dz = dep * fo * (1 - qq * qq)
							if not H0[k] then H0[k] = H[k] end
							-- (deepest along the path; a node passed twice is not lowered twice)
							if H0[k] - H[k] < dz then H[k] = max(min(H[k], M.KEEP), H0[k] - dz) end
						end
					end
				end
			end
			q = recv[q]
		end
	end

	-- 4b. grinding: the ice smooths everything it covered - bumps ground off, dips filled - toward a blurred surface;
	--     the blur keeps the mean, so the depth stays (owner 2026-12-01: 'grind unevenness more aggressively,
	--     without changing the depth much'). Never above the surface before the ice, never on steep walls
	if next(H0) then
		local S = {}
		for k = 1, Wf * Hf do S[k] = H[k] end
		grid.blur(S, Wf, Hf, M.GRIND_R, nil, ctx)
		grid.blur(S, Wf, Hf, M.GRIND_R, nil, ctx)
		local p0, p1, s0, s1 = M.POLISH[1], M.POLISH[2], M.GRIND_SLOPE[1], M.GRIND_SLOPE[2]
		for k, z0 in pairs(H0) do
			local i, j = (k - 1) % Wf, floor((k - 1) / Wf)
			if i > 0 and j > 0 and i < Wf - 1 and j < Hf - 1 then
				local wl = min(1, max(0, (z0 - H[k] - p0) / (p1 - p0)))
				local gx, gy = (S[k + 1] - S[k - 1]) / 8, (S[k + Wf] - S[k - Wf]) / 8
				local ws = min(1, max(0, (s1 - sqrt(gx * gx + gy * gy)) / (s1 - s0)))
				local wt = wl * ws * (1 - M.KEEP_DETAIL)
				if wt > 0 and H[k] > 0.5 then
					H[k] = max(min(H[k], M.KEEP), min(z0, H[k] + wt * (S[k] - H[k])))
				end
			end
		end
	end

	-- 5. the back walls shed scree (detail.talus)
	if walls and walls.h then
		local WH, ww, wh = walls.h, walls.w, walls.hgt
		for k, z0 in pairs(H0) do
			if z0 - H[k] > M.WALL_DROP then
				local i, j = (k - 1) % Wf, floor((k - 1) / Wf)
				if i > 0 and j > 0 and i < Wf - 1 and j < Hf - 1 then
					-- (a real wall, not a bump on the floor: steep over WALL_BASE metres either way; bumps on trough floors
					--  fed scree cones that piled up to humps in the middle of the troughs)
					local b = M.WALL_BASE
					if i >= b and j >= b and i < Wf - b and j < Hf - b then
					local gx, gy = (H[k + b] - H[k - b]) / (8 * b), (H[k + b * Wf] - H[k - b * Wf]) / (8 * b)
					if sqrt(gx * gx + gy * gy) > M.WALL_SLOPE then
						local ci, cj = floor(i / 4), floor(j / 4)
						if ci < ww and cj < wh then
							local wk = cj * ww + ci + 1
							WH[wk] = max(WH[wk] or 0, min(80, z0 - H[k]))
						end
					end
					end
				end
			end
		end
	end
end

return M
