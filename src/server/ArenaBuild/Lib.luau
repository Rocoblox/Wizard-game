--!nocheck
-- Shared helpers and palette for the arena generator (ARENA_PLAN.md, W-057).
-- Local coordinates: x = east, n = north, y = up, studs from the arena centre. World = ORIGIN + (x, y, -n).

local Lib = {}

Lib.ORIGIN = Vector3.new(0, 40, -800) -- keep equal to Config.Arena.Origin
Lib.CELL = 6
Lib.HALF = 150
Lib.SEED = 7.31
Lib.Y = { Meadow = 0, L1 = 10, Pond = 8, L2 = 22 }

-- stylized palette (bright day, saturated grass, lavender-grey stone, no pink)
Lib.C = {
	Grass = { Color3.fromRGB(118, 186, 64), Color3.fromRGB(104, 172, 58), Color3.fromRGB(134, 198, 76) },
	GrassTemple = { Color3.fromRGB(102, 172, 70), Color3.fromRGB(90, 158, 64), Color3.fromRGB(116, 184, 80) },
	GrassBamboo = { Color3.fromRGB(110, 178, 74), Color3.fromRGB(96, 164, 66), Color3.fromRGB(124, 190, 84) },
	GrassDark = Color3.fromRGB(82, 140, 52),
	Dirt = { Color3.fromRGB(150, 108, 74), Color3.fromRGB(132, 94, 64) },
	Sand = Color3.fromRGB(232, 214, 172),
	PondBed = Color3.fromRGB(96, 120, 120),
	Stone = {
		Color3.fromRGB(166, 158, 190),
		Color3.fromRGB(146, 138, 172),
		Color3.fromRGB(184, 176, 204),
		Color3.fromRGB(128, 122, 154),
	},
	StoneDark = Color3.fromRGB(104, 98, 128),
	StoneWarm = { Color3.fromRGB(198, 190, 176), Color3.fromRGB(180, 172, 160), Color3.fromRGB(212, 204, 190) },
	Concrete = {
		Color3.fromRGB(202, 200, 194),
		Color3.fromRGB(188, 186, 180),
		Color3.fromRGB(214, 212, 206),
		Color3.fromRGB(196, 192, 184),
	},
	Inlay = { Color3.fromRGB(46, 56, 82), Color3.fromRGB(40, 48, 72), Color3.fromRGB(54, 64, 92) },
	Grout = Color3.fromRGB(118, 116, 122),
	Wood = Color3.fromRGB(122, 76, 48),
	WoodDark = Color3.fromRGB(84, 52, 34),
	Plaster = Color3.fromRGB(236, 228, 210),
	Red = Color3.fromRGB(206, 48, 38),
	RedDark = Color3.fromRGB(160, 36, 30),
	Roof = Color3.fromRGB(56, 60, 78),
	Gold = Color3.fromRGB(222, 172, 72),
	Black = Color3.fromRGB(36, 34, 40),
	Pine = { Color3.fromRGB(52, 116, 64), Color3.fromRGB(42, 100, 56), Color3.fromRGB(66, 134, 74) },
	Maple = {
		Color3.fromRGB(222, 70, 38),
		Color3.fromRGB(238, 112, 44),
		Color3.fromRGB(198, 50, 34),
		Color3.fromRGB(246, 150, 58),
	},
	Leaf = { Color3.fromRGB(96, 170, 60), Color3.fromRGB(80, 152, 52), Color3.fromRGB(116, 186, 70) },
	Bamboo = { Color3.fromRGB(164, 198, 92), Color3.fromRGB(140, 180, 80) },
	BambooNode = Color3.fromRGB(112, 140, 62),
	Straw = Color3.fromRGB(214, 188, 120),
	Paper = Color3.fromRGB(252, 240, 216),
	Lamp = Color3.fromRGB(255, 214, 150),
	Water = Color3.fromRGB(80, 168, 210),
	Rune = Color3.fromRGB(111, 211, 255),
	Koi = { Color3.fromRGB(255, 130, 40), Color3.fromRGB(250, 246, 240) },
}

local M = Enum.Material
Lib.M = M

local rng = Random.new(20261212)
function Lib.reseed(s)
	rng = Random.new(s)
end
function Lib.r(a, b)
	return rng:NextNumber(a, b)
end
function Lib.ri(a, b)
	return rng:NextInteger(a, b)
end
function Lib.chance(p)
	return rng:NextNumber() < p
end
function Lib.pick(t)
	return t[rng:NextInteger(1, #t)]
end

function Lib.hash(i, j)
	return (math.noise(i * 0.37 + Lib.SEED, j * 0.37 - Lib.SEED, 0.5) + 1) / 2
end

-- a colour a little lighter or darker
function Lib.shade(c, amt)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + rng:NextNumber(-amt, amt), 0, 1))
end

local ORIGIN = Lib.ORIGIN
function Lib.W(x, y, n)
	return ORIGIN + Vector3.new(x, y, -n)
end
local W = Lib.W

-- CFrame at local point with turns in degrees: ry about up, rx and rz tilts
function Lib.cf(x, y, n, ry, rx, rz)
	return CFrame.new(W(x, y, n)) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

-- parts made so far; yields every few hundred so Studio stays responsive
local made = 0
function Lib.count()
	return made
end

-- opts: Collide=false, Shadow=false, Shape, Transparency, Class
function Lib.part(parent, name, size, cf, color, material, opts)
	local p = Instance.new(opts and opts.Class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts then
		if opts.Shape then
			p.Shape = opts.Shape
		end
		if opts.Collide == false then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
		if opts.Shadow == false then
			p.CastShadow = false
		end
		if opts.Transparency then
			p.Transparency = opts.Transparency
		end
	end
	if size.Magnitude < 3 then
		p.CastShadow = false
	end
	p.Parent = parent
	made += 1
	if made % 400 == 0 then
		task.wait()
	end
	return p
end

-- axis-aligned box from local min/max
function Lib.box(parent, name, x0, x1, y0, y1, n0, n1, color, material, opts)
	return Lib.part(
		parent,
		name,
		Vector3.new(x1 - x0, y1 - y0, n1 - n0),
		CFrame.new(W((x0 + x1) / 2, (y0 + y1) / 2, (n0 + n1) / 2)),
		color,
		material,
		opts
	)
end

-- box by local centre and size, turned ry degrees about up (plus optional tilts)
function Lib.at(parent, name, x, y, n, sx, sy, sn, color, material, ry, rx, rz, opts)
	return Lib.part(parent, name, Vector3.new(sx, sy, sn), Lib.cf(x, y, n, ry, rx, rz), color, material, opts)
end

-- a beam-like box from local point a to local point b (thickness w x h)
function Lib.beam(parent, name, a, b, w, h, color, material, opts)
	local wa, wb = W(a.X, a.Y, a.Z), W(b.X, b.Y, b.Z)
	local len = (wb - wa).Magnitude
	local cf = CFrame.lookAt((wa + wb) / 2, wb)
	return Lib.part(parent, name, Vector3.new(w, h, len), cf, color, material, opts)
end

-- vertical cylinder at local point (bottom y0, height h, diameter d)
function Lib.cyl(parent, name, x, y0, n, h, d, color, material, opts)
	local cf = CFrame.new(W(x, y0 + h / 2, n)) * CFrame.Angles(0, 0, math.rad(90))
	opts = opts or {}
	opts.Shape = Enum.PartType.Cylinder
	return Lib.part(parent, name, Vector3.new(h, d, d), cf, color, material, opts)
end

function Lib.ball(parent, name, x, y, n, d, color, material, opts)
	opts = opts or {}
	opts.Shape = Enum.PartType.Ball
	return Lib.part(parent, name, Vector3.new(d, d, d), CFrame.new(W(x, y, n)), color, material, opts)
end

function Lib.folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Lib.model(name, parent, attrs)
	local m = Instance.new("Model")
	m.Name = name
	if attrs then
		for k, v in attrs do
			m:SetAttribute(k, v)
		end
	end
	m.Parent = parent
	return m
end

return Lib
