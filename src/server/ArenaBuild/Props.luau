--!nocheck
-- Detailed props, all Models with Breakable = true and a Toughness (1 any hit, 2 medium, 3 big hits only),
-- used by the Phase 2 breaking system. Sizes are kept relative to an R15 avatar (~5 studs).

local Lib = require(script.Parent.Lib)
local Layout = require(script.Parent.Layout)
local C, M, Y = Lib.C, Lib.M, Lib.Y
local r, pick, shade, chance = Lib.r, Lib.pick, Lib.shade, Lib.chance
local V = Vector3.new

local Props = {}

local folder -- Arena.Props
local occupied = {} -- { x, n, rad } so scattered things keep clear of each other and of the big props

local function register(x, n, rad)
	table.insert(occupied, { x, n, rad })
end
local function isFree(x, n, rad)
	for _, o in occupied do
		if (o[1] - x) ^ 2 + (o[2] - n) ^ 2 < (o[3] + rad) ^ 2 then
			return false
		end
	end
	return true
end

local function newProp(kind, toughness)
	return Lib.model(kind, folder, { Breakable = true, Toughness = toughness })
end

-- object-space builder: X = east, Y = up, Z = south (the prop's front), turned `turn` degrees
local function frame(m, x, y, n, turn)
	local base = Lib.cf(x, y, n, turn or 0)
	local F = {}
	function F.put(name, ox, oy, oz, sx, sy, sz, color, mat, ry, rx, rz, opts)
		local cf = base
			* CFrame.new(ox, oy, oz)
			* CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
		return Lib.part(m, name, V(sx, sy, sz), cf, color, mat, opts)
	end
	function F.putCF(name, cfObj, size, color, mat, opts)
		return Lib.part(m, name, size, base * cfObj, color, mat, opts)
	end
	function F.cyl(name, ox, oy0, oz, h, d, color, mat, opts)
		opts = opts or {}
		opts.Shape = Enum.PartType.Cylinder
		local cf = base * CFrame.new(ox, oy0 + h / 2, oz) * CFrame.Angles(0, 0, math.rad(90))
		return Lib.part(m, name, V(h, d, d), cf, color, mat, opts)
	end
	function F.ball(name, ox, oy, oz, d, color, mat, opts)
		opts = opts or {}
		opts.Shape = Enum.PartType.Ball
		return Lib.part(m, name, V(d, d, d), base * CFrame.new(ox, oy, oz), color, mat, opts)
	end
	function F.beam(name, a, b, w, h, color, mat, opts)
		local wa, wb = base * a, base * b
		return Lib.part(m, name, V(w, h, (wb - wa).Magnitude), CFrame.lookAt((wa + wb) / 2, wb), color, mat, opts)
	end
	return F
end

-- local point helpers for trees (x, y, n as a Vector3)
local function dirFrom(tiltDeg, az)
	local t = math.rad(tiltDeg)
	return V(math.sin(t) * math.cos(az), math.cos(t), math.sin(t) * math.sin(az))
end
local function seg(m, a, d, len, w, color, mat)
	local b = a + d * len
	Lib.beam(m, "Wood", a - d * (w * 0.3), b, w, w, color, mat or M.Wood)
	return b
end
-- cluster of tilted cubes in an ellipsoid (blocky foliage)
local function crown(m, c, rx, ry, rn, count, colors, smin, smax, flat)
	for k = 1, count do
		local u = k == 1 and V(0, 0, 0) or V(r(-1, 1), r(-0.7, 1), r(-1, 1)).Unit * r(0.3, 1)
		local p = c + V(u.X * rx, u.Y * ry, u.Z * rn)
		local s = r(smin, smax)
		local sy = flat and s * r(0.28, 0.4) or s * r(0.75, 1)
		Lib.at(
			m,
			"Leaves",
			p.X,
			p.Y,
			p.Z,
			s,
			sy,
			s * r(0.8, 1.1),
			shade(pick(colors), 0.03),
			M.Grass,
			r(0, 90),
			flat and r(-6, 6) or r(-22, 22),
			flat and r(-6, 6) or r(-22, 22)
		)
	end
end

---------------------------------------------------------------------------------------------------
-- Trees and plants
---------------------------------------------------------------------------------------------------
local function pine(x, n, s)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	s = s or 1
	local m = newProp("Pine", 2)
	local az = r(0, math.pi * 2)
	local p = V(x, y - 0.5, n)
	local j1 = seg(m, p, dirFrom(r(6, 14), az), 4.5 * s, 2.6 * s, C.WoodDark)
	local j2 = seg(m, j1, dirFrom(r(2, 10), az + math.pi * r(0.7, 1.3)), 4 * s, 2.1 * s, C.WoodDark)
	local top = seg(m, j2, dirFrom(r(8, 16), az + r(-0.5, 0.5)), 3.4 * s, 1.7 * s, C.WoodDark)
	-- root flare
	for k = 1, 3 do
		local a = az + k * 2.1
		Lib.beam(
			m,
			"Root",
			p + V(0, 0.8 * s, 0),
			p + V(math.cos(a) * 2.2 * s, -0.2, math.sin(a) * 2.2 * s),
			1.1 * s,
			1.1 * s,
			C.WoodDark,
			M.Wood
		)
	end
	-- cloud pads: top plus two branches
	crown(m, top + V(0, 1 * s, 0), 2.2 * s, 0.6 * s, 2.2 * s, 4, C.Pine, 5 * s, 7.5 * s, true)
	crown(m, top + V(0, 2.6 * s, 0), 1.2 * s, 0.4 * s, 1.2 * s, 2, C.Pine, 3.5 * s, 5 * s, true)
	for k, j in { j1, j2 } do
		local a = az + math.pi * 0.66 * k + r(-0.3, 0.3)
		local len = (k == 1 and 5.5 or 4.2) * s
		local tip = seg(m, j, dirFrom(r(62, 72), a), len, 0.9 * s, C.WoodDark)
		crown(m, tip + V(0, 0.6 * s, 0), 1.6 * s, 0.4 * s, 1.6 * s, 3, C.Pine, 3.8 * s, 5.6 * s, true)
	end
	register(x, n, 4 * s)
end

local function maple(x, n, s)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	s = s or 1
	local m = newProp("Maple", 2)
	local az = r(0, math.pi * 2)
	local p = V(x, y - 0.5, n)
	local j1 = seg(m, p, dirFrom(r(3, 10), az), 4.2 * s, 1.9 * s, C.Wood)
	local top = seg(m, j1, dirFrom(r(4, 12), az + r(-1, 1)), 2.6 * s, 1.5 * s, C.Wood)
	for k = 1, 3 do
		local a = az + k * 2.09 + r(-0.3, 0.3)
		local tip = seg(m, top, dirFrom(r(32, 48), a), 3.6 * s, 0.85 * s, C.Wood)
		crown(m, tip + V(0, 1.2 * s, 0), 2 * s, 1.4 * s, 2 * s, 3, C.Maple, 2.8 * s, 4.2 * s)
	end
	crown(m, top + V(0, 4 * s, 0), 5.2 * s, 2.6 * s, 5.2 * s, 11, C.Maple, 3.2 * s, 5.2 * s)
	register(x, n, 5 * s)
end

-- big leaning broadleaf tree (bright green), the landmark trees of the Meadow
local function giantTree(x, n, s)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	s = s or 1
	local m = newProp("GiantTree", 3)
	local az = r(0, math.pi * 2)
	local p = V(x, y - 0.6, n)
	local tilt = r(12, 20)
	local a = p
	local joints = {}
	local widths = { 3.6, 3.1, 2.6, 2.1 }
	local lens = { 6, 5.5, 5, 4.5 }
	for k = 1, 4 do
		a = seg(m, a, dirFrom(tilt + r(-6, 6) - k * 2, az + r(-0.25, 0.25)), lens[k] * s, widths[k] * s, C.Wood)
		joints[k] = a
	end
	for k = 1, 4 do
		local ra = az + math.pi + k * 1.4
		Lib.beam(
			m,
			"Root",
			p + V(0, 1.4 * s, 0),
			p + V(math.cos(ra) * 3.6 * s, -0.4, math.sin(ra) * 3.6 * s),
			1.6 * s,
			1.4 * s,
			C.Wood,
			M.Wood
		)
	end
	crown(m, joints[4] + V(0, 3 * s, 0), 6 * s, 3.4 * s, 6 * s, 12, C.Leaf, 4.5 * s, 7.5 * s)
	for k, side in { 1, -1 } do
		local tip = seg(m, joints[2 + k - 1], dirFrom(r(48, 60), az + side * r(1.3, 1.9)), 6 * s, 1.3 * s, C.Wood)
		crown(m, tip + V(0, 1.6 * s, 0), 3.4 * s, 2.2 * s, 3.4 * s, 6, C.Leaf, 3.6 * s, 5.6 * s)
	end
	register(x, n, 8 * s)
end

local function bush(x, n, s, colors)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	s = s or 1
	local m = newProp("Bush", 1)
	crown(m, V(x, y + 1.1 * s, n), 2 * s, 0.8 * s, 2 * s, Lib.ri(5, 7), colors or C.Leaf, 1.8 * s, 3.2 * s)
	register(x, n, 2.5 * s)
end

local function bambooClump(x, n, count)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp("BambooClump", 1)
	for k = 1, count do
		local a = k * 2.399
		local rr = 0.8 + (k % 5) * 0.9
		local bx, bn = x + math.cos(a) * rr, n + math.sin(a) * rr
		local by = Layout.top(bx, bn) or y
		local h = r(18, 27)
		local d = dirFrom(r(0, 7), r(0, math.pi * 2))
		local base = V(bx, by - 0.3, bn)
		local top = base + d * h
		Lib.beam(m, "Stalk", base, top, 0.9, 0.9, shade(pick(C.Bamboo), 0.04), M.SmoothPlastic)
		for q = 1, 4 do
			local p = base + d * (h * q / 5)
			Lib.at(
				m,
				"Node",
				p.X,
				p.Y,
				p.Z,
				1.15,
				0.2,
				1.15,
				C.BambooNode,
				M.SmoothPlastic,
				0,
				0,
				0,
				{ Collide = false, Shadow = false }
			)
		end
		for q = 1, 3 do
			local p = top - d * r(0.5, 4)
			Lib.at(
				m,
				"Leaf",
				p.X,
				p.Y,
				p.Z,
				4.2,
				0.15,
				1.1,
				shade(pick(C.Leaf), 0.04),
				M.Grass,
				r(0, 360),
				0,
				r(-28, -10),
				{ Collide = false }
			)
		end
	end
	register(x, n, 4.5)
end

local function boulder(x, n, s)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	s = s or 1
	local m = newProp("Boulder", 2)
	local ry = r(0, 360)
	local sx, sy, sz = 5 * s, 3.6 * s, 4.4 * s
	Lib.at(m, "Rock", x, y + sy * 0.4, n, sx, sy, sz, shade(pick(C.Stone), 0.04), M.Slate, ry, r(-8, 8), r(-8, 8))
	Lib.at(
		m,
		"Moss",
		x + r(-0.4, 0.4) * s,
		y + sy * 0.9,
		n + r(-0.4, 0.4) * s,
		sx * 0.7,
		0.5,
		sz * 0.6,
		shade(C.GrassDark, 0.04),
		M.Grass,
		ry + r(-10, 10)
	)
	for k = 1, Lib.ri(2, 3) do
		local a = math.rad(ry + k * 120)
		local q = r(1.6, 2.6) * s
		Lib.at(
			m,
			"Rock",
			x + math.cos(a) * 2.6 * s,
			y + q * 0.35,
			n + math.sin(a) * 2.6 * s,
			q * 1.2,
			q,
			q,
			shade(pick(C.Stone), 0.05),
			M.Slate,
			r(0, 360),
			r(-20, 20),
			r(-20, 20)
		)
	end
	register(x, n, 3.5 * s)
end

-- low rock shelf you can climb onto (cover + a little height on the Meadow)
local function outcrop(x, n, w, d, h, turn)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp("Outcrop", 3)
	local F = frame(m, x, y, n, turn)
	F.put("Shelf", 0, h / 2, 0, w, h, d, shade(pick(C.Stone), 0.03), M.Slate)
	F.put("Step", w * 0.32, h * 0.3, d * 0.45, w * 0.42, h * 0.6, d * 0.42, shade(pick(C.Stone), 0.04), M.Slate, 6)
	F.put("Block", -w * 0.3, h + 0.9, -d * 0.1, w * 0.36, 1.8, d * 0.5, shade(pick(C.Stone), 0.04), M.Slate, -10)
	F.put("GrassTop", w * 0.1, h + 0.25, d * 0.15, w * 0.62, 0.5, d * 0.55, pick(C.Grass), M.Grass, 4)
	F.put("Drip", w * 0.1, h - 0.6, d * 0.42, 2, 1.6, 0.8, shade(C.GrassDark, 0.04), M.Grass)
	register(x, n, math.max(w, d) / 2 + 1)
end

---------------------------------------------------------------------------------------------------
-- Japanese structures
---------------------------------------------------------------------------------------------------
local function torii(x, n, w, h, turn, name, big)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp(name or "Torii", big and 3 or 2)
	m:SetAttribute("BreakSound", "PropBreakWood") -- painted wood, though built from smooth plastic
	local F = frame(m, x, y, n, turn)
	local pw = math.max(1.1, w / 11)
	for sx = -1, 1, 2 do
		F.cyl("Pillar", sx * w / 2, 0, 0, h, pw, C.Red, M.SmoothPlastic)
		F.cyl("Kamaki", sx * w / 2, 0, 0, 1.4, pw + 0.45, C.Black, M.SmoothPlastic)
	end
	local nukiY = h * 0.76
	F.put("Nuki", 0, nukiY, 0, w + pw * 2.8, pw * 0.6, pw * 0.55, C.Red, M.SmoothPlastic)
	F.put("Gakuzuka", 0, (nukiY + h) / 2, 0, pw * 0.6, h - nukiY, pw * 0.5, C.Red, M.SmoothPlastic)
	-- kasagi (top beam) with upturned ends: red lower beam, black top
	local mid = w + pw * 1.6
	local endL = pw * 2.4
	F.put("Shimaki", 0, h + pw * 0.3, 0, mid, pw * 0.55, pw * 0.9, C.Red, M.SmoothPlastic)
	F.put("Kasagi", 0, h + pw * 0.82, 0, mid, pw * 0.5, pw * 1.1, C.Black, M.SmoothPlastic)
	for sx = -1, 1, 2 do
		local ex = sx * (mid / 2 + endL / 2 - 0.15)
		F.putCF(
			"ShimakiEnd",
			CFrame.new(ex, h + pw * 0.42, 0) * CFrame.Angles(0, 0, math.rad(sx * 9)),
			V(endL, pw * 0.55, pw * 0.9),
			C.Red,
			M.SmoothPlastic
		)
		F.putCF(
			"KasagiEnd",
			CFrame.new(ex, h + pw * 0.98, 0) * CFrame.Angles(0, 0, math.rad(sx * 9)),
			V(endL, pw * 0.5, pw * 1.1),
			C.Black,
			M.SmoothPlastic
		)
	end
	if big then
		F.put("PlaqueBack", 0, (nukiY + h) / 2, -pw * 0.35, pw * 2.4, pw * 2.9, 0.25, C.Gold, M.Metal)
		F.put("Plaque", 0, (nukiY + h) / 2, -pw * 0.5, pw * 2, pw * 2.5, 0.25, C.Black, M.SmoothPlastic)
		-- shimenawa rope with paper zigzags
		F.put("Rope", 0, h * 0.6, 0, w - pw, 0.8, 0.8, C.Straw, M.Fabric, 0, 0, 0, { Shape = Enum.PartType.Cylinder })
		for k = -2, 2 do
			if k ~= 0 then
				F.put(
					"Shide",
					k * w * 0.16,
					h * 0.6 - 1,
					0,
					0.6,
					1.4,
					0.08,
					C.Paper,
					M.SmoothPlastic,
					0,
					0,
					(k % 2 == 0) and 10 or -10,
					{ Collide = false }
				)
			end
		end
	end
	register(x, n, w / 2 + 1)
	return m
end

local function bridge(x0, x1, n, deckY)
	local m = newProp("PondBridge", 2)
	local segs = 10
	local RISE = 3.5
	local function at(t)
		return x0 + (x1 - x0) * t, deckY + math.sin(t * math.pi) * RISE
	end
	local posts = {}
	for k = 0, segs do
		local px, py = at(k / segs)
		posts[k] = { px, py }
	end
	for k = 0, segs - 1 do
		local a, b = posts[k], posts[k + 1]
		Lib.beam(m, "Deck", V(a[1], a[2] - 0.4, n), V(b[1], b[2] - 0.4, n), 6, 0.8, C.Wood, M.WoodPlanks)
	end
	for k = 0, segs do
		local p = posts[k]
		for side = -1, 1, 2 do
			local pn = n + side * 2.85
			Lib.at(m, "Post", p[1], p[2] + 1.4, pn, 0.55, 2.8, 0.55, C.Red, M.SmoothPlastic)
			if k == 0 or k == segs then
				Lib.ball(m, "Giboshi", p[1], p[2] + 3.1, pn, 0.8, C.Gold, M.Metal)
			end
			if k < segs then
				local q = posts[k + 1]
				Lib.beam(
					m,
					"Rail",
					V(p[1], p[2] + 2.7, pn),
					V(q[1], q[2] + 2.7, pn),
					0.35,
					0.35,
					C.Red,
					M.SmoothPlastic
				)
				Lib.beam(
					m,
					"RailLow",
					V(p[1], p[2] + 1.4, pn),
					V(q[1], q[2] + 1.4, pn),
					0.22,
					0.22,
					C.Red,
					M.SmoothPlastic,
					{ Collide = false }
				)
			end
		end
	end
	for _, t in { 0.32, 0.68 } do
		local px, py = at(t)
		for side = -1, 1, 2 do
			Lib.cyl(m, "Pier", px, Y.Pond - 0.5, n + side * 2, py - Y.Pond, 0.9, C.WoodDark, M.Wood)
		end
	end
	register((x0 + x1) / 2, n, 4)
end

local function pond(x, n, rad, bridgeN)
	local m = Lib.model("KoiPond", folder, { Breakable = false })
	local water = Lib.part(
		m,
		"Water",
		V(0.4, rad * 2 - 0.5, rad * 2 - 0.5),
		CFrame.new(Lib.W(x, Y.Pond + 1.5, n)) * CFrame.Angles(0, 0, math.rad(90)),
		C.Water,
		M.Glass,
		{ Shape = Enum.PartType.Cylinder, Collide = false, Transparency = 0.3, Shadow = false }
	)
	water.CanQuery = false
	-- curb stones around the edge, a gap where the bridge lands
	for k = 0, 39 do
		local a = k / 40 * math.pi * 2
		local cx, cn = x + math.cos(a) * (rad + 0.4), n + math.sin(a) * (rad + 0.4)
		if math.abs(cn - bridgeN) > 3.8 then
			Lib.at(
				m,
				"Curb",
				cx,
				Y.L1 + 0.1,
				cn,
				1.8,
				r(0.8, 1.3),
				r(2.6, 3.2),
				shade(pick(C.Stone), 0.04),
				M.Slate,
				math.deg(a) + r(-6, 6)
			)
		end
	end
	for k = 1, 10 do
		local a, d = r(0, math.pi * 2), r(3, rad - 3)
		local px, pn = x + math.cos(a) * d, n + math.sin(a) * d
		if math.abs(pn - bridgeN) > 4 then
			Lib.part(
				m,
				"LilyPad",
				V(0.12, r(1.4, 2.2), r(1.4, 2.2)),
				CFrame.new(Lib.W(px, Y.Pond + 1.75, pn)) * CFrame.Angles(0, 0, math.rad(90)),
				shade(C.Leaf[2], 0.04),
				M.SmoothPlastic,
				{ Shape = Enum.PartType.Cylinder, Collide = false, Shadow = false }
			)
			if chance(0.35) then
				Lib.at(
					m,
					"LilyFlower",
					px + 0.3,
					Y.Pond + 1.95,
					pn,
					0.5,
					0.35,
					0.5,
					C.Paper,
					M.SmoothPlastic,
					45,
					0,
					0,
					{ Collide = false }
				)
			end
		end
	end
	for k = 1, 7 do
		local a, d = r(0, math.pi * 2), r(3, rad - 4)
		Lib.at(
			m,
			"Koi",
			x + math.cos(a) * d,
			Y.Pond + 0.9,
			n + math.sin(a) * d,
			1.5,
			0.35,
			0.55,
			C.Koi[(k % 2) + 1],
			M.SmoothPlastic,
			r(0, 360),
			0,
			0,
			{ Collide = false }
		)
	end
	register(x, n, rad + 1)
end

local function zenGarden(x, n)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = Lib.model("ZenGarden", folder, { Breakable = false }) -- raked sand stays
	local F = frame(m, x, y, n, 0)
	local W, D = 26, 16
	F.put("Sand", 0, 0.15, 0, W, 0.3, D, C.Sand, M.Sand)
	for k = 0, 12 do
		F.put(
			"Rake",
			0,
			0.32,
			-D / 2 + 1 + k * 1.15,
			W - 1.2,
			0.05,
			0.22,
			shade(C.Sand, 0.0):Lerp(C.StoneWarm[2], 0.35),
			M.Sand,
			0,
			0,
			0,
			{ Collide = false, Shadow = false }
		)
	end
	for sx = -1, 1, 2 do
		F.put("Curb", sx * (W / 2 + 0.5), 0.35, 0, 1, 0.7, D + 2, shade(C.StoneDark, 0.03), M.Slate)
		F.put("Curb", 0, 0.35, sx * (D / 2 + 0.5), W, 0.7, 1, shade(C.StoneDark, 0.03), M.Slate)
	end
	local stones = { { -6, 2, 3.2, 4.4 }, { 5, -3, 2.4, 2.6 }, { 8, 3.5, 2, 3.8 } }
	for _, st in stones do
		F.put(
			"Stone",
			st[1],
			st[4] / 2,
			st[2],
			st[3],
			st[4],
			st[3] * 0.8,
			shade(C.StoneDark, 0.04),
			M.Slate,
			r(0, 90),
			r(-6, 6),
			r(-6, 6)
		)
		F.put(
			"Moss",
			st[1],
			0.35,
			st[2],
			st[3] + 2,
			0.12,
			st[3] * 0.8 + 2,
			shade(C.GrassDark, 0.04),
			M.Grass,
			r(0, 90),
			0,
			0,
			{ Collide = false }
		)
	end
	register(x, n, 15)
end

local function taiko(x, n, turn)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp("TaikoDrum", 1)
	local F = frame(m, x, y, n, turn)
	for sx = -1, 1, 2 do
		F.beam("Leg", V(sx * 1.6, 0, 1.2), V(sx * 1.2, 3.2, 0), 0.4, 0.4, C.WoodDark, M.Wood)
		F.beam("Leg", V(sx * 1.6, 0, -1.2), V(sx * 1.2, 3.2, 0), 0.4, 0.4, C.WoodDark, M.Wood)
	end
	F.put("Drum", 0, 3.6, 0, 2.6, 3.4, 3.4, C.RedDark, M.Wood, 0, 0, 0, { Shape = Enum.PartType.Cylinder })
	for sx = -1, 1, 2 do
		F.put("Skin", sx * 1.32, 3.6, 0, 0.1, 3.1, 3.1, C.Paper, M.Fabric, 0, 0, 0, { Shape = Enum.PartType.Cylinder })
	end
	register(x, n, 3)
end

local function hokora(x, n, turn)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp("Hokora", 2)
	local F = frame(m, x, y, n, turn)
	F.put("Base", 0, 0.5, 0, 4, 1, 3.6, shade(C.StoneDark, 0.03), M.Slate)
	F.put("Body", 0, 2.2, 0, 2.8, 2.4, 2.4, shade(C.StoneWarm[2], 0.03), M.Slate)
	F.put("Door", 0, 2.1, 1.22, 1.2, 1.6, 0.1, C.Black, M.SmoothPlastic)
	F.put("Roof", 0, 3.7, 0, 4, 0.6, 3.6, shade(C.Roof, 0.02), M.Slate)
	F.put("RoofTop", 0, 4.2, 0, 2.6, 0.5, 2.2, shade(C.Roof, 0.02), M.Slate)
	F.put(
		"Rope",
		0,
		3.25,
		1.3,
		3,
		0.35,
		0.35,
		C.Straw,
		M.Fabric,
		0,
		0,
		0,
		{ Shape = Enum.PartType.Cylinder, Collide = false }
	)
	register(x, n, 3)
end

local function stoneBasin(x, n)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp("StoneBasin", 1)
	local F = frame(m, x, y, n, r(0, 90))
	F.put("Basin", 0, 0.8, 0, 2.6, 1.6, 2.6, shade(C.StoneDark, 0.03), M.Slate)
	F.put("Water", 0, 1.62, 0, 1.8, 0.05, 1.8, C.Water, M.Glass, 0, 0, 0, { Collide = false })
	F.beam("Spout", V(-2.2, 2.4, 0), V(-0.4, 1.9, 0), 0.35, 0.35, pick(C.Bamboo), M.SmoothPlastic)
	F.cyl("SpoutPost", -2.4, 0, 0, 2.6, 0.5, pick(C.Bamboo), M.SmoothPlastic)
	register(x, n, 2.5)
end

local function ruinWall(x0, x1, n)
	-- breaks block by block (owner 2026-12-12: the wall used to vanish whole): a punch knocks out a few blocks
	local m = newProp("RuinWall", 2)
	m:SetAttribute("PieceMode", "parts")
	local k = 0
	for x = x0, x1, 3.2 do
		k += 1
		local y = Layout.top(x, n)
		if y then
			local h = 2 + (k * 5 % 7) * 0.9
			for row = 0, math.floor(h / 1.6) do
				local yy = y + row * 1.6 + 0.8
				if yy < y + h then
					Lib.at(
						m,
						"Block",
						x + r(-0.3, 0.3) + (row % 2) * 0.8,
						yy,
						n + r(-0.2, 0.2),
						3.1,
						1.55,
						2.4,
						shade(pick(C.StoneWarm), 0.04),
						M.Slate,
						r(-3, 3)
					):SetAttribute("Toughness", 1)
				end
			end
			if chance(0.5) then
				Lib.at(m, "Moss", x, y + h + 0.1, n, 2.6, 0.3, 2.2, shade(C.GrassDark, 0.04), M.Grass, r(-5, 5))
					:SetAttribute("Toughness", 1)
			end
		end
	end
	register((x0 + x1) / 2, n, (x1 - x0) / 2)
end

---------------------------------------------------------------------------------------------------
-- Arrival shrine and islets
---------------------------------------------------------------------------------------------------
local function arrival(arena)
	local f = Lib.folder("Arrival", arena)
	local x, n = 0, -112
	local y = Layout.top(x, n) or 0
	Lib.box(f, "ArrivalPlatform", -12, 12, y, y + 1, -119, -105, shade(pick(C.Stone), 0.02), M.Slate)
	Lib.box(f, "ArrivalStep", -8, 8, y, y + 0.5, -105, -103.5, shade(C.StoneWarm[2], 0.02), M.Slate)
	Lib.box(f, "ArrivalCurb", -12.6, 12.6, y - 0.5, y + 1.3, -119.6, -118.4, shade(C.StoneDark, 0.02), M.Slate)
	local spot = Lib.at(f, "ArrivalPoint", x, y + 4, n, 4, 1, 4, C.Rune, M.Neon, 0, 0, 0, { Collide = false })
	spot.Transparency = 1
	spot:SetAttribute("Note", "Players arrive here (test button now, hub portal later)")
	register(x, n, 13)
end

-- a loose hedge of rocks and bushes along the whole island rim, so a hit near the edge doesn't throw you straight
-- off (owner 2026-12-12). Low enough to jump over, breakable like every other prop (Phase 2).
local function rimBarrier()
	local saved = folder
	folder = Lib.folder("RimBarrier", saved)
	local steps = 210
	for k = 0, steps - 1 do
		local a = k / steps * math.pi * 2 + r(-0.004, 0.004)
		local ca, sa = math.cos(a), math.sin(a)
		-- march in from outside until the ground is at least 3.5 studs inside the island edge
		for rad = 160, 60, -1 do
			local x, n = ca * rad, sa * rad
			local c = Layout.cellAtPos(x, n)
			if c and c.edgeDist > 3.5 and c.region ~= "Pond" then
				local cc = Layout.cellAtPos(x + ca * 3, n + sa * 3) -- rim must be flat out to the edge
				if
					not Layout.inStairsOrRamp(x, n, 2)
					and not Layout.inPlaza(x, n, 4)
					and (not cc or cc.top == c.top)
				then
					x, n = x + r(-0.6, 0.6), n + r(-0.6, 0.6)
					local roll = Lib.r(0, 1)
					if roll < 0.45 then
						boulder(x, n, r(0.75, 1.15))
					elseif roll < 0.85 then
						bush(x, n, r(1.4, 1.9), chance(0.2) and C.Maple or C.Leaf)
					else
						boulder(x, n, r(0.6, 0.8))
						bush(x - sa * 2, n + ca * 2, r(1.2, 1.5), C.Leaf)
					end
				end
				break
			end
		end
		if k % 30 == 0 then
			task.wait()
		end
	end
	folder = saved
end

-- big sacred rock wrapped in a shimenawa rope with paper zigzags (the Temple Plateau's centrepiece)
local function sacredRock(x, n)
	local y = Layout.top(x, n)
	if not y then
		return
	end
	local m = newProp("SacredRock", 3)
	local F = frame(m, x, y, n, 15)
	-- low stone ring around it
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		F.put(
			"Ring",
			math.cos(a) * 10,
			0.3,
			math.sin(a) * 10,
			3.6,
			0.6,
			1.6,
			shade(pick(C.StoneWarm), 0.04),
			M.Slate,
			-math.deg(a) + 90
		)
	end
	F.put("Rock", 0, 4.2, 0, 10, 8.4, 8, shade(C.Stone[2], 0.02), M.Slate, 0, 6, -4)
	F.put("Rock", 1.2, 9, -0.5, 7, 4, 6, shade(C.Stone[1], 0.02), M.Slate, 25, -8, 6)
	F.put("Rock", -1, 11.8, 0.4, 4, 2.6, 3.6, shade(C.Stone[3], 0.02), M.Slate, -15, 10, 4)
	F.put("Rock", 4.6, 1.6, 3.4, 4, 3.2, 3.4, shade(C.Stone[4], 0.03), M.Slate, 40, 0, 12)
	F.put("Rock", -5, 1.3, -3, 3.4, 2.6, 3, shade(C.Stone[2], 0.03), M.Slate, -30, 8, 0)
	F.put("Moss", 0.5, 11.1, -0.3, 6, 0.6, 5, shade(C.GrassDark, 0.04), M.Grass, 25, -8, 6)
	-- the rope: thick straw segments around the rock's waist, tassels and paper shide at the front
	local ropeY, rx, rz = 7.2, 5.6, 4.6
	local pts = {}
	for k = 0, 16 do
		local a = k / 16 * math.pi * 2
		table.insert(pts, V(math.cos(a) * rx, ropeY + math.sin(a * 2) * 0.25, math.sin(a) * rz))
	end
	for k = 1, #pts - 1 do
		F.beam("Rope", pts[k], pts[k + 1], 1.1, 1.1, C.Straw, M.Fabric)
	end
	for _, ox in { -2.4, 0, 2.4 } do
		F.put("Tassel", ox, ropeY - 1.4, rz + 0.5, 0.5, 2, 0.5, C.Straw, M.Fabric, 0, 0, 0, { Collide = false })
	end
	for _, ox in { -3.6, -1.2, 1.2, 3.6 } do
		F.put(
			"Shide",
			ox,
			ropeY - 1.3,
			rz + 0.65,
			0.7,
			1.6,
			0.08,
			C.Paper,
			M.SmoothPlastic,
			0,
			0,
			(ox > 0) and 10 or -10,
			{ Collide = false }
		)
	end
	register(x, n, 11)
end

---------------------------------------------------------------------------------------------------
-- placement
---------------------------------------------------------------------------------------------------
-- scatter `count` things over the given regions, keeping them off walk space and away from each other
local function scatter(regions, count, rad, edgeMin, fn)
	local placed, tries = 0, 0
	local set = {}
	for _, g in regions do
		set[g] = true
	end
	while placed < count and tries < count * 60 do
		tries += 1
		local x, n = r(-145, 145), r(-145, 145)
		local c = Layout.cellAtPos(x, n)
		if
			c
			and set[c.region]
			and c.edgeDist > edgeMin
			and not Layout.blocked(x, n, rad * 0.6)
			and isFree(x, n, rad)
		then
			-- all cells under the footprint must be the same height (no trees hanging over a cliff)
			local ok = true
			for _, o in { { rad, 0 }, { -rad, 0 }, { 0, rad }, { 0, -rad } } do
				if Layout.top(x + o[1] * 0.6, n + o[2] * 0.6) ~= c.top then
					ok = false
				end
			end
			if ok then
				fn(x, n)
				placed += 1
			end
		end
	end
	return placed
end

function Props.build(arena)
	folder = Lib.folder("Props", arena)
	table.clear(occupied)
	-- the fight floor and its pillars stay clear
	register(Layout.Plaza.x, Layout.Plaza.n, Layout.Plaza.r + 8)

	-- Temple Plateau: great torii at the top of the Grand Stairs, sacred rock behind it
	torii(0, 61, 18, 16, 0, "GreatTorii", true)
	sacredRock(0, 98)
	taiko(28, 92, 0)

	-- Pond Garden
	pond(-96, 6, 18, 6)
	bridge(-118, -74, 6, Y.L1)
	zenGarden(-100, -28)
	stoneBasin(-82, -14)

	-- Bamboo Rocks
	ruinWall(56, 75, -47) -- stops short of the East Ramp top (x 80+)
	hokora(112, 30, 200)
	boulder(102, -18, 1.3) -- off the East Stairs -> Bamboo temple route
	boulder(110, -38, 1.1)

	-- Meadow
	arrival(arena)
	giantTree(-34, 30, 1.15)
	giantTree(36, 32, 1.1)
	giantTree(-72, -104, 1)
	outcrop(-62, -86, 14, 10, 5, 12)
	outcrop(66, -94, 12, 10, 6, -18)
	task.wait()

	rimBarrier()
	task.wait()

	-- scattered trees, bamboo, bushes and boulders
	scatter({ "Temple" }, 9, 5, 8, function(x, n)
		pine(x, n, r(0.9, 1.2))
	end)
	scatter({ "Temple" }, 4, 5, 8, function(x, n)
		maple(x, n, r(0.9, 1.1))
	end)
	scatter({ "Garden" }, 6, 5, 7, function(x, n)
		maple(x, n, r(0.85, 1.15))
	end)
	scatter({ "Garden" }, 3, 5, 7, function(x, n)
		pine(x, n, r(0.85, 1.1))
	end)
	scatter({ "Bamboo" }, 10, 5, 5, function(x, n)
		bambooClump(x, n, Lib.ri(8, 13))
	end)
	scatter({ "Bamboo" }, 2, 5, 7, function(x, n)
		maple(x, n, r(0.9, 1.05))
	end)
	scatter({ "Meadow" }, 6, 5, 8, function(x, n)
		pine(x, n, r(0.9, 1.25))
	end)
	scatter({ "Meadow" }, 6, 5, 8, function(x, n)
		maple(x, n, r(0.9, 1.25))
	end)
	scatter({ "Meadow", "Garden", "Temple", "Bamboo" }, 46, 2.6, 4, function(x, n)
		local colors = chance(0.25) and C.Maple or C.Leaf
		bush(x, n, r(0.8, 1.25), colors)
	end)
	scatter({ "Meadow", "Bamboo", "Temple" }, 9, 3.5, 5, function(x, n)
		boulder(x, n, r(0.6, 1.1))
	end)
	return folder
end

return Props
