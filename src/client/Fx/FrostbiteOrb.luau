-- Frostbite Orb look (Epic wave 3, Frost + Shadow + Orb = an Orb made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Bolt.luau (Look Orb, Explode) + Forms/FrostbiteMist.luau option Mist, Shape "cloud"
-- (SpellStep "mist" = the Rare's mist stands where it burst, "bite" = it bites whoever stays in it). Colours: Config
-- Elements.Frostbite; family pieces in Fx/FrostbiteKit.luau. Its own shape (W-038): a slow, swollen ball of churning
-- cold darkness with shards of ice circling inside it, leaving a falling trail of frost.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteOrb": both hands held apart at the chest, cupping a growing ball, leaning back; then
--            both arms heave it forward) cold darkness gathers between the palms and swells, frost drawn in.
--   release  a cold star, a puff of dark breath, a thin pale ring off the hands.
--   flight   a ball of navy mist churning round a small dark heart, a pale ice rim of frost mist round its edge, a
--            faint cold-blue glow inside it, four ice shards circling through it, frost glints and thin dark mist
--            falling off behind; the floor under it frosts over as it passes.
--   impact   a big cold blast (size ~1.4): a short world dim (0.12 s), a pale star, dark mist thrown out
--            (see-through), ice chips, a thin pale ring to the blast radius, frost cracks.
--   mist     (Mist "cloud") the Rare's mist stands where it burst for Mist.Duration s: low rolling dark mist with a
--            pale rim, frost glints, wisps, a dim cold light, and frost needles crusting up out of the ground more
--            and more the longer it stands; whoever stays in it is bitten (needles crust on them, more each bite).
--            Then it drains away and the needles pop one by one.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), mist /
-- bite (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteOrb = {}

local BALL = 3.2 -- studs across

local function between(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return rh.Position:Lerp(lh.Position, 0.5)
	end
	return Common.castPoint(char, spellId)
end

function FrostbiteOrb.charge(data, windUp: number)
	return FK.charge(data, windUp, {
		size = 1.8,
		where = function()
			return between(data.caster, data.spell)
		end,
	})
end

function FrostbiteOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	FK.star(origin, el, 5)
	Kit.flipBurst(
		origin,
		"SmokeRoll",
		3,
		FK.mist(el, {
			Speed = NumberRange.new(4, 9),
			Drag = 5,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 3.4 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		{ budget = budget }
	)
	Mesh.play("RingThin", {
		cf = Mesh.along(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(4, 0.2, 4),
		time = 0.25,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.25, 1 },
	})
	Common.sound("OrbCast", origin)
	Common.sound("CloudCast", origin)
end

-- the shards circling inside the ball, per ball
local shardsOf: { [Instance]: { any } } = setmetatable({}, { __mode = "k" }) :: any
local edges: { [Instance]: BasePart } = setmetatable({}, { __mode = "k" }) :: any

function FrostbiteOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * BALL * 0.22,
		Color = Color3.fromRGB(8, 10, 20),
		Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(origin),
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	-- the faint cold-blue glow inside it (so the dark reads as cold, not as a black blob)
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(BALL * 1.1),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 24,
		ZOffset = -0.6,
	})
	-- the ball: navy mist churning round the heart (locked, so it stays a ball; see-through at the edge)
	Common.emitter(
		att,
		FK.mist(el, {
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 36 * math.max(lod, 0.5),
			Size = Common.nseq({ { 0, BALL * 0.55 }, { 0.5, BALL * 0.7 }, { 1, BALL * 0.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.05 }, { 0.8, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-120, 120),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	-- the pale ice rim round its edge (frost mist on the surface of an invisible ball the size of the orb)
	local edge = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * BALL * 0.85,
		CFrame = CFrame.new(origin),
		Transparency = 1,
	})
	edge.Parent = heart
	Common.emitter(
		edge,
		FK.rim(el, {
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = 22 * math.max(lod, 0.5),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.4 } }),
			Speed = NumberRange.new(0.2, 0.5),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	edges[heart] = edge
	-- the trail: thin dark mist and frost glints falling off behind
	Common.emitter(
		att,
		FK.mist(el, {
			Rate = 20 * math.max(lod, 0.5),
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -2.5, 0),
			Size = Common.nseq({ { 0, BALL * 0.6 }, { 1, BALL * 1.1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
			ZOffset = -1,
		})
	)
	Common.emitter(
		att,
		FK.glints(el, {
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 30 * lod,
			Speed = NumberRange.new(0.5, 2),
			Acceleration = Vector3.new(0, -8, 0),
			Lifetime = NumberRange.new(0.4, 0.7),
		})
	)
	-- four ice shards circling through it
	local shards = {}
	if lod >= 0.4 then
		for i = 1, if lod >= 0.75 then 4 else 2 do
			local c = Frost.crystal("CrystalShardC", CFrame.new(origin), 0.9 + math.random() * 0.3, 1.1)
			if c then
				Frost.grow(c, { lavender = false })
				table.insert(shards, { c = c, a = i / 4 * math.pi * 2, tilt = (math.random() - 0.5) * 1.2 })
			end
		end
	end
	shardsOf[heart] = shards
	Common.light(heart, el.Light, 10, 0.9)
	return heart
end

function FrostbiteOrb.step(entry, pos: Vector3, _dir: Vector3, dt: number)
	local heart = entry.core
	local t = os.clock()
	heart.CFrame = CFrame.new(pos)
	local edge = edges[heart]
	if edge then
		edge.CFrame = heart.CFrame
	end
	heart.Size = Vector3.one * BALL * 0.22 * (1 + math.sin(t * 7) * 0.08)
	for _, s in ipairs(shardsOf[heart] or {}) do
		local a = s.a + t * 4.5
		local off = CFrame.Angles(s.tilt, a, 0) * Vector3.new(BALL * 0.38, 0, 0)
		local tangent = CFrame.Angles(s.tilt, a, 0) * Vector3.new(0, 0, -1)
		if s.c.part.Parent then
			s.c.setBase(Mesh.along(pos + off, tangent, a))
		end
	end
	-- the floor under it frosts over as it passes
	entry.frostIn = (entry.frostIn or 0) - dt
	if entry.frostIn <= 0 then
		entry.frostIn = 0.12
		local g = Kit.findGround(pos, Vector3.yAxis, 7)
		if g then
			Frost.frostSheet(g.position, g.normal, 3.5, 1.6, entry.el)
		end
	end
end

local function dropShards(heart: Instance, el)
	local list = {}
	for _, s in ipairs(shardsOf[heart] or {}) do
		table.insert(list, s.c)
	end
	shardsOf[heart] = nil
	if #list > 0 then
		Frost.popInOrder(list, 0.015, el, nil, 0.04)
	end
end

function FrostbiteOrb.stop(entry, data)
	local heart = entry.core
	heart.Transparency = 1
	for _, c in ipairs(heart:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		end
	end
	dropShards(heart, Common.element(data.spell))
	Common.cleanup(heart, 0.9)
end

function FrostbiteOrb.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, FK.OVERLAY, 0.35)
	end
end

function FrostbiteOrb.impact(data, el, _entry)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local _, spell = Common.element(data.spell)
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local r: number = (spell.Explode and spell.Explode.Radius) or 10
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	FK.burst(point, n, el, budget, { size = 1.4, victim = data.victim, chips = 5 })
	local g = Kit.findGround(point + n, Vector3.yAxis, 8)
	if g then
		Mesh.play("RingThin", {
			cf = Mesh.up(g.position + g.normal * 0.15, g.normal),
			scale = Vector3.new(1, 3, 1),
			grow = Vector3.new(r * 0.85, 0.2, r * 0.85),
			time = 0.35,
			hold = 0.05,
			color = el.Secondary,
			alpha = { 0.2, 1 },
			dark = el.Dark,
		})
	end
	Common.sound("OrbImpact", point)
	Common.sound("ShardImpact", point)
	Common.shake(if mine then 0.4 else 0.2, 0.25, point, 45)
end

-- ===== the mist where it burst (Forms/FrostbiteMist "cloud", SpellStep) =====

function FrostbiteOrb.mist(data)
	local el = Common.element(data.spell)
	FK.cloud(el, {
		radius = data.radius or 8,
		at = data.point,
		height = data.height,
		duration = data.duration or 4,
		needles = 1,
		ring = true,
		wisps = 8,
		mine = Kit.isMine(data.caster),
	})
	Common.sound("CloudCast", data.point)
end

FrostbiteOrb.bite = FK.bite

function FrostbiteOrb.hit(point: Vector3, el, data)
	FK.hit(point, el, data, 1.2)
end

return FrostbiteOrb
