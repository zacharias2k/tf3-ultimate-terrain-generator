--[[
sediment.lua - small hollows filled with sediment (pure Lua 5.2): pipeline, last step before the report.

WHY
  The rock and ice steps leave small closed hollows: puddles on low ground, holes high up. In nature scree and gravel
  come to rest in them, so they fill up to their spill point.
HOW
  Every node runs down its steepest way to a pit, the map's edge or the big water (sea, lakes, rivers: below-0 regions
  of BIG nodes or more); the nodes of a pit form its basin. Between neighbouring basins the pass is the lower of the
  two heights it joins over. Passes lowest first: basins meeting below their way out merge, and a basin (or merged
  group) reaching the edge or water has its level - the pass height (as a priority flood, but over the whole map
  without tiles: no seams, and only the basins cost work). Below its level a hollow fills, rising by FALL per node
  away from the pass (so it drains); deeper than FILL_MAX only FILL_MAX up from its bottom. Against the walls the fill
  rises as scree ramps at the angle of repose; flat only in the middle. Only raises.
USE
  sediment.run(H, Wf, Hf, strength, ctx, scree)   -- strength 0: returns at once; scree: the Scree slider
]]

local grid = require "ultimate_terrain_generator::/scripts/ultimate_terrain_generator/core/grid.lua"

local M = {}
local floor, max, min = math.floor, math.max, math.min

M.FILL_MAX = 30     -- metres: deeper hollows are filled only this far (x strength)
M.BIG = 2000        -- nodes (4 m): below-0 regions this large are water, not hollows (a puddle is up to 50 x 64 m^2)
M.SCREE_SLOPE = 0.62 -- m/m: scree ramps against the walls (angle of repose)
M.LOW = 25          -- metres: hollows with their spill point below this are always filled to the brim (puddles)
M.FILL_SHARE = 0.6  -- share of a hollow's depth filled where no scree ramp reaches (x Scree, at most all)
M.FALL = 0.06       -- metres per node (1.5 %): the fill falls towards its spill point like a scree fan

function M.run(H, Wf, Hf, strength, ctx, scree)
	if not strength or strength <= 0 then return end
	local n = Wf * Hf
	local function tick(j) if ctx and ctx.tick and j % 256 == 0 then ctx.tick() end end
	-- 1. the big water: below-0 regions over BIG nodes (4-neighbour flood)
	local water, seen = {}, {}
	for k0 = 1, n do
		if H[k0] < 0 and not seen[k0] then
			local stack, comp = { k0 }, {}
			seen[k0] = true
			while #stack > 0 do
				local c = stack[#stack]
				stack[#stack] = nil
				comp[#comp + 1] = c
				local i, j = (c - 1) % Wf, floor((c - 1) / Wf)
				if i > 0 and not seen[c - 1] and H[c - 1] < 0 then seen[c - 1] = true; stack[#stack + 1] = c - 1 end
				if i < Wf - 1 and not seen[c + 1] and H[c + 1] < 0 then seen[c + 1] = true; stack[#stack + 1] = c + 1 end
				if j > 0 and not seen[c - Wf] and H[c - Wf] < 0 then seen[c - Wf] = true; stack[#stack + 1] = c - Wf end
				if j < Hf - 1 and not seen[c + Wf] and H[c + Wf] < 0 then seen[c + Wf] = true; stack[#stack + 1] = c + Wf end
			end
			if #comp >= M.BIG then for _, c in ipairs(comp) do water[c] = true end end
		end
	end
	seen = nil
	-- 2. basins: each node's way down ends in a pit (its basin: the pit's node) or runs away (0)
	local DI, DJ = grid.DI, grid.DJ
	local lab, path = {}, {}
	for j = 0, Hf - 1 do
		for i = 0, Wf - 1 do
			local k = j * Wf + i + 1
			local np = 0
			while not lab[k] do
				local ci, cj = (k - 1) % Wf, floor((k - 1) / Wf)
				if water[k] or ci == 0 or cj == 0 or ci == Wf - 1 or cj == Hf - 1 then lab[k] = 0; break end
				local lo, lz = nil, H[k]
				for d = 1, 8 do
					local nk = k + DJ[d] * Wf + DI[d]
					if H[nk] < lz then lo, lz = nk, H[nk] end
				end
				if not lo then lab[k] = k; break end
				np = np + 1; path[np] = k
				k = lo
			end
			for q = 1, np do lab[path[q]] = lab[k] end
		end
		tick(j)
	end
	-- 3. passes between basins: the lowest per pair (8-neighbour, each pair of nodes once)
	local pass, at = {}, {}
	local N1 = n + 1
	for j = 0, Hf - 2 do
		for i = 0, Wf - 1 do
			local k = j * Wf + i + 1
			local a = lab[k]
			for q = 1, 4 do -- east, north, north-east, north-west
				local nk = q == 2 and k + Wf or q == 1 and (i < Wf - 1 and k + 1) or q == 3 and (i < Wf - 1 and k + Wf + 1)
					or (i > 0 and k + Wf - 1)
				local b = nk and lab[nk]
				if b and b ~= a then
					local key = a < b and a * N1 + b or b * N1 + a
					local hp, s = H[k], k
					if H[nk] > hp then hp, s = H[nk], nk end
					if not pass[key] or hp < pass[key] then pass[key], at[key] = hp, s end
				end
			end
		end
		tick(j)
	end
	-- 4. passes lowest first: merge basins until a group reaches running-away ground; its level is that pass
	local keys = {}
	for key in pairs(pass) do keys[#keys + 1] = key end
	table.sort(keys, function(x, y) return pass[x] < pass[y] or (pass[x] == pass[y] and x < y) end)
	local parent, level, spill = {}, {}, {}
	local function find(a)
		while parent[a] do a = parent[a] end
		return a
	end
	for _, key in ipairs(keys) do
		local ra, rb = find(floor(key / N1)), find(key % N1)
		if ra ~= rb then
			local da, db = ra == 0 or level[ra], rb == 0 or level[rb]
			if not da and not db then parent[rb] = ra
			elseif not da then level[ra], spill[ra] = pass[key], at[key]
			elseif not db then level[rb], spill[rb] = pass[key], at[key] end
		end
	end
	-- 5. the fill: below the group's level, rising by FALL per node away from its pass (breadth first)
	local F, root = {}, {}
	for k = 1, n do
		local p = lab[k]
		if p > 0 then
			local r = find(p)
			local lv = level[r]
			if lv and lv > H[k] + 0.01 then F[k], root[k] = lv, r end
		end
	end
	local front, done = {}, {}
	for r, s in pairs(spill) do front[#front + 1] = s; root[s] = root[s] or r; done[s] = true end
	table.sort(front)
	while #front > 0 do
		local nxt = {}
		for _, c in ipairs(front) do
			local fc = F[c] or level[root[c]]
			for d = 1, 8 do
				local nk = c + DJ[d] * Wf + DI[d]
				if F[nk] and not done[nk] and root[nk] == root[c] then
					done[nk] = true
					F[nk] = max(F[nk], fc + M.FALL)
					nxt[#nxt + 1] = nk
				end
			end
		end
		front = nxt
	end
	local fillMax = M.FILL_MAX * strength
	for k, f in pairs(F) do F[k] = min(f, H[k] + fillMax) end
	-- C: the scree surface falling at SCREE_SLOPE from every unfilled node into the filled ones (two chamfer sweeps
	-- each way): the fill rises against the walls as scree ramps, flat only in the middle
	local C = {}
	local d1, d2 = M.SCREE_SLOPE * 4, M.SCREE_SLOPE * 4 * 1.41421356
	for k, _ in pairs(F) do
		local v = -math.huge
		for d = 1, 8 do
			local nk = k + DJ[d] * Wf + DI[d]
			if not F[nk] then v = max(v, H[nk] - ((DI[d] ~= 0 and DJ[d] ~= 0) and d2 or d1)) end
		end
		C[k] = v
	end
	local function cval(k) return C[k] or (F[k] and -math.huge) or H[k] end
	for _ = 1, 2 do
		for j = 1, Hf - 2 do
			for i = 1, Wf - 2 do
				local k = j * Wf + i + 1
				if F[k] then
					C[k] = max(C[k], cval(k - 1) - d1, cval(k - Wf) - d1, cval(k - Wf - 1) - d2, cval(k - Wf + 1) - d2)
				end
			end
			tick(j)
		end
		for j = Hf - 2, 1, -1 do
			for i = Wf - 2, 1, -1 do
				local k = j * Wf + i + 1
				if F[k] then
					C[k] = max(C[k], cval(k + 1) - d1, cval(k + Wf) - d1, cval(k + Wf + 1) - d2, cval(k + Wf - 1) - d2)
				end
			end
			tick(j)
		end
	end
	-- the scree surface up to the fill's level at most (fills, never raises); where it does not reach, FILL_SHARE of
	-- the way (more with more scree; low hollows to the brim: no puddles)
	local share0 = min(1, M.FILL_SHARE * max(1, scree or 1))
	for k, f in pairs(F) do
		local fl = H[k] + (f - H[k]) * (f < M.LOW and 1 or share0)
		H[k] = max(H[k], min(f, max(C[k], fl)))
	end
end

return M
