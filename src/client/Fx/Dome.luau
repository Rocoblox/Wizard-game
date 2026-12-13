-- Dome look (Rare Technique, Orb + Wall, cast in Arcane, Source "Chest", pose "Dome"; Phase E wave 2).
-- "A bubble around you that stops spells for a moment" (Wizard Combo Spells §5 row 19; still an attack-slot spell,
-- W-034). Server: Forms/Dome + DeflectService (enemy spells coming from outside stop on its surface).
--
-- Charge (Charge.luau OWN -> Dome.charge): both hands drawn in to the chest, the Arcane charge forming in front of
--   the chest (white heart, cyan skin, ring cage).
-- Up (SpellStep "up"): the hands throw open; a star at the chest, a white ring races out over the floor to the
--   dome's edge, and the dome's frame (Blender TechDomeRibs: thin meridian and latitude ribs with diamonds where they
--   cross) surges up out of the floor in a fraction of a second: a thin white rib copy inside a see-through cyan one,
--   nothing solid, so you can see out (no glass bubble, no bright wall by the camera). A rune circle turns at its
--   foot, a thin ring marks its edge, a few motes drift up its surface, small panel glints flicker over it. It
--   moves with the caster and breathes from cyan toward navy.
-- Stop (SpellStep "stop", from DeflectService when it stops a spell): where the spell met it, a star, a thin ripple
--   ring lying on the surface, streak sparks thrown back toward the shooter; the whole frame flashes white once.
-- Down (SpellStep "down"): it thins and sinks back into the floor, a ring out, faceted splinters, a navy puff.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Dome = {}

local WHITE = Arcane.WHITE

type State = {
	caster: Model,
	root: BasePart,
	radius: number,
	ribs: MeshPart?,
	core: MeshPart?,
	tpl: Vector3?,
	edge: MeshPart?,
	motes: ParticleEmitter?,
	holder: BasePart,
	rise: number, -- 0..1 how far it has risen
	heat: number, -- 0..1 white flash
	lastFlash: number,
	alive: boolean,
	closing: boolean,
}
local domes: { [Instance]: State } = setmetatable({}, { __mode = "k" }) :: any

local function chest(char: Model, spellId: string): Vector3?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and root:IsA("BasePart") then
		return root.Position + root.CFrame.LookVector * 1.3 + Vector3.new(0, 0.6, 0)
	end
	return Common.castPoint(char, spellId)
end

local function feet(root: BasePart): Vector3
	return root.Position - Vector3.new(0, 3, 0)
end

-- ===== charge =====

function Dome.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, {
		size = 0.5,
		rings = 3,
		cage = 1.9,
		point = function(c: Model, _r: number)
			return chest(c, data.spell)
		end,
	})
end

-- ===== up =====

local function kill(s: State)
	if not s.alive then
		return
	end
	s.alive = false
	for _, p in ipairs({ s.ribs, s.core, s.edge } :: { any }) do
		if p then
			p:Destroy()
		end
	end
	if s.motes then
		s.motes.Enabled = false
	end
	Common.cleanup(s.holder, 1.5)
	if domes[s.caster] == s then
		domes[s.caster] = nil
	end
end

function Dome.up(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local radius: number = data.radius or 7
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local old = domes[char]
	if old then
		kill(old)
	end

	-- frame one: a star at the chest, a white ring racing out over the floor, a short light
	local c = chest(char, data.spell) or root.Position
	Kit.starFlash(c, el.Secondary, 8, 3)
	local base = feet(root)
	Arcane.ring(Mesh.up(base + Vector3.new(0, 0.12, 0), Vector3.yAxis), 1, radius, 0.22, WHITE, { thick = 2 })
	Arcane.shockRings(base, Vector3.yAxis, radius * 0.9, el, 0.3)
	Kit.floorLight(base, el.Light, math.min(radius * 1.8, 14), 1.4, time + 0.4, { budget = budget })
	Arcane.sigil(
		base,
		Vector3.yAxis,
		radius * 1.6,
		{ el = el, color = el.Secondary, life = time, spin = 0.5, alpha = 0.55 }
	)
	Common.sound("BlockUp", root)
	Common.sound("WallUp", root)

	local ribs = Arcane.neon("TechDomeRibs", el.Secondary, 0.55)
	local core = Arcane.neon("TechDomeRibs", WHITE, 0.8)
	local edge = Arcane.neon("RingThin", el.Secondary, 0.3)
	local holder = Common.anchor(CFrame.new(base), time + 3)
	holder.Size = Vector3.one * radius * 2
	local motes = Common.emitter(holder, {
		Texture = Common.Tex.Sparkle,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, 1.5, 0),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.6, 1),
		Rate = if lod >= 0.5 then 30 else 10,
	})
	local s: State = {
		caster = char,
		root = root,
		radius = radius,
		ribs = ribs,
		core = core,
		tpl = ribs and ribs.Size,
		edge = edge,
		motes = motes,
		holder = holder,
		rise = 0,
		heat = 0,
		lastFlash = 0,
		alive = true,
		closing = false,
	}
	domes[char] = s
	local edgeTpl = edge and edge.Size
	local nextGlint = 0
	Kit.every(function(dt, t)
		if not s.alive then
			return false
		end
		if not root.Parent or t > time + 2 then -- safety: no "down" came
			kill(s)
			return false
		end
		if not s.closing then
			s.rise = math.min(s.rise + dt / 0.18, 1)
		end
		s.heat = math.max(s.heat - dt / 0.15, 0)
		local rise = 1 - (1 - s.rise) ^ 3
		local p = feet(root)
		holder.CFrame = CFrame.new(p)
		local breath = 0.5 + 0.5 * math.sin(t * 2.6)
		if s.ribs and s.tpl then
			local tpl = s.tpl
			local sz = Vector3.new(tpl.X * radius, math.max(tpl.Y * radius * rise, 0.05), tpl.Z * radius)
			local cf = CFrame.new(p + Vector3.new(0, sz.Y / 2, 0)) * CFrame.Angles(0, t * 0.35, 0)
			s.ribs.Size = sz
			s.ribs.CFrame = cf
			s.ribs.Color = el.Secondary:Lerp(el.Primary:Lerp(el.Dark, 0.4), breath * 0.8):Lerp(WHITE, s.heat)
			s.ribs.Transparency = 0.5 + 0.15 * breath - 0.3 * s.heat
			if s.core then
				s.core.Size = sz * 0.995
				s.core.CFrame = cf
				s.core.Transparency = 0.8 + 0.1 * breath - 0.6 * s.heat
			end
		end
		if s.edge and edgeTpl then
			local k = radius / (edgeTpl.X / 2)
			s.edge.Size = Vector3.new(edgeTpl.X * k, edgeTpl.Y * 1.5, edgeTpl.Z * k)
			s.edge.CFrame = CFrame.new(p + Vector3.new(0, 0.1, 0))
			s.edge.Transparency = 0.3 + 0.3 * breath
		end
		-- small panel glints flickering over the frame
		nextGlint -= dt
		if nextGlint <= 0 and s.rise >= 1 and lod >= 0.5 then
			nextGlint = 0.12 + math.random() * 0.15
			local a = math.random() * math.pi * 2
			local e = math.random() * 1.2
			local n = Vector3.new(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
			Kit.starFlash(p + n * radius, el.Secondary, 1.4, 2, { pop = false, streak = false })
		end
		return true
	end)
end

-- ===== a spell stopped on it =====

function Dome.stop(data)
	local el = Common.element(data.spell)
	local s = domes[data.caster]
	local point: Vector3 = data.point
	local center = if s and s.root.Parent then s.root.Position else point
	local n = point - center
	n = if n.Magnitude > 1e-3 then n.Unit else Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	Kit.starFlash(point, el.Secondary, 4, 2)
	Arcane.ring(Mesh.up(point, n), 0.4, 2.6, 0.28, WHITE, { alpha = 0.1 })
	Arcane.ring(Mesh.up(point - n * 0.05, n), 0.6, 3.6, 0.36, el.Secondary, { alpha = 0.3 })
	local back = if typeof(data.from) == "Vector3" then (data.from - point) else n
	Kit.sparks(point, 14, {
		el = el,
		dir = if back.Magnitude > 1e-3 then back.Unit else n,
		spread = 55,
		speed = { 18, 40 },
		budget = budget,
	})
	if s and s.alive and os.clock() - s.lastFlash > 0.3 then
		s.lastFlash = os.clock()
		s.heat = 1 -- the frame flashes white once
	end
	Common.sound("Deflect", point)
end

-- ===== down =====

function Dome.down(data)
	local el = Common.element(data.spell)
	local s = domes[data.caster]
	if not s or not s.alive then
		return
	end
	s.closing = true
	local p = feet(s.root)
	local r = s.radius
	Arcane.ring(Mesh.up(p + Vector3.new(0, 0.1, 0), Vector3.yAxis), r, r * 1.4, 0.3, el.Secondary, { alpha = 0.2 })
	Arcane.shatter(
		p + Vector3.new(0, r * 0.7, 0),
		6,
		el,
		{ dir = Vector3.yAxis, spread = 1.4, speed = { 8, 18 }, scale = 0.6 }
	)
	Kit.flipBurst(
		p + Vector3.new(0, 1, 0),
		"SmokeRoll",
		4,
		Arcane.smoke(el.Dark, {
			Speed = NumberRange.new(2, 5),
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	Common.sound("CastFizzle", p)
	-- it sinks back into the floor and thins
	Kit.every(function(dt, _t)
		if not s.alive then
			return false
		end
		s.rise = math.max(s.rise - dt / 0.25, 0)
		if s.rise <= 0 then
			kill(s)
			return false
		end
		return true
	end)
end

-- Epic spells built on this Form with their own look (Epic pilot, Element techniques 2): every step goes to
-- Fx/<spell id>.luau (required on use: those modules never require this one)
local EPIC_OWN = { LightDome = true }
local epicMod: any = Dome
for _, step in ipairs({ "up", "stop", "down" }) do
	local base = epicMod[step]
	epicMod[step] = function(data, ...)
		if data and EPIC_OWN[data.spell] then
			local m = require(script.Parent:FindFirstChild(data.spell) :: ModuleScript) :: any
			return if m[step] then m[step](data, ...) else nil
		end
		return if base then base(data, ...) else nil
	end
end

return Dome
