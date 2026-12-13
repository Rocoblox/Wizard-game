--!nocheck
-- Ground: grass/dirt floor caps with colour patches, rock columns, stone-block cliff faces with grass lips
-- and hanging drips, the rocky underside, tall rock spires on the rim, grass tufts, pebbles and path stones.
-- The walking floor is never breakable (W-057: chips only, Phase 2 decides which chips).

local Lib = require(script.Parent.Lib)
local Layout = require(script.Parent.Layout)
local C, M, Y = Lib.C, Lib.M, Lib.Y
local CELL, HALF = Lib.CELL, Lib.HALF
local r, pick, shade, chance = Lib.r, Lib.pick, Lib.shade, Lib.chance

local Ground = {}

local function capInfo(c)
	if c.region == "Pond" then
		return C.PondBed, M.Sand, "pond"
	end
	local x, n = c.x, c.n
	local pal = c.region == "Temple" and C.GrassTemple or (c.region == "Bamboo" and C.GrassBamboo or C.Grass)
	local v = math.noise(x / 38, n / 38, 3.3)
	local idx = v < -0.18 and 2 or (v > 0.2 and 3 or 1)
	return pal[idx], M.Grass, c.region .. idx
end

-- merge equal neighbouring cells into rectangles; keyOf(c) -> string or nil, emit(i0, i1, j0, j1, c)
local function merge(keyOf, emit)
	local N = Layout.N
	local open = {}
	for j = 0, N do
		local seen = {}
		if j < N then
			local i = 0
			while i < N do
				local c = Layout.cell(i, j)
				local k = c and keyOf(c)
				if k then
					local i1 = i
					while i1 + 1 < N do
						local nx = Layout.cell(i1 + 1, j)
						if nx and keyOf(nx) == k then
							i1 += 1
						else
							break
						end
					end
					local rk = i .. ":" .. i1 .. ":" .. k
					seen[rk] = true
					if not open[rk] then
						open[rk] = { j0 = j, i0 = i, i1 = i1, c = c }
					end
					i = i1 + 1
				else
					i += 1
				end
			end
		end
		for rk, run in open do
			if not seen[rk] then
				emit(run.i0, run.i1, run.j0, j - 1, run.c)
				open[rk] = nil
			end
		end
	end
end

local function cellRect(i0, i1, j0, j1)
	return -HALF + i0 * CELL, -HALF + (i1 + 1) * CELL, -HALF + j0 * CELL, -HALF + (j1 + 1) * CELL
end

-- one exposed face of a cell: covered in stone blocks, with a grass lip on top
-- axis "x": plane x = p (face looks along +x if s = 1); axis "n": plane n = p
local function face(parent, axis, p, s, a0, a1, y0, y1, lipColor, withLip, big)
	local function put(t, y, w, h, o, depth, color, mat, ry)
		local x, n, sx, sn
		if axis == "x" then
			x, n, sx, sn = p + s * o, t, depth, w
		else
			x, n, sx, sn = t, p + s * o, w, depth
		end
		return Lib.at(parent, "Stone", x, y, n, sx, h, sn, color, mat, ry or 0)
	end
	local lipH = withLip and 1.3 or 0
	local y = y1 - lipH
	local row = 0
	while y > y0 + 0.4 do
		row += 1
		local h = math.min(big and r(3.5, 6.5) or r(2.2, 4.2), y - y0)
		if y - h - y0 < 1.2 then
			h = y - y0
		end
		local t = a0 - (row % 2 == 0 and r(0, 1) or 0)
		while t < a1 - 0.3 do
			local w = math.min(big and r(3, 6) or r(1.8, 3.8), a1 - t)
			if a1 - (t + w) < 1.2 then
				w = a1 - t
			end
			local prot = r(0.15, 0.85)
			local depth = 1.6 + prot
			local blk = put(
				t + w / 2,
				y - h / 2,
				w - 0.12,
				h - 0.12,
				prot - depth / 2,
				depth,
				shade(pick(C.Stone), 0.035),
				M.Slate,
				r(-2.5, 2.5)
			)
			-- edge chips (Phase 2): the top row of a cliff's detailed blocks can be knocked off; the rock column
			-- behind stays, so it never makes a hole and the floor above never breaks
			if not big and row == 1 then
				blk:SetAttribute("Toughness", 1)
			end
			t += w
		end
		y -= h
	end
	if withLip then
		put((a0 + a1) / 2, y1 - lipH / 2, a1 - a0 + 0.5, lipH, 0.15, 1.5, lipColor, M.Grass):SetAttribute(
			"Toughness",
			1
		)
		local drips = Lib.ri(0, 2)
		for _ = 1, drips do
			local w, h = r(1, 2.4), r(0.8, 2.2)
			put(r(a0 + 1, a1 - 1), y1 - lipH - h / 2 + 0.2, w, h, 0.45, 0.9, shade(C.GrassDark, 0.04), M.Grass):SetAttribute(
				"Toughness",
				1
			)
		end
	end
end

local function rock(parent, x, y, n, s, collide)
	return Lib.at(
		parent,
		"Pebble",
		x,
		y,
		n,
		s * r(0.8, 1.3),
		s * r(0.6, 1),
		s,
		shade(pick(C.Stone), 0.05),
		M.Slate,
		r(0, 360),
		r(-25, 25),
		r(-25, 25),
		collide == false and { Collide = false } or nil
	)
end

function Ground.build(arena)
	local f = Lib.folder("Ground", arena)
	local caps = Lib.folder("Floor", f)
	local cols = Lib.folder("Rock", f)
	-- cliff faces: their lips, drips and top blocks are breakable edge chips (each one on its own)
	local faces = Lib.model("Cliffs", f, { Breakable = true, PieceMode = "parts" })
	local under = Lib.folder("Underside", f)
	local deco = Lib.folder("GroundDetail", f)

	-- 1. floor caps (2 studs) with colour patches
	merge(function(c)
		local col, mat, k = capInfo(c)
		return c.top .. "|" .. k
	end, function(i0, i1, j0, j1, c)
		local x0, x1, n0, n1 = cellRect(i0, i1, j0, j1)
		local col, mat = capInfo(c)
		Lib.box(caps, "Floor_" .. c.region, x0, x1, c.top - 2, c.top, n0, n1, col, mat)
	end)
	-- 2. rock columns under the caps
	merge(function(c)
		return c.top .. "|" .. c.bottom
	end, function(i0, i1, j0, j1, c)
		local x0, x1, n0, n1 = cellRect(i0, i1, j0, j1)
		Lib.box(cols, "Rock", x0, x1, c.bottom, c.top - 2, n0, n1, C.Stone[2], M.Slate)
	end)
	task.wait()

	-- 3. cliff faces, lips, drips, pebbles at wall feet, underside chunks
	local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	for j = 0, Layout.N - 1 do
		for i = 0, Layout.N - 1 do
			local c = Layout.cell(i, j)
			if c then
				local capCol = capInfo(c)
				for _, d in dirs do
					local nb = Layout.cell(i + d[1], j + d[2])
					if not nb or nb.top < c.top then
						local axis = d[1] ~= 0 and "x" or "n"
						local s = d[1] ~= 0 and d[1] or d[2]
						local p = (axis == "x" and c.x or c.n) + s * CELL / 2
						local mid = axis == "x" and c.n or c.x
						-- the point just outside the face: skip faces that stairs or ramps lean on
						local ox = axis == "x" and p + s * 1.5 or mid
						local on = axis == "n" and p + s * 1.5 or mid
						if not Layout.inStairsOrRamp(ox, on, 0.5) then
							local y0 = nb and nb.top or math.max(c.bottom, c.top - 14)
							face(
								faces,
								axis,
								p,
								s,
								mid - CELL / 2,
								mid + CELL / 2,
								y0,
								c.top,
								capCol,
								c.region ~= "Pond"
							)
							if not nb and y0 > c.bottom + 1 then
								-- rest of the island edge, down to the underside: bigger, rougher blocks
								face(
									faces,
									axis,
									p,
									s,
									mid - CELL / 2,
									mid + CELL / 2,
									c.bottom,
									y0,
									capCol,
									false,
									true
								)
							end
							if nb and chance(0.45) then
								local px = axis == "x" and p + s * r(1, 2.5) or r(mid - 2.5, mid + 2.5)
								local pn = axis == "n" and p + s * r(1, 2.5) or r(mid - 2.5, mid + 2.5)
								if not Layout.blocked(px, pn, -1) then
									local sz = r(0.8, 2)
									rock(deco, px, nb.top + sz * 0.2, pn, sz, sz >= 1.4)
								end
							end
						end
					end
				end
				-- hanging rock under the island
				if chance(0.17) then
					local w, h = r(2.5, 5), r(4, 12)
					local hx, hn = c.x + r(-1.5, 1.5), c.n + r(-1.5, 1.5)
					Lib.at(
						under,
						"Hang",
						hx,
						c.bottom - h / 2 + 1,
						hn,
						w,
						h,
						w * r(0.8, 1.1),
						shade(C.StoneDark, 0.04),
						M.Slate,
						r(0, 90)
					)
					if chance(0.4) then
						local w2, h2 = w * 0.55, h * r(0.4, 0.7)
						Lib.at(
							under,
							"Hang",
							hx + r(-0.6, 0.6),
							c.bottom - h - h2 / 2 + 1.5,
							hn + r(-0.6, 0.6),
							w2,
							h2,
							w2,
							shade(C.StoneDark, 0.05),
							M.Slate,
							r(0, 90)
						)
					end
				end
			end
		end
	end
	task.wait()

	-- 4. tall rock spires on the rim
	local spires = Lib.folder("Spires", f)
	for _, deg in { 200, 335, 152, 30, 252, 292, 112 } do
		local a = math.rad(deg)
		local last
		for dist = 40, 170, 3 do
			local x, n = math.cos(a) * dist, math.sin(a) * dist
			local c = Layout.cellAtPos(x, n)
			if c then
				last = { x = x, n = n, c = c }
			elseif last then
				break
			end
		end
		if last then
			local x, n = last.x - math.cos(a) * 3, last.n - math.sin(a) * 3
			if not Layout.blocked(x, n, 6) then
				local c = last.c
				local m = Lib.model("RockSpire", spires, { Breakable = false })
				local s0 = r(9, 13)
				local H = r(16, 32)
				local y = c.bottom - 4
				local s = s0
				local cx, cn = x, n
				while y < c.top + H do
					local h = (y < c.top) and math.min(8, c.top - y) or r(4, 7)
					if y < c.top and h < 1 then
						h = c.top - y + 1
					end
					Lib.at(
						m,
						"Stone",
						cx,
						y + h / 2,
						cn,
						s,
						h,
						s * r(0.85, 1.05),
						shade(pick(C.Stone), 0.04),
						M.Slate,
						r(0, 90)
					)
					y += h
					if y > c.top then
						s *= r(0.84, 0.95)
						cx += r(-0.8, 0.8)
						cn += r(-0.8, 0.8)
					end
				end
				-- grass cap with drips
				Lib.at(m, "GrassTop", cx, y + 0.6, cn, s + 0.8, 1.2, s + 0.6, pick(C.Grass), M.Grass, r(0, 90))
				for _ = 1, 3 do
					Lib.at(
						m,
						"Drip",
						cx + r(-s / 2, s / 2),
						y - 0.4,
						cn + r(-s / 2, s / 2),
						r(1, 2.2),
						r(1, 2.4),
						r(1, 2.2),
						shade(C.GrassDark, 0.04),
						M.Grass,
						r(0, 90)
					)
				end
				m:SetAttribute("TopY", y + 1.2)
			end
		end
	end

	-- 5. grass tufts with a few flowers, and loose stones on the grass
	local tufts = Lib.folder("Tufts", deco)
	for j = 0, Layout.N - 1 do
		for i = 0, Layout.N - 1 do
			local c = Layout.cell(i, j)
			if c and c.region ~= "Pond" then
				local col, mat = capInfo(c)
				if mat == M.Grass and chance(0.22) then
					local x, n = c.x + r(-2.6, 2.6), c.n + r(-2.6, 2.6)
					if not Layout.blocked(x, n, -1) and c.edgeDist > 3 then
						local base = shade(col, 0.06)
						for b = 1, 3 do
							local h = r(1, 1.9)
							Lib.at(
								tufts,
								"Blade",
								x + r(-0.5, 0.5),
								c.top + h / 2 - 0.1,
								n + r(-0.5, 0.5),
								0.3,
								h,
								0.7,
								base,
								M.Grass,
								b * 60 + r(-20, 20),
								r(-14, 14),
								r(-14, 14),
								{ Collide = false, Shadow = false }
							)
						end
						if chance(0.14) then
							local fc = chance(0.5) and Color3.fromRGB(248, 246, 232) or Color3.fromRGB(250, 208, 76)
							Lib.at(
								tufts,
								"Flower",
								x,
								c.top + 1.6,
								n,
								0.5,
								0.5,
								0.5,
								fc,
								M.SmoothPlastic,
								r(0, 90),
								0,
								0,
								{ Collide = false, Shadow = false }
							)
						end
					end
				end
				if chance(0.05) then
					local x, n = c.x + r(-2.5, 2.5), c.n + r(-2.5, 2.5)
					if not Layout.blocked(x, n, -1) then
						local sz = r(0.6, 1.3)
						rock(deco, x, c.top + sz * 0.15, n, sz, false)
					end
				end
			end
		end
	end

	-- (no paths: owner removed them 2026-12-12)
	return f
end

return Ground
