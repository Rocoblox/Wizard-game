-- Wind Vortex look (Epic, Element + Technique: Hook + Orb + Wind, Source "RightHand", pose "WindVortex"; Epic pilot
-- 2026-12-10). "Orb that pulls nearby players into it, in Wind. Adds Knockback." Server: Forms/Vortex with option
-- Carry (the orb flies to the aim and hangs there, dragging everyone in reach toward it; whoever reaches its eye is
-- hit, swept up limp and whirled round it in the air, then flung out when it ends, harder for the Knockback).
-- Wind is invisible: it reads through what it bends and carries (Fx/Wind.luau): pale grey-cyan crescents and
-- ribbons that fade by thinning, grey-beige dust as the dark neighbour, leaves and grit, and only a small white peak.
--
-- Charge (Charge.luau OWN -> charge): the right palm held out, air winding into a ball over it: a small wind globe
--   (Blender "EpicWindGlobe", pale, see-through) spinning faster and faster inside circling wind ribbons, streaks
--   and grit sucked in from all round, leaves whipping round the arm; a glint just before it goes.
-- Fire (SpellStep "fire"): a small white peak at the palm and a pressure cone; the ball of wind flies out slowly:
--   the globe and its counter-spinning inner core, ribbons whirling round it, grey dust and leaves trailing,
--   thin crescents peeling off it.
-- Hold (SpellStep "hold"): the peak; it swells and a TWISTER drops from it to the ground (Blender TwisterFunnel,
--   pale ribbons spinning), the globe whirling at its top; dust is sucked in off the floor from the edge of its reach
--   in a spiral, combed streaks lie on the ground curling inward, streak sparks and leaves fly in from all round,
--   crescents circle its eye, the floor under it lit a little. Nothing bright: it breathes pale.
-- Carry (SpellStep "carry", server: someone caught in the eye): a crescent wraps round the body, the hit tint, and
--   the body trails wind ribbons while it is whirled round in the air; dust is torn off the floor under it.
-- End (SpellStep "end"): the whirl bursts: a ring of crescents flung out, a razor ring racing over the ground, a
--   shock cone up, a dust roll and leaves scattered (the throw); blocked: a small fizzle.
-- Bodies hit flash the storm teal (server "BodyHit" -> hit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local WindVortex = {}

local WHITE = Color3.new(1, 1, 1)
local FLY = 2.6 -- studs across the globe in flight

type Orb = {
	body: MeshPart?,
	core: MeshPart?,
	tpl: Vector3?,
	ribbons: any,
	holder: BasePart,
	dust: ParticleEmitter?,
	pos: Vector3,
	size: number,
	spin: number,
	alive: boolean,
	held: boolean,
	funnel: MeshPart?,
	funnelTpl: Vector3?,
	floor: Vector3?,
}
local orbs: { [string]: Orb } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function palm(char: Model): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rh and rh:IsA("BasePart") and root then
		return rh.Position + root.CFrame.LookVector * 0.6 + Vector3.new(0, 0.5, 0)
	end
	return nil
end

-- the pale wound-up wind globe: a see-through body and a faint white core turning the other way
local function globe(): (MeshPart?, MeshPart?, Vector3?)
	local body = Mesh.clone("EpicWindGlobe", {
		Material = Enum.Material.SmoothPlastic,
		Color = Wind.AIR,
		Transparency = 0.55,
	}) or Mesh.clone("Swirl", { Material = Enum.Material.SmoothPlastic, Color = Wind.AIR, Transparency = 0.6 })
	local core = Mesh.clone("EpicWindGlobe", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.82 })
	return body, core, body and body.Size
end

local function placeGlobe(o: Orb, dt: number)
	o.spin += dt
	if o.body and o.tpl then
		local s = o.size / o.tpl.X
		o.body.Size = o.tpl * s
		o.body.CFrame = CFrame.new(o.pos) * CFrame.Angles(0.3 * math.sin(o.spin * 0.7), o.spin * 6, 0.2)
		if o.core then
			o.core.Size = o.tpl * s * 0.62
			o.core.CFrame = CFrame.new(o.pos) * CFrame.Angles(-0.4, -o.spin * 9, 0.3 * math.sin(o.spin))
		end
	end
	o.holder.CFrame = CFrame.new(o.pos)
	o.ribbons.update(o.pos, o.size * 0.62, 9, o.size * 0.5, 0)
	if o.funnel and o.funnelTpl and o.floor then
		local hgt = math.max(o.pos.Y - o.floor.Y, 1)
		local f = o.funnelTpl
		local wide = o.size * 1.1
		o.funnel.Size = Vector3.new(f.X * wide / f.X, hgt, f.Z * wide / f.X)
		o.funnel.CFrame = CFrame.new(o.floor + Vector3.new(0, hgt / 2, 0)) * CFrame.Angles(0, -o.spin * 7, 0)
	end
end

local function kill(o: Orb)
	if not o.alive then
		return
	end
	o.alive = false
	for _, p in ipairs({ o.body, o.core, o.funnel } :: { any }) do
		if p then
			Kit.fade(p, 0.15, { thin = "Y" })
		end
	end
	o.ribbons.stop()
	if o.dust then
		o.dust.Enabled = false
	end
	Common.cleanup(o.holder, 1.5)
end

local function makeOrb(at: Vector3, el): Orb
	local body, core, tpl = globe()
	local holder = Common.anchor(CFrame.new(at), 30)
	holder.Size = Vector3.one * 1.5
	local dust = Common.emitter(holder, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(Wind.DUST, Wind.DUST:Lerp(el.Dark, 0.4)),
		LightEmission = 0,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 14,
	})
	return {
		body = body,
		core = core,
		tpl = tpl,
		ribbons = Wind.vortex({ n = 6, life = 30 }),
		holder = holder,
		dust = dust,
		pos = at,
		size = FLY,
		spin = math.random() * 6,
		alive = true,
		held = false,
	}
end

-- ===== charge =====

function WindVortex.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = palm(char)
	if not p0 then
		return nil
	end
	local budget = Kit.budget.new(p0, Kit.isMine(char))
	local body, core, tpl = globe()
	local ribbons = Wind.vortex({ n = 4, life = windUp + 2 })
	local holder = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 5
	local suck = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.5 } }),
		Color = ColorSequence.new(Wind.AIR, WHITE),
		LightEmission = 0.6,
		Size = Common.nseq({ { 0, 0.06 }, { 1, 0.1 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.4 }, { 1, 0.2 } }),
		Speed = NumberRange.new(7, 9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.35),
		Rate = budget:take("particles", 40) * 1.5,
	})
	suck.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local light = Kit.floorLight(p0, el.Light, 9, 1, windUp + 0.3, { budget = budget, grow = windUp, growTo = 0.5 })
	local done = false
	local spin = 0
	local glinted = false
	local nextLeaf = 0
	Kit.every(function(dt, t)
		if done then
			return false
		end
		local p = palm(char)
		if not p then
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		spin += dt * (3 + 14 * k)
		local size = 0.5 + 1.1 * (1 - (1 - k) ^ 2)
		if body and tpl then
			body.Size = tpl * (size / tpl.X)
			body.CFrame = CFrame.new(p) * CFrame.Angles(0.2, spin, 0)
			body.Transparency = 0.7 - 0.15 * k
			if core then
				core.Size = body.Size * 0.6
				core.CFrame = CFrame.new(p) * CFrame.Angles(-0.4, -spin * 1.5, 0)
			end
		end
		holder.CFrame = CFrame.new(p)
		ribbons.update(p, size * 0.75, 6 + 10 * k, size * 0.6, 0)
		nextLeaf -= dt
		if nextLeaf <= 0 and budget.lod >= 0.5 then
			nextLeaf = 0.25
			local a = math.random() * math.pi * 2
			local from = p + Vector3.new(math.cos(a) * 3, -0.5, math.sin(a) * 3)
			Wind.leaves(from, (p - from) * 3, 1, { up = 2, time = 0.4, budget = budget })
		end
		if not glinted and k >= 0.85 then
			glinted = true
			Kit.starFlash(p, el.Primary, 3, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			suck.Enabled = false
			Common.cleanup(holder, 0.5)
			ribbons.stop()
			for _, part in ipairs({ body, core } :: { any }) do
				if part then
					Kit.fade(part, 0.1, { thin = "Y" })
				end
			end
			if cancelled then
				Kit.popLight(light, true)
				local p = palm(char)
				if p then
					Wind.crescentRing(p, Vector3.yAxis, 3, 1.2, { time = 0.2, size = 2.5 })
				end
			end
		end,
	}
end

-- ===== fire =====

function WindVortex.fire(data)
	local el = Common.element(data.spell)
	local origin: Vector3 = data.origin
	local dir: Vector3 = data.dir
	local speed: number = math.max(data.speed or 32, 1)
	local dist: number = data.dist or 30
	local budget = Kit.budget.new(origin, Kit.isMine(data.caster))
	Wind.peak(origin, 4, 2)
	Wind.cone(origin, dir, { size = 3.5, time = 0.18 })
	Common.sound("GustCast", origin)
	Common.sound("OrbCast", origin)
	local old = orbs[key(data)]
	if old then
		kill(old)
	end
	local o = makeOrb(origin, el)
	orbs[key(data)] = o
	local stopAt = dist / speed
	local nextPeel = 0
	Kit.every(function(dt, t)
		if not o.alive or o.held then
			return false
		end
		if t > stopAt + 1.5 then -- safety: the server never answered
			orbs[key(data)] = nil
			kill(o)
			return false
		end
		o.pos = origin + dir * math.min(speed * t, dist) + Vector3.new(0, 0.15 * math.sin(t * 7), 0)
		placeGlobe(o, dt)
		nextPeel -= dt
		if nextPeel <= 0 then
			nextPeel = if budget.lod >= 1 then 0.09 else 0.16
			-- a thin crescent peeling off the whirl, left behind
			local a = math.random() * math.pi * 2
			local cf = CFrame.lookAt(o.pos, o.pos - dir) * CFrame.Angles(0, 0, a) * CFrame.Angles(math.pi / 2, 0, 0)
			Wind.crescent(
				cf,
				{ size = o.size * 1.3, time = 0.25, sweep = 1.4, drift = -dir * 4, minor = true, budget = budget }
			)
			if math.random() < 0.3 then
				Wind.leaves(o.pos, -dir * 6 + Vector3.new(0, 2, 0), 1, { time = 0.6, budget = budget })
			end
		end
		return true
	end)
end

-- ===== hold: the twister =====

function WindVortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local time: number = data.time or 3
	local radius: number = data.radius or 18
	local coreR: number = data.core or 4
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local o = orbs[key(data)]
	if not o or not o.alive then
		o = makeOrb(point, el)
		orbs[key(data)] = o
	end
	local orb = o :: Orb
	orb.held = true
	local from = orb.pos
	local g = Kit.findGround(point, Vector3.yAxis, 16)
	local floor = if g then g.position else point - Vector3.new(0, 3, 0)
	orb.floor = floor
	local dustColor = Wind.dustColor(floor)
	local open = math.max(coreR * 1.2, 4)

	-- frame one: the peak, a ring out from the eye, the floor lit a little
	Wind.peak(point, 6, 3, budget)
	Wind.ring(Mesh.up(point, Vector3.yAxis), 1, open * 1.5, 0.3, Wind.AIR, 0.3)
	Common.sound("HookGrab", point)
	Common.sound("GustCast", point)

	-- the twister dropping from it to the ground
	local funnel = Mesh.clone("TwisterFunnel", {
		Material = Enum.Material.SmoothPlastic,
		Color = Wind.AIR,
		Transparency = 0.72,
	})
	if funnel then
		orb.funnel = funnel
		orb.funnelTpl = funnel.Size
	end

	-- streaks and leaves flying in from the edge of its reach
	local shell = Common.part({ Size = Vector3.one * radius * 1.3, CFrame = CFrame.new(point), Transparency = 1 })
	local streaks = Common.emitter(shell, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 4 }, { 1, 2 } }),
		Color = ColorSequence.new(Wind.AIR, WHITE),
		LightEmission = 0.5,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.16 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 1, 0.1 } }),
		Speed = NumberRange.new(radius * 1.4, radius * 1.6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.38, 0.42),
		Rate = math.floor(budget:take("particles", 50) * 1.2),
	})
	streaks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	-- dust sucked in off the floor in a spiral (the dark neighbour)
	local disc = Common.part({
		Size = Vector3.new(radius * 2, 0.2, radius * 2),
		CFrame = CFrame.new(floor + Vector3.new(0, 0.5, 0)),
		Transparency = 1,
	})
	local dust = Common.emitter(
		disc,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dustColor, dustColor:Lerp(el.Dark, 0.4)),
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(radius * 0.8, radius * 1),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 3.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 1.1),
			Acceleration = Vector3.new(0, 4, 0),
			Rate = if lod >= 0.5 then 16 else 6,
			LightInfluence = 0,
		})
	)
	dust.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	Kit.floorLight(floor, el.Light, math.min(radius, 14), 1.1, time + 0.3, { budget = budget })
	local live = { shell, disc }

	local nextComb, nextCres, nextLeaf = 0, 0, 0
	Kit.every(function(dt, t)
		if not orb.alive then
			streaks.Enabled = false
			dust.Enabled = false
			for _, p in ipairs(live) do
				Common.cleanup(p, 1.2)
			end
			return false
		end
		if t > time + 1.5 then -- safety: no "end" came
			WindVortex["end"](data)
			return false
		end
		local k = math.clamp(t / 0.25, 0, 1)
		local e = 1 - (1 - k) ^ 3
		orb.size = FLY + (open * 2 - FLY) * e
		orb.pos = from:Lerp(point, e) + Vector3.new(0, 0.2 * math.sin(t * 3), 0)
		-- breathes pale: the globe never holds a bright glow
		if orb.body then
			orb.body.Transparency = 0.55 + 0.12 * (0.5 + 0.5 * math.sin(t * 4))
		end
		placeGlobe(orb, dt * 1.6)
		-- the ground combed by the wind, curling inward
		nextComb -= dt
		if nextComb <= 0 and t < time - 0.2 then
			nextComb = if lod >= 1 then 0.18 else 0.35
			local a = math.random() * math.pi * 2
			local r = radius * (0.5 + math.random() * 0.45)
			local p = floor + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local inward = (floor - p).Unit
			local swirl = Vector3.new(-inward.Z, 0, inward.X)
			Wind.streaks(
				p,
				inward + swirl * 0.9,
				2,
				3 + math.random() * 2,
				{ life = 0.7, spread = 1.5, budget = budget }
			)
		end
		-- crescents circling its eye (a standing whirl)
		nextCres -= dt
		if nextCres <= 0 and t < time - 0.2 then
			nextCres = if lod >= 1 then 0.12 else 0.25
			local a = math.random() * math.pi * 2
			local hgt = (math.random() - 0.3) * open
			local c = orb.pos + Vector3.new(0, hgt, 0)
			local cf = CFrame.new(c) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -open * 0.7)
			Wind.crescent(cf * CFrame.Angles(0, math.pi / 2, 0), {
				size = open * 1.6,
				time = 0.3,
				sweep = 1.6,
				minor = true,
				budget = budget,
				alpha = 0.45,
			})
		end
		-- leaves whirled in
		nextLeaf -= dt
		if nextLeaf <= 0 and lod >= 0.5 and t < time - 0.3 then
			nextLeaf = 0.2
			local a = math.random() * math.pi * 2
			local p = floor + Vector3.new(math.cos(a) * radius * 0.8, 0.5, math.sin(a) * radius * 0.8)
			local inward = (point - p)
			Wind.leaves(
				p,
				inward * 1.3 + Vector3.new(-inward.Z, 0, inward.X) * 0.8,
				2,
				{ up = 6, time = 0.9, budget = budget }
			)
		end
		return true
	end)
	if orb.dust then
		orb.dust.Rate = if lod >= 0.5 then 20 else 8
	end
end

-- ===== carry: someone caught in the eye =====

function WindVortex.carry(data)
	local victim: Model? = data.victim
	local r = victim and Targets.root(victim)
	if not victim or not r then
		return
	end
	local time: number = data.time or 2
	local budget = Kit.budget.new(r.Position, Kit.isMine(data.caster, victim))
	Wind.hitBody(victim, (data.point or r.Position) - r.Position, budget)
	Wind.dust(r.Position - Vector3.new(0, 2.6, 0), 4, Wind.dustColor(r.Position), {
		Speed = NumberRange.new(6, 12),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(70, 70),
	}, { budget = budget })
	Common.sound("BodyLand", r.Position)
	-- the body trails wind ribbons while it is whirled round
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.2, 0)
	a0.Parent = r
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.2, 0)
	a1.Parent = r
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.35
	trail.FaceCamera = true
	trail.LightEmission = 0.3
	trail.LightInfluence = 0.3
	trail.Color = ColorSequence.new(WHITE, Wind.AIR)
	trail.Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Parent = r
	local nextWrap = 0
	Kit.every(function(dt, t)
		if not r.Parent or t > time + 0.3 then
			trail.Enabled = false
			task.delay(0.4, function()
				trail:Destroy()
				a0:Destroy()
				a1:Destroy()
			end)
			return false
		end
		nextWrap -= dt
		if nextWrap <= 0 and budget.lod >= 0.5 then
			nextWrap = 0.3
			local v = r.AssemblyLinearVelocity
			local d = if v.Magnitude > 1 then v.Unit else Vector3.xAxis
			Wind.crescent(
				CFrame.lookAt(r.Position, r.Position + d),
				{ size = 4, time = 0.22, sweep = 1.5, minor = true }
			)
		end
		return true
	end)
end

-- ===== end: the whirl bursts and throws =====

WindVortex["end"] = function(data)
	local el = Common.element(data.spell)
	local o = orbs[key(data)]
	orbs[key(data)] = nil
	local at: Vector3 = if o and o.alive then o.pos else data.point
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	if data.blocked then
		Kit.starFlash(at, el.Primary, 3, 2, { pop = false })
		Wind.crescentRing(at, Vector3.yAxis, 3, 1.5, { time = 0.2, size = 3 })
		Common.sound("CastFizzle", at)
		if o then
			kill(o)
		end
		return
	end
	local floor = if o and o.floor then o.floor else (at - Vector3.new(0, 3, 0))
	local r = if o then o.size * 0.5 else 3
	if o then
		kill(o)
	end
	Wind.peak(at, 7, 3, budget)
	Wind.crescentRing(at, Vector3.yAxis, if budget.lod >= 1 then 8 else 4, r * 1.3, {
		time = 0.35,
		size = r * 3,
		sweep = 1.8,
		alternate = true,
		tilt = 0.6,
		budget = budget,
	})
	Wind.ring(Mesh.up(floor + Vector3.new(0, 0.2, 0), Vector3.yAxis), r, r * 4.5, 0.35, Wind.AIR, 0.25)
	Wind.cone(floor + Vector3.new(0, 0.5, 0), Vector3.yAxis, { size = r * 2.2, time = 0.25 })
	local _, att = Common.anchor(CFrame.lookAt(floor + Vector3.new(0, 0.5, 0), floor + Vector3.new(0, 3, 0)), 2)
	Wind.dust(att, 10, Wind.dustColor(floor), {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(85, 85),
		Speed = NumberRange.new(12, 22),
	}, { budget = budget })
	for _ = 1, if budget.lod >= 1 then 3 else 1 do
		local a = math.random() * math.pi * 2
		Wind.leaves(at, Vector3.new(math.cos(a), 0.4, math.sin(a)) * 20, 2, { time = 1, budget = budget })
	end
	Common.shake(0.35, 0.25, at, 40)
	Common.sound("GustCast", at)
	Common.sound("SlamImpact", at)
end

-- ===== bodies hit =====

function WindVortex.hit(point: Vector3, _el, data)
	Wind.hitBody(data and data.victim, data and data.dir)
	Kit.starFlash(point, Wind.EL.Primary, 3, 2, { pop = false })
end

return WindVortex
