-- Vortex look (Rare Technique, Orb + Hook, cast in Arcane, Source "RightHand", pose "Vortex"; Phase E wave 2).
-- "An orb that pulls nearby players into it" (Wizard Combo Spells §5 row 21). Server: Forms/Vortex (the orb flies
-- slowly to the aim, hangs there and drags everyone in reach toward its middle with the Pull effect; anyone in the
-- core is hurt every DamageEvery). It ends quietly (the burst belongs to Black Hole, not Vortex).
--
-- Charge (Charge.luau OWN -> Vortex.charge): the right palm held out, the Arcane charge forming in it and a small
--   spiral (Blender TechVortexArms) whirling flat over the palm, spinning faster and faster.
-- Fire (SpellStep "fire"): a star at the palm; the orb drifts out: a small white-hot heart inside two
--   counter-turning spiral discs (cyan inside, blue outside), a thin ring cage, a thin blue trail, navy smoke
--   curling off it.
-- Hold (SpellStep "hold"): a star, and the spirals open wide (about half the pull reach) and whirl; streak sparks
--   and floor dust are sucked in from the edge of its reach; thin rings close in on it one after another, both at
--   orb height and on the floor; a rune turns on the floor under it; every body being pulled is tied to the orb by a
--   thin bending line of light. The spirals breathe from cyan toward navy (never a steady bright glow).
-- End (SpellStep "end"): quietly: the spirals wind in to nothing, a small star, a navy puff (blocked: a fizzle).
-- Bodies hit in the core flash blue at most once a second (server "BodyHit" -> Vortex.hit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Vortex = {}

local WHITE = Arcane.WHITE
local FLY_SIZE = 2.2 -- studs across the spirals in flight

type Disc = { part: MeshPart, tpl: Vector3, rate: number, a0: number, scale: number }
type Orb = {
	heart: BasePart,
	att: Attachment,
	discs: { Disc },
	cage: any,
	smoke: ParticleEmitter,
	pos: Vector3,
	size: number,
	breathe: boolean,
	alive: boolean,
}
local orbs: { [string]: Orb } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function makeOrb(at: Vector3, el, size: number): Orb
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.7,
		CFrame = CFrame.new(at),
		Color = el.Core,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local discs: { Disc } = {}
	for i, spec in ipairs({
		{ color = el.Secondary, alpha = 0.3, scale = 0.7, rate = 7 },
		{ color = el.Primary, alpha = 0.5, scale = 1, rate = -4.5 },
	}) do
		local p = Arcane.neon("TechVortexArms", spec.color, spec.alpha)
		if p then
			discs[i] = { part = p, tpl = p.Size, rate = spec.rate, a0 = spec.alpha, scale = spec.scale }
		end
	end
	local smoke = Common.emitter(
		att,
		Arcane.smoke(el.Dark, {
			Rate = 10,
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	local orb: Orb = {
		heart = heart,
		att = att,
		discs = discs,
		cage = nil,
		smoke = smoke,
		pos = at,
		size = size,
		breathe = false,
		alive = true,
	}
	orb.cage = Arcane.gyro({
		count = 2,
		colors = { WHITE, el.Secondary },
		radius = 1.1,
		alpha = 0.35,
		spin = 7,
		centre = function()
			return if orb.alive then orb.pos else nil
		end,
	})
	return orb
end

local function placeOrb(orb: Orb, pos: Vector3, t: number, el)
	orb.pos = pos
	orb.heart.CFrame = CFrame.new(pos)
	local breath = if orb.breathe then 0.5 + 0.5 * math.sin(t * 3.2) else 0
	for _, d in ipairs(orb.discs) do
		local s = orb.size * d.scale / d.tpl.X
		d.part.Size = Vector3.new(d.tpl.X * s, math.max(d.tpl.Y * s * 0.6, 0.05), d.tpl.Z * s)
		d.part.CFrame = CFrame.new(pos) * CFrame.Angles(0.18 * math.sin(t * 0.9), t * d.rate, 0)
		if orb.breathe then
			-- breathes toward navy (the brief: a steady glow must not stay bright)
			d.part.Transparency = d.a0 + 0.2 * breath
		end
	end
	if orb.breathe and orb.discs[1] then
		orb.discs[1].part.Color = el.Secondary:Lerp(el.Primary:Lerp(el.Dark, 0.35), breath)
	end
end

local function killOrb(orb: Orb)
	if not orb.alive then
		return
	end
	orb.alive = false
	orb.cage.stop()
	orb.smoke.Enabled = false
	Common.cleanup(orb.heart, 1)
	orb.heart.Transparency = 1
	for _, d in ipairs(orb.discs) do
		d.part:Destroy()
	end
end

-- ===== charge =====

function Vortex.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.35, rings = 2, cage = 1.6 })
	if not base then
		return nil
	end
	local arms = Arcane.neon("TechVortexArms", el.Secondary, 0.25)
	local tpl = arms and arms.Size
	local done = false
	local spin = 0
	Kit.every(function(dt, t)
		if done or not arms or not tpl then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		spin += dt * (4 + 18 * k)
		local p = Arcane.palm(char, data.spell, 0.55)
		if p then
			local size = 0.5 + 1.3 * (1 - (1 - k) ^ 2)
			local s = size / tpl.X
			arms.Size = Vector3.new(tpl.X * s, math.max(tpl.Y * s * 0.6, 0.04), tpl.Z * s)
			arms.CFrame = CFrame.new(p) * CFrame.Angles(0, spin, 0)
			arms.Transparency = 0.35 - 0.2 * k
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			if arms then
				if cancelled then
					Kit.sparks(arms.Position, 8, { el = el, speed = { 6, 12 }, gravity = 40 })
				end
				arms:Destroy()
			end
			base.stop(cancelled)
		end,
	}
end

-- ===== fire =====

function Vortex.fire(data)
	local el = Common.element(data.spell)
	local origin: Vector3 = data.origin
	local dir: Vector3 = data.dir
	local speed: number = math.max(data.speed or 35, 1)
	local dist: number = data.dist or 30
	Kit.starFlash(origin, el.Secondary, 5, 3)
	Common.sound("OrbCast", origin)
	local old = orbs[key(data)]
	if old then
		killOrb(old)
	end
	local orb = makeOrb(origin, el, FLY_SIZE)
	orbs[key(data)] = orb
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = orb.heart
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = orb.heart
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.25
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	trail.Parent = orb.heart
	local stopAt = dist / speed
	Kit.every(function(_dt, t)
		if not orb.alive then
			return false
		end
		if orbs[key(data)] ~= orb or orb.breathe then
			trail.Enabled = false
			return false -- the hold took over
		end
		if t > stopAt + 1.5 then -- safety: the server never answered
			orbs[key(data)] = nil
			killOrb(orb)
			return false
		end
		local travelled = math.min(speed * t, dist)
		placeOrb(orb, origin + dir * travelled + Vector3.new(0, 0.12 * math.sin(t * 6), 0), os.clock(), el)
		return true
	end)
end

-- ===== hold: the whirlpool =====

-- the bodies being pulled (StatusService.pull sets PullUntil / PullPoint), tied to the orb by a bending line
local function tethers(orb: Orb, el, radius: number, caster: Instance?)
	local lines: { [Model]: { anchor: BasePart, beams: { Beam } } } = {}
	local _, hubAtt = Common.anchor(CFrame.new(orb.pos), 30)
	local hub = hubAtt.Parent :: BasePart
	Kit.every(function(_dt, t)
		local now = workspace:GetServerTimeNow()
		hub.CFrame = CFrame.new(orb.pos)
		local seen: { [Model]: boolean } = {}
		if orb.alive then
			for _, body in ipairs(Targets.all()) do
				local r = body ~= caster and Targets.root(body)
				if r and (body:GetAttribute("PullUntil") or 0) > now then
					local pp = body:GetAttribute("PullPoint")
					if
						typeof(pp) == "Vector3"
						and (pp - orb.pos).Magnitude < 3
						and (r.Position - orb.pos).Magnitude <= radius + 6
					then
						seen[body] = true
						local line = lines[body]
						if not line then
							local anchor, att = Common.anchor(CFrame.new(r.Position), 30)
							local beams = Kit.beam(att, hubAtt, {
								el = el,
								width = 0.07,
								halo = 4,
								alpha = 0.25,
								segments = 10,
								parent = anchor,
							})
							line = { anchor = anchor, beams = beams }
							lines[body] = line
							Kit.starFlash(r.Position, el.Secondary, 2.5, 2, { pop = false })
						end
						line.anchor.CFrame = CFrame.new(r.Position)
						local wob = math.sin(t * 9 + r.Position.X) * 1.2
						for _, b in ipairs(line.beams) do
							b.CurveSize0 = wob
							b.CurveSize1 = -wob * 0.6
						end
					end
				end
			end
		end
		for body, line in pairs(lines) do
			if not seen[body] then
				lines[body] = nil
				Kit.fade(line.beams, 0.12)
				Common.cleanup(line.anchor, 0.2)
			end
		end
		if not orb.alive and next(lines) == nil then
			hub:Destroy()
			return false
		end
		return true
	end)
end

function Vortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local time: number = data.time or 2.5
	local radius: number = data.radius or 16
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local orb = orbs[key(data)]
	if not orb or not orb.alive then
		orb = makeOrb(point, el, FLY_SIZE)
		orbs[key(data)] = orb
	end
	local o = orb :: Orb
	o.breathe = true
	local from = o.pos
	local open = radius * 0.5
	Kit.starFlash(point, el.Secondary, 7, 3)
	Common.sound("HookGrab", point)
	Arcane.ring(Mesh.up(point, Vector3.yAxis), 1, open, 0.3, WHITE, { alpha = 0.2 })

	-- the floor: a rune turning under it, a short light
	local g = Kit.findGround(point, Vector3.yAxis, 14)
	local floor = if g then g.position else point - Vector3.new(0, 3, 0)
	Arcane.sigil(floor, Vector3.yAxis, math.min(radius * 0.9, 14), {
		el = el,
		color = el.Secondary,
		life = time + 0.3,
		spin = -1.4,
		alpha = 0.5,
		reach = 14,
	})
	Kit.floorLight(floor, el.Light, math.min(radius, 16), 1.6, time + 0.3, { budget = budget })

	-- streak sparks drawn in from the edge of its reach (a sphere surface emitting inward)
	local shell = Common.part({
		Size = Vector3.one * radius * 1.4,
		CFrame = CFrame.new(point),
		Transparency = 1,
	})
	local streaks = Common.emitter(shell, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
		Color = Common.seq(el.Secondary, WHITE),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.18 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(radius * 1.3, radius * 1.6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.38, 0.45),
		Rate = math.floor(budget:take("particles", 60) * 1.2),
	})
	streaks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	-- floor dust swept inward
	local disc = Common.part({
		Size = Vector3.new(radius * 2, 0.2, radius * 2),
		CFrame = CFrame.new(floor + Vector3.new(0, 0.4, 0)),
		Transparency = 1,
	})
	local dustColor = (if g then g.color else Arcane.DUST):Lerp(Arcane.DUST, 0.6)
	local dust = Common.emitter(
		disc,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dustColor),
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(radius * 0.7, radius * 0.9),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 1.1),
			Rate = if lod >= 0.5 then 14 else 5,
			LightInfluence = 0,
		})
	)
	dust.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local live = { shell, disc }

	-- the bodies being pulled are tied to it
	tethers(o, el, radius, data.caster)

	local nextRing = 0
	local swing = 0
	Kit.every(function(dt, t)
		if not o.alive then
			streaks.Enabled = false
			dust.Enabled = false
			for _, p in ipairs(live) do
				Common.cleanup(p, 1.2)
			end
			return false
		end
		if t > time + 1.5 then -- safety: no "end" came
			Vortex["end"](data)
			return false
		end
		-- settle into place and open up
		local k = math.clamp(t / 0.25, 0, 1)
		local e = 1 - (1 - k) ^ 3
		swing += dt
		o.size = FLY_SIZE + (open * 2 - FLY_SIZE) * e
		placeOrb(o, from:Lerp(point, e) + Vector3.new(0, 0.15 * math.sin(swing * 2.4), 0), os.clock(), el)
		o.cage.radius = 1.1 + 0.6 * e
		-- rings closing in, at orb height and on the floor
		nextRing -= dt
		if nextRing <= 0 and t < time - 0.2 then
			nextRing = if lod >= 1 then 0.3 else 0.5
			Arcane.ring(Mesh.up(o.pos, Vector3.yAxis), radius, 1.2, 0.5, el.Secondary, { alpha = 0.45 })
			Arcane.ring(Mesh.up(floor + Vector3.new(0, 0.1, 0), Vector3.yAxis), radius, 1.5, 0.55, el.Primary, {
				alpha = 0.55,
			})
		end
		return true
	end)
	o.smoke.Rate = if lod >= 0.5 then 18 else 8
end

-- ===== end =====

Vortex["end"] = function(data)
	local el = Common.element(data.spell)
	local orb = orbs[key(data)]
	orbs[key(data)] = nil
	local at: Vector3 = if orb and orb.alive then orb.pos else data.point
	if data.blocked then
		Kit.starFlash(at, el.Secondary, 4, 2)
		Kit.sparks(at, 10, { el = el, speed = { 8, 18 }, gravity = 40 })
		Common.sound("CastFizzle", at)
		if orb then
			killOrb(orb)
		end
		return
	end
	if orb and orb.alive then
		-- the spirals wind in to nothing (quietly: no blast)
		local o = orb
		local s0 = o.size
		o.cage.burst(0.1, 0.25)
		Kit.every(function(_dt, t)
			if not o.alive then
				return false
			end
			local k = math.clamp(t / 0.3, 0, 1)
			o.size = s0 * (1 - k ^ 1.5) + 0.1
			for _, d in ipairs(o.discs) do
				d.rate *= 1.04
			end
			placeOrb(o, o.pos, os.clock(), el)
			if k >= 1 then
				killOrb(o)
				return false
			end
			return true
		end)
	end
	task.delay(0.3, function()
		Kit.starFlash(at, el.Secondary, 4, 2, { pop = false })
		Kit.flipBurst(
			at,
			"SmokeRoll",
			3,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		Kit.flipBurst(at, "EmberSpecks", 10, Arcane.embers(el, { Speed = NumberRange.new(2, 6) }))
		Common.sound("CastFizzle", at)
	end)
end

-- ===== bodies hit in the core =====

function Vortex.hit(point: Vector3, el, data)
	TechniqueFx.bodyHit(point, el, data, 1)
end

-- Epic spells built on this Form with their own look (Epic pilot, Element techniques 2): every step goes to
-- Fx/<spell id>.luau (required on use: those modules never require this one)
local EPIC_OWN = { WindVortex = true }
local epicMod: any = Vortex
for _, step in ipairs({ "fire", "hold", "carry", "end" }) do
	local base = epicMod[step]
	epicMod[step] = function(data, ...)
		if data and EPIC_OWN[data.spell] then
			local m = require(script.Parent:FindFirstChild(data.spell) :: ModuleScript) :: any
			return if m[step] then m[step](data, ...) else nil
		end
		return if base then base(data, ...) else nil
	end
end

return Vortex
