--!nocheck
-- The fight floor (owner request 2026-12-12): an octagon of cut stone in the middle of the Meadow carrying a
-- massive carved symbol, like an anime battleground seal. Rings of granite separated by deep cut grooves,
-- some cuts glowing cyan (the hub spawn pad's colour). Japanese motifs, from the middle out:
--   mitsudomoe (three swirling commas) on a dark medallion
--   a six-point star with asanoha-style lines (hemp-leaf pattern)
--   a band of twelve carved kanji-like glyphs
--   an outer band of seal ticks, with notches pointing at the eight pillars
-- Cracks run across the stone. Eight carved pillars stand around the octagon.

local Lib = require(script.Parent.Lib)
local Layout = require(script.Parent.Layout)
local C, M = Lib.C, Lib.M
local r, pick, shade, chance = Lib.r, Lib.pick, Lib.shade, Lib.chance
local V = Vector3.new

local Plaza = {}

local GRANITE = { Color3.fromRGB(184, 182, 176), Color3.fromRGB(170, 168, 162), Color3.fromRGB(196, 194, 188) }
local GRANITE_MID = Color3.fromRGB(156, 154, 150)
local BASE = Color3.fromRGB(132, 130, 128)
local GROOVE = Color3.fromRGB(46, 48, 56)
local INLAY = Color3.fromRGB(38, 44, 62)
local GLOW = C.Rune
local IRON = Color3.fromRGB(44, 44, 50)

local P, y0, f
local function W(x, y, n)
	return Lib.W(P.x + x, y0 + y, P.n + n) -- local to the plaza centre
end

-- flat horizontal disc (a cylinder standing up), top at `top`
local function disc(name, R, top, color, mat)
	local cf = CFrame.new(W(0, top - 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return Lib.part(f, name, V(1, R * 2, R * 2), cf, color, mat, { Shape = Enum.PartType.Cylinder })
end

-- the surface height at distance d from the centre (set while the rings are laid)
local bands = {}
local function topAt(d)
	local best = 0.3
	for _, b in bands do
		if d <= b.R then
			best = math.max(best, b.top)
		end
	end
	return best
end

-- a carved line from (ax, an) to (bx, bn) (plaza-local), lying on the stone; glow = neon cut
local function line(name, ax, an, bx, bn, w, color, mat, lift)
	local mx, mn = (ax + bx) / 2, (an + bn) / 2
	local d = math.sqrt(mx * mx + mn * mn)
	local top = math.max(topAt(math.sqrt(ax * ax + an * an)), topAt(d), topAt(math.sqrt(bx * bx + bn * bn)))
	local wa, wb = W(ax, top + (lift or 0.02), an), W(bx, top + (lift or 0.02), bn)
	local len = (wb - wa).Magnitude
	if len < 0.05 then
		return
	end
	return Lib.part(
		f,
		name,
		V(w, 0.05, len + w * 0.3),
		CFrame.lookAt((wa + wb) / 2, wb),
		color,
		mat,
		{ Collide = false, Shadow = false }
	)
end
local function polar(rad, deg)
	local a = math.rad(deg)
	return math.cos(a) * rad, math.sin(a) * rad
end
-- a glowing cut: neon core inside a wider dark groove
local function glowCut(ax, an, bx, bn, w)
	line("Groove", ax, an, bx, bn, w * 2.4, GROOVE, M.SmoothPlastic, 0.015)
	line("Glow", ax, an, bx, bn, w, GLOW, M.Neon, 0.03)
end

-- exact octagon slab (flat side distance rr): the union of four rectangles turned 0/45/90/135 degrees
local function octagon(name, rr, top, thick, color, mat)
	local a = rr * math.tan(math.rad(22.5))
	for k = 0, 3 do
		Lib.part(
			f,
			name,
			V(rr * 2, thick, a * 2),
			CFrame.new(W(0, top - thick / 2, 0)) * CFrame.Angles(0, math.rad(k * 45), 0),
			color,
			mat
		)
	end
end

-- one tomoe (comma): round head plus a tail that sweeps round and thins out
local function tomoe(baseDeg, top)
	local hx, hn = polar(2.7, baseDeg)
	local head = Lib.part(
		f,
		"TomoeHead",
		V(0.06, 3.6, 3.6),
		CFrame.new(W(hx, top + 0.03, hn)) * CFrame.Angles(0, 0, math.rad(90)),
		GLOW,
		M.Neon,
		{ Shape = Enum.PartType.Cylinder, Collide = false, Shadow = false }
	)
	local steps = 12
	local prevx, prevn = hx, hn
	for k = 1, steps do
		local t = k / steps
		local deg = baseDeg + t * 150
		local rad = 2.7 + t * 3.6
		local x, n = polar(rad, deg)
		local w = 3.2 * (1 - t) + 0.35
		line("TomoeTail", prevx, prevn, x, n, w, GLOW, M.Neon, 0.03)
		prevx, prevn = x, n
	end
	return head
end

-- a kanji-like glyph carved into a cell of the glyph band (strokes from a small fixed set)
local STROKES = {
	{ { -1, 1 }, { 1, 1 } },
	{ { -1, 0 }, { 1, 0 } },
	{ { -1, -1 }, { 1, -1 } },
	{ { -1, 1 }, { -1, -1 } },
	{ { 0, 1.2 }, { 0, -1.2 } },
	{ { 1, 1 }, { 1, -1 } },
	{ { -1, 1 }, { 0.2, -0.2 } },
	{ { 1, 1 }, { -0.4, -1.1 } },
	{ { 0, 0 }, { 1, -1.2 } },
	{ { -0.6, 0.4 }, { 0.6, 0.4 } },
	{ { -0.3, 1.3 }, { 0.1, 0.9 } },
	{ { 0.5, -0.4 }, { 0.9, -0.8 } },
	{ { -1.1, -0.5 }, { -0.5, -0.5 } },
	{ { 0.4, 0.6 }, { 0.4, -0.4 } },
	{ { -0.8, -0.2 }, { -0.2, -1.2 } },
}
local function glyph(centerDeg, rad, seed)
	local rng = Random.new(seed)
	local count = rng:NextInteger(5, 7)
	local used = {}
	local scale = 1.15
	for _ = 1, count do
		local s = STROKES[rng:NextInteger(1, #STROKES)]
		if not used[s] then
			used[s] = true
			-- glyph-local (u = tangent, v = radial) -> plaza-local
			local function map(p)
				local a = math.rad(centerDeg)
				local tx, tn = -math.sin(a), math.cos(a)
				local rx, rn = math.cos(a), math.sin(a)
				return rx * (rad + p[2] * scale) + tx * p[1] * scale, rn * (rad + p[2] * scale) + tn * p[1] * scale
			end
			local ax, an = map(s[1])
			local bx, bn = map(s[2])
			line("Glyph", ax, an, bx, bn, 0.42, GROOVE, M.SmoothPlastic)
		end
	end
end

-- jagged crack across the stone
local function crack(startRad, startDeg, steps)
	local x, n = polar(startRad, startDeg)
	local heading = math.rad(startDeg + 180 + r(-50, 50))
	for _ = 1, steps do
		heading += math.rad(r(-40, 40))
		local len = r(1.2, 2.6)
		local nx, nn = x + math.cos(heading) * len, n + math.sin(heading) * len
		line("Crack", x, n, nx, nn, r(0.08, 0.16), GROOVE, M.SmoothPlastic, 0.012)
		x, n = nx, nn
	end
end

---------------------------------------------------------------------------------------------------
-- pillars
---------------------------------------------------------------------------------------------------
-- Smooth round pillar shaped like a tall stone lantern (owner: "more detailed and smooth, not blocky"):
-- stepped round plinth, iron collar with gold rings, marble shaft with four glowing inlaid lines and a straw
-- shimenawa rope, flared capital, an open light chamber with a glowing orb between four slim posts,
-- a wide round roof and a jewel finial (hoju).
local MARBLE = Color3.fromRGB(226, 224, 220)
local MARBLE_DARK = Color3.fromRGB(196, 194, 192)
local GOLD = Color3.fromRGB(214, 172, 84)
local ROOF = Color3.fromRGB(40, 42, 52)

local function pillar(parent, px, pn, faceDeg)
	local m = Lib.model("ArenaPillar", parent, { Breakable = true, Toughness = 3 })
	local base = CFrame.new(W(px, 0, pn)) * CFrame.Angles(0, math.rad(faceDeg), 0)
	local Y90 = CFrame.Angles(0, 0, math.rad(90))
	-- vertical cylinder: bottom at y0, height h, diameter d
	local function cyl(name, y0c, h, d, color, mat, opts)
		opts = opts or {}
		opts.Shape = Enum.PartType.Cylinder
		return Lib.part(m, name, V(h, d, d), base * CFrame.new(0, y0c + h / 2, 0) * Y90, color, mat, opts)
	end
	local function ball(name, x, yy, z, d, color, mat, opts)
		opts = opts or {}
		opts.Shape = Enum.PartType.Ball
		return Lib.part(m, name, V(d, d, d), base * CFrame.new(x, yy, z), color, mat, opts)
	end
	local deco = { Collide = false }

	-- plinth: three round steps, each with a thin dark lip
	cyl("Plinth", 0, 0.7, 6.6, shade(C.StoneDark, 0.02), M.Slate)
	cyl("PlinthLip", 0.7, 0.08, 6.3, GROOVE, M.SmoothPlastic, { Collide = false })
	cyl("Plinth", 0.7, 0.6, 5.6, MARBLE_DARK, M.Marble)
	cyl("Plinth", 1.3, 0.4, 4.6, MARBLE, M.Marble)
	-- glowing ring set into the top step
	cyl("PlinthGlow", 1.7, 0.06, 4.0, GLOW, M.Neon, { Collide = false })
	cyl("PlinthInner", 1.7, 0.08, 3.7, MARBLE, M.Marble, { Collide = false })

	-- lower collar: iron drum between gold rings
	cyl("GoldRing", 1.7, 0.2, 3.9, GOLD, M.Metal)
	cyl("Collar", 1.9, 1.0, 3.6, IRON, M.Metal)
	cyl("GoldRing", 2.9, 0.2, 3.9, GOLD, M.Metal)
	-- studs round the collar
	for k = 0, 11 do
		local a = math.rad(k * 30)
		ball("Stud", math.cos(a) * 1.8, 2.4, math.sin(a) * 1.8, 0.32, GOLD, M.Metal, { Collide = false })
	end

	-- shaft: smooth marble with a slight taper (two drums), four glowing inlaid lines
	cyl("Shaft", 3.1, 5, 3.0, MARBLE, M.Marble)
	cyl("Shaft", 8.1, 4.2, 2.8, MARBLE, M.Marble)
	cyl("ShaftJoint", 8.0, 0.2, 3.05, MARBLE_DARK, M.Marble)
	for k = 0, 3 do
		local a = k * 90 + 45
		local cfL = base * CFrame.Angles(0, math.rad(a), 0)
		-- one line per drum (lower drum radius 1.5, upper 1.4)
		for _, d in { { 5.6, 4.4, 1.5 }, { 10.2, 3.6, 1.4 } } do
			local yy, h, rr = d[1], d[2], d[3]
			Lib.part(
				m,
				"InlayGroove",
				V(0.42, h, 0.1),
				cfL * CFrame.new(0, yy, -(rr + 0.02)),
				GROOVE,
				M.SmoothPlastic,
				deco
			)
			Lib.part(m, "Inlay", V(0.16, h - 0.4, 0.1), cfL * CFrame.new(0, yy, -(rr + 0.05)), GLOW, M.Neon, deco)
		end
		ball("InlayDot", math.sin(math.rad(a)) * -1.42, 12.15, math.cos(math.rad(a)) * -1.42, 0.34, GLOW, M.Neon, deco)
	end
	-- front seal: glowing disc with a dark ring, facing the fight floor
	local sealCF = base * CFrame.new(0, 5.2, 1.5)
	Lib.part(
		m,
		"SealRing",
		V(0.08, 1.5, 1.5),
		sealCF * CFrame.Angles(0, math.rad(90), 0),
		GROOVE,
		M.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, Collide = false }
	)
	Lib.part(
		m,
		"Seal",
		V(0.1, 1.0, 1.0),
		sealCF * CFrame.new(0, 0, 0.02) * CFrame.Angles(0, math.rad(90), 0),
		GLOW,
		M.Neon,
		{ Shape = Enum.PartType.Cylinder, Collide = false }
	)

	-- shimenawa: thick round straw rope, a twist band, tassels and paper zigzags at the front
	local ropeY = 9.6
	cyl("Rope", ropeY - 0.45, 0.9, 3.5, C.Straw, M.Fabric, { Collide = false })
	cyl(
		"RopeTwist",
		ropeY - 0.12,
		0.24,
		3.62,
		C.Straw:Lerp(Color3.new(0.55, 0.45, 0.25), 0.35),
		M.Fabric,
		{ Collide = false }
	)
	for _, ox in { -0.75, 0, 0.75 } do
		local len = 1.1 + math.abs(ox) * 0.5
		Lib.part(
			m,
			"Tassel",
			V(len, 0.32, 0.32),
			base * CFrame.new(ox, ropeY - 0.45 - len / 2, 1.72) * Y90,
			C.Straw,
			M.Fabric,
			{ Shape = Enum.PartType.Cylinder, Collide = false }
		)
	end
	for _, ox in { -1.25, 1.25 } do
		local sx = ox > 0 and 1 or -1
		Lib.part(
			m,
			"Shide",
			V(0.45, 0.55, 0.05),
			base * CFrame.new(ox, ropeY - 0.8, 1.7),
			C.Paper,
			M.SmoothPlastic,
			deco
		)
		Lib.part(
			m,
			"Shide",
			V(0.45, 0.55, 0.05),
			base * CFrame.new(ox + sx * 0.2, ropeY - 1.3, 1.7),
			C.Paper,
			M.SmoothPlastic,
			deco
		)
		Lib.part(
			m,
			"Shide",
			V(0.45, 0.55, 0.05),
			base * CFrame.new(ox, ropeY - 1.8, 1.7),
			C.Paper,
			M.SmoothPlastic,
			deco
		)
	end

	-- upper collar and flared capital
	cyl("GoldRing", 12.3, 0.2, 3.2, GOLD, M.Metal)
	cyl("Collar", 12.5, 0.6, 3.1, IRON, M.Metal)
	cyl("Capital", 13.1, 0.4, 3.6, MARBLE_DARK, M.Marble)
	cyl("Capital", 13.5, 0.4, 4.3, MARBLE, M.Marble)
	cyl("Capital", 13.9, 0.3, 4.9, MARBLE_DARK, M.Marble)
	cyl("CapitalGlow", 14.2, 0.06, 4.5, GLOW, M.Neon, { Collide = false })

	-- light chamber: four slim posts, glowing orb in a glass shell, small gold rings on the posts
	for k = 0, 3 do
		local a = math.rad(k * 90 + 45)
		local x, z = math.cos(a) * 1.75, math.sin(a) * 1.75
		Lib.part(
			m,
			"Post",
			V(3.2, 0.42, 0.42),
			base * CFrame.new(x, 15.8, z) * Y90,
			MARBLE,
			M.Marble,
			{ Shape = Enum.PartType.Cylinder }
		)
		Lib.part(
			m,
			"PostRing",
			V(0.16, 0.56, 0.56),
			base * CFrame.new(x, 14.5, z) * Y90,
			GOLD,
			M.Metal,
			{ Shape = Enum.PartType.Cylinder, Collide = false }
		)
		Lib.part(
			m,
			"PostRing",
			V(0.16, 0.56, 0.56),
			base * CFrame.new(x, 17.1, z) * Y90,
			GOLD,
			M.Metal,
			{ Shape = Enum.PartType.Cylinder, Collide = false }
		)
	end
	ball("Orb", 0, 15.8, 0, 1.3, GLOW, M.Neon, deco)
	ball("OrbShell", 0, 15.8, 0, 2.1, Color3.fromRGB(180, 236, 255), M.Glass, { Collide = false, Transparency = 0.55 })
	-- a ring of small glowing beads orbiting the orb, tilted
	local tilt = base * CFrame.new(0, 15.8, 0) * CFrame.Angles(math.rad(18), 0, math.rad(12))
	for k = 0, 13 do
		local a = math.rad(k * (360 / 14))
		Lib.part(
			m,
			"Bead",
			V(0.22, 0.22, 0.22),
			tilt * CFrame.new(math.cos(a) * 1.35, 0, math.sin(a) * 1.35),
			GLOW,
			M.Neon,
			{ Shape = Enum.PartType.Ball, Collide = false }
		)
	end
	local light = Instance.new("PointLight")
	light.Color = GLOW
	light.Range = 12
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = m:FindFirstChild("Orb")

	-- roof: wide dark disc, a stepped smaller disc, gold rim, jewel finial
	cyl("RoofUnder", 17.4, 0.12, 5.2, GOLD, M.Metal)
	cyl("Roof", 17.52, 0.4, 5.8, ROOF, M.Slate)
	cyl("Roof", 17.92, 0.35, 4.4, ROOF, M.Slate)
	cyl("Roof", 18.27, 0.3, 2.8, ROOF, M.Slate)
	-- small upturned tips round the roof edge
	for k = 0, 7 do
		local a = math.rad(k * 45 + 22.5)
		ball("RoofTip", math.cos(a) * 2.85, 17.95, math.sin(a) * 2.85, 0.45, GOLD, M.Metal, deco)
	end
	cyl("FinialBase", 18.57, 0.3, 1.2, GOLD, M.Metal)
	ball("Finial", 0, 19.3, 0, 1.2, GOLD, M.Metal)
	Lib.part(
		m,
		"FinialTip",
		V(0.8, 0.3, 0.3),
		base * CFrame.new(0, 20.1, 0) * Y90,
		GOLD,
		M.Metal,
		{ Shape = Enum.PartType.Cylinder, Collide = false }
	)
	return m
end

---------------------------------------------------------------------------------------------------
function Plaza.build(arena)
	P = Layout.Plaza
	y0 = Layout.top(P.x, P.n) or 0
	f = Lib.model("FightFloor", arena, { Breakable = false })
	table.clear(bands)
	local RR = P.r - 2 -- stone inside the curb

	-- 1. octagon base stone (shows in the corners outside the big circle)
	octagon("Base", RR, 0.3, 1.2, BASE, M.Slate)

	-- 2. rings: each disc covers the one before, leaving a ring of the outer colour
	local rings = {
		{ 29.6, GROOVE, M.SmoothPlastic },
		{ 29.0, GRANITE[1], M.Slate }, -- outer seal band
		{ 26.5, GROOVE, M.SmoothPlastic },
		{ 26.25, GLOW, M.Neon },
		{ 25.95, GROOVE, M.SmoothPlastic },
		{ 25.7, GRANITE_MID, M.Slate }, -- glyph band
		{ 20.7, GROOVE, M.SmoothPlastic },
		{ 20.45, GLOW, M.Neon },
		{ 20.15, GROOVE, M.SmoothPlastic },
		{ 19.9, GRANITE[3], M.Slate }, -- star field
		{ 8.5, GROOVE, M.SmoothPlastic },
		{ 8.2, GLOW, M.Neon },
		{ 7.9, GROOVE, M.SmoothPlastic },
		{ 7.6, INLAY, M.Basalt }, -- medallion
	}
	local top = 0.33
	for _, rg in rings do
		disc("Ring", rg[1], top, rg[2], rg[3])
		table.insert(bands, { R = rg[1], top = top })
		top += 0.02
	end
	local centreTop = top - 0.02
	task.wait()

	-- 3. corner cuts toward each pillar, in the base stone outside the circle
	for k = 0, 7 do
		local deg = k * 45 + 22.5
		local ax, an = polar(29.8, deg)
		local bx, bn = polar(RR / math.cos(math.rad(22.5)) - 1, deg)
		glowCut(ax, an, bx, bn, 0.3)
		for _, side in { -1, 1 } do
			local cx, cn = polar(30.6, deg + side * 4)
			local dx, dn = polar(RR / math.cos(math.rad(22.5)) - 1.6, deg + side * 2)
			line("Groove", cx, cn, dx, dn, 0.25, GROOVE, M.SmoothPlastic)
		end
	end

	-- 4. outer seal band: 72 ticks, a joint every 10 degrees, notches at the pillars
	for k = 0, 71 do
		local deg = k * 5
		local long = k % 3 == 0
		local ax, an = polar(29.0 - (long and 1.4 or 0.8), deg)
		local bx, bn = polar(28.9, deg)
		line("Tick", ax, an, bx, bn, long and 0.28 or 0.18, GROOVE, M.SmoothPlastic)
	end
	for k = 0, 7 do
		local deg = k * 45 + 22.5
		local x, n = polar(27.7, deg)
		local cf = CFrame.new(W(x, topAt(27.7) + 0.03, n)) * CFrame.Angles(0, math.rad(-deg) + math.rad(45), 0)
		Lib.part(f, "Notch", V(1.3, 0.05, 1.3), cf, GLOW, M.Neon, { Collide = false, Shadow = false })
		Lib.part(
			f,
			"NotchGroove",
			V(2.1, 0.04, 2.1),
			cf - V(0, 0.01, 0),
			GROOVE,
			M.SmoothPlastic,
			{ Collide = false, Shadow = false }
		)
	end

	-- 5. glyph band: 12 cells split by radial cuts, one carved glyph per cell
	for k = 0, 11 do
		local deg = k * 30
		local ax, an = polar(20.8, deg)
		local bx, bn = polar(25.6, deg)
		line("Divider", ax, an, bx, bn, 0.38, GROOVE, M.SmoothPlastic)
		glyph(deg + 15, 23.2, 7000 + k)
	end

	-- 6. star field: a six-point star of glowing cuts, asanoha lines and small diamonds in the notches
	local R = 19.2
	for tri = 0, 1 do
		for e = 0, 2 do
			local d1 = 90 + tri * 60 + e * 120
			local d2 = d1 + 120
			local ax, an = polar(R, d1)
			local bx, bn = polar(R, d2)
			glowCut(ax, an, bx, bn, 0.38)
		end
	end
	for k = 0, 5 do
		local deg = 30 + k * 60
		-- star point -> medallion ring
		local ax, an = polar(R - 0.6, deg)
		local bx, bn = polar(8.7, deg)
		line("Asanoha", ax, an, bx, bn, 0.32, GROOVE, M.SmoothPlastic)
		-- inner hexagon corner -> neighbouring star points (hemp-leaf pattern)
		local hx, hn = polar(R / math.sqrt(3), deg + 30)
		for _, side in { -30, 30 } do
			local sx, sn = polar(R - 0.6, deg + 30 + side)
			line("Asanoha", hx, hn, sx, sn, 0.22, GROOVE, M.SmoothPlastic)
		end
		local mx, mn = polar(8.7, deg + 30)
		line("Asanoha", hx, hn, mx, mn, 0.22, GROOVE, M.SmoothPlastic)
		-- diamond in the notch between two star points
		local dx, dn = polar(16.6, deg + 30)
		local cf = CFrame.new(W(dx, topAt(16.6) + 0.03, dn)) * CFrame.Angles(0, math.rad(-(deg + 30)) + math.rad(45), 0)
		Lib.part(f, "Diamond", V(1.2, 0.05, 1.2), cf, GLOW, M.Neon, { Collide = false, Shadow = false })
		Lib.part(
			f,
			"DiamondGroove",
			V(2, 0.04, 2),
			cf - V(0, 0.01, 0),
			GROOVE,
			M.SmoothPlastic,
			{ Collide = false, Shadow = false }
		)
	end

	-- 7. medallion: mitsudomoe
	for k = 0, 2 do
		tomoe(90 + k * 120, centreTop)
	end
	Lib.part(
		f,
		"Pupil",
		V(0.06, 1.2, 1.2),
		CFrame.new(W(0, centreTop + 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		INLAY,
		M.Basalt,
		{ Shape = Enum.PartType.Cylinder, Collide = false, Shadow = false }
	)

	-- 8. cracks and a few chips
	for _ = 1, 9 do
		crack(r(9, 29), r(0, 360), Lib.ri(4, 7))
	end
	task.wait()

	-- 9. curb: 8 stone segments around the edge, rough apron outside
	local side = 2 * P.r * math.tan(math.rad(22.5))
	for k = 0, 7 do
		local a = math.rad(k * 45)
		local cx, cn = math.cos(a) * (P.r - 1), math.sin(a) * (P.r - 1)
		local yaw = math.deg(a)
		Lib.part(
			f,
			"Curb",
			V(2, 0.9, side + 1.2),
			CFrame.new(W(cx, 0.35, cn)) * CFrame.Angles(0, math.rad(yaw), 0),
			shade(C.StoneDark, 0.03),
			M.Slate
		)
		local ax, an = math.cos(a) * (P.r + 1.2), math.sin(a) * (P.r + 1.2)
		Lib.part(
			f,
			"Apron",
			V(2.6, 0.3, side + 2.2),
			CFrame.new(W(ax, 0.05, an)) * CFrame.Angles(0, math.rad(yaw), 0),
			shade(pick(C.Stone), 0.03),
			M.Slate,
			{ Collide = false }
		)
	end

	-- 10. eight pillars at the corners, facing the centre
	local pillars = Lib.folder("Pillars", f)
	for k = 0, 7 do
		local deg = k * 45 + 22.5
		local vr = (P.r + 1.8) / math.cos(math.rad(22.5))
		local px, pn = polar(vr, deg)
		-- face the centre: object +Z toward (-px, -pn) in plaza-local terms (world Z = -n)
		local wdx, wdz = -px, pn
		local faceDeg = math.deg(math.atan2(wdx, wdz))
		pillar(pillars, px, pn, faceDeg)
	end

	f:SetAttribute("TopY", y0 + centreTop)
	return f
end

return Plaza
