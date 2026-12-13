-- Void Vortex look (Epic batch 1, Element + Technique: Shadow + Vortex = Hook + Orb + Shadow; Source "RightHand", pose
-- "Vortex"). "Throw a ball of darkness that sucks everyone in. Anyone it swallows is spat out blinded." Server:
-- Forms/Vortex with the options Carry (the swallowed body is held limp, whirling inside the dark) and
-- Carry.ThrowEffect = Blind (blinded again when it is spat out). Effects: Blind + Pull. One shape word: VOID.
-- Shadow is the priciest Element (owner 2026-12-12): the biggest, coolest look of the three test Epics.
--
-- Charge (Charge.luau finds it: OwnSteps): a pitch-black ball swells in the palm inside a thin glowing violet
--   edge, a pale ring spins round it like a planet's, violet streaks and dark wisps are sucked into it.
-- Fire (SpellStep "fire"): a 2-frame violet star, a dark puff; the ball flies slowly, black core, glowing edge,
--   two tilted rings spinning, a dark smoke tail.
-- Hold (SpellStep "hold"): it swells to its full size: a black core with a bright violet edge and a faint white
--   halo just outside (the light bending round it), three glowing rings spinning on tilted axes, a swirl of violet
--   light turning behind it, dark wisps and violet streaks pouring in from the edge of its reach, a pool of shadow
--   spreading on the ground under it with tendrils of darkness curling up out of it toward the ball.
-- Carry (SpellStep "carry"): a swallowed body goes black (dark overlay) and trails dark smoke while it whirls.
-- End (SpellStep "end"): the ball caves in on itself (fast shrink), a 2-frame violet star, a violet ring and a dark
--   ring racing out, a puff of black smoke; swallowed bodies are spat out (server).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Arcane = require(script.Parent.Arcane)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local ShadowVortex = {}
ShadowVortex.OwnSteps = true -- Fx/init.luau routes this spell's steps, charge and body hits here

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(4, 3, 8)
local FLY = 2.2 -- studs across the ball in flight

type Ring = { part: MeshPart, tpl: Vector3, tilt: CFrame, speed: number }
type Orb = {
	core: BasePart,
	rim: Highlight,
	halo: MeshPart?,
	haloTpl: Vector3?,
	rings: { Ring },
	holder: BasePart,
	swirl: ParticleEmitter,
	tail: ParticleEmitter,
	pos: Vector3,
	size: number,
	spin: number,
	alive: boolean,
	held: boolean,
	collapsing: boolean,
}
local orbs: { [string]: Orb } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function palm(char: Model): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rh and rh:IsA("BasePart") and root then
		return rh.Position + root.CFrame.LookVector * 0.7 + Vector3.new(0, 0.4, 0)
	end
	return nil
end

local function ball(color: Color3, alpha: number, mat: Enum.Material): BasePart
	return Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one,
		Color = color,
		Transparency = alpha,
		Material = mat,
	})
end

-- the glowing violet edge round the black ball: an outline only, so the ball itself stays pitch black
local function edgeGlow(core: BasePart, el): Highlight
	local h = Instance.new("Highlight")
	h.FillColor = BLACK
	h.FillTransparency = 0
	h.OutlineColor = el.Secondary
	h.OutlineTransparency = 0.1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = core
	h.Parent = core
	return h
end

local function makeRings(el, n: number): { Ring }
	local out = {}
	local colors = { el.Core, el.Secondary, el.Primary }
	for i = 1, n do
		local p = Arcane.neon("RingThin", colors[(i - 1) % 3 + 1], 0.25)
		if p then
			table.insert(out, {
				part = p,
				tpl = p.Size,
				tilt = CFrame.Angles(0.35 + (i - 1) * 0.5, i * 1.3, 0.2 * i),
				speed = (if i % 2 == 0 then -1 else 1) * (3 + i),
			})
		end
	end
	return out
end

local function placeRings(rings: { Ring }, at: Vector3, radius: number, spin: number)
	for _, ring in ipairs(rings) do
		local s = radius / (ring.tpl.X / 2)
		ring.part.Size = Vector3.new(ring.tpl.X * s, ring.tpl.Y * 1.6, ring.tpl.Z * s)
		ring.part.CFrame = CFrame.new(at) * ring.tilt * CFrame.Angles(0, spin * ring.speed, 0)
	end
end

local function placeOrb(o: Orb, dt: number)
	o.spin += dt
	local s = o.size
	o.core.Size = Vector3.one * s
	o.core.CFrame = CFrame.new(o.pos)
	-- the thin ring of light hugging the black ball always faces the camera (the light bending round it)
	local cam = workspace.CurrentCamera
	if o.halo and o.haloTpl and cam then
		local hs = (s * 0.56) / (o.haloTpl.X / 2)
		o.halo.Size = Vector3.new(o.haloTpl.X * hs, o.haloTpl.Y * 1.2, o.haloTpl.Z * hs)
		o.halo.CFrame = Mesh.up(o.pos, (cam.CFrame.Position - o.pos).Unit)
	end
	o.holder.CFrame = CFrame.new(o.pos)
	placeRings(o.rings, o.pos, s * (if o.held then 0.95 else 0.85), o.spin)
	o.swirl.Size = NumberSequence.new(s * 1.1)
end

local function kill(o: Orb, quick: boolean?)
	if not o.alive then
		return
	end
	o.alive = false
	local t = if quick then 0.05 else 0.15
	Kit.fade(o.core, t)
	o.rim:Destroy()
	if o.halo then
		Kit.fade(o.halo, t, { thin = "Y" })
	end
	for _, ring in ipairs(o.rings) do
		Kit.fade(ring.part, t, { thin = "Y" })
	end
	o.swirl.Enabled = false
	o.tail.Enabled = false
	Common.cleanup(o.holder, 1.5)
end

local function makeOrb(at: Vector3, el): Orb
	local holder = Common.anchor(CFrame.new(at), 30)
	holder.Size = Vector3.one * 1.5
	-- a swirl of violet light turning behind the black core (it reads as the ball's spin from every side)
	local swirl = Common.emitter(holder, {
		Texture = Common.Tex.Vortex or Common.Tex.Ring,
		Color = ColorSequence.new(el.Primary, el.Light),
		LightEmission = 1,
		Size = NumberSequence.new(FLY * 1.1),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
		Speed = NumberRange.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-260, -200),
		Lifetime = NumberRange.new(0.5, 0.6),
		Rate = 8,
		ZOffset = -1,
	})
	-- a dark smoke tail
	local tail = Common.emitter(holder, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(BLACK, el.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(0.3, 1),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 22,
	})
	local core = ball(BLACK, 0, Enum.Material.SmoothPlastic)
	local halo = Arcane.neon("RingThin", WHITE, 0.45)
	return {
		core = core,
		rim = edgeGlow(core, el),
		halo = halo,
		haloTpl = halo and halo.Size,
		rings = makeRings(el, 2),
		holder = holder,
		swirl = swirl,
		tail = tail,
		pos = at,
		size = FLY,
		spin = math.random() * 6,
		alive = true,
		held = false,
		collapsing = false,
	}
end

-- ===== charge =====

function ShadowVortex.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = palm(char)
	if not p0 then
		return nil
	end
	local budget = Kit.budget.new(p0, Kit.isMine(char))
	local core = ball(BLACK, 0, Enum.Material.SmoothPlastic)
	local rim = edgeGlow(core, el)
	local rings = makeRings(el, 1)
	local holder = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 5
	local suck = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.5 } }),
		Color = ColorSequence.new(el.Secondary, el.Core),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 0.06 }, { 1, 0.1 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.3 }, { 1, 0.1 } }),
		Speed = NumberRange.new(7, 9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.35),
		Rate = budget:take("particles", 40) * 1.5,
	})
	suck.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local wisps = Common.emitter(holder, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(BLACK, el.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 1.2 }, { 1, 0.2 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.4 }, { 1, 0.6 } }),
		Speed = NumberRange.new(6, 8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.35, 0.4),
		Rate = 14 * budget.lod,
	})
	wisps.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local light = Kit.floorLight(p0, el.Light, 9, 1, windUp + 0.3, { budget = budget, grow = windUp, growTo = 0.5 })
	local done = false
	local spin = 0
	local glinted = false
	Kit.every(function(dt, t)
		if done then
			return false
		end
		local p = palm(char)
		if not p then
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		spin += dt * (2 + 6 * k)
		local size = 0.4 + 1.2 * (1 - (1 - k) ^ 2)
		core.Size = Vector3.one * size
		core.CFrame = CFrame.new(p)
		holder.CFrame = CFrame.new(p)
		placeRings(rings, p, size * 0.9, spin)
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
			wisps.Enabled = false
			Common.cleanup(holder, 0.5)
			Kit.fade(core, 0.08)
			rim:Destroy()
			for _, ring in ipairs(rings) do
				Kit.fade(ring.part, 0.08, { thin = "Y" })
			end
			Kit.popLight(light, cancelled)
		end,
	}
end

-- ===== fire =====

function ShadowVortex.fire(data)
	local el = Common.element(data.spell)
	local origin: Vector3 = data.origin
	local dir: Vector3 = data.dir
	local speed: number = math.max(data.speed or 32, 1)
	local dist: number = data.dist or 30
	Kit.starFlash(origin, el.Primary, 4, 2)
	Kit.flipBurst(origin, "SmokeRoll", 3, Arcane.smoke(BLACK, { Speed = NumberRange.new(3, 6) }))
	Common.sound("OrbCast", origin)
	Common.sound("CloudCast", origin)
	local old = orbs[key(data)]
	if old then
		kill(old)
	end
	local o = makeOrb(origin, el)
	orbs[key(data)] = o
	local stopAt = dist / speed
	Kit.every(function(dt, t)
		if not o.alive or o.held then
			return false
		end
		if t > stopAt + 1.5 then -- safety: the server never answered
			orbs[key(data)] = nil
			kill(o)
			return false
		end
		o.pos = origin + dir * math.min(speed * t, dist)
		placeOrb(o, dt)
		return true
	end)
end

-- ===== hold: the void opens =====

function ShadowVortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local time: number = data.time or 3
	local radius: number = data.radius or 20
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
	local full = coreR * 1.6
	-- a third ring joins the two from the flight
	for _, ring in ipairs(makeRings(el, 3)) do
		if #orb.rings < 3 then
			table.insert(orb.rings, ring)
		else
			ring.part:Destroy()
		end
	end
	orb.swirl.Rate = 12
	orb.tail.Rate = 10
	local g = Kit.findGround(point, Vector3.yAxis, 20)
	local floor = if g then g.position else point - Vector3.new(0, 4, 0)

	-- frame one: a violet star, a dark ring out, the sound of it opening
	Kit.starFlash(point, el.Primary, 6, 2)
	Arcane.ring(CFrame.new(point), 1, full * 1.5, 0.3, el.Secondary, { thick = 1.4 })
	Common.sound("HookGrab", point)
	Common.sound("CloudCast", point)

	-- dark wisps and violet streaks pouring in from the edge of its reach
	local shell = Common.part({ Size = Vector3.one * radius * 1.2, CFrame = CFrame.new(point), Transparency = 1 })
	local streaks = Common.emitter(shell, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 4 }, { 1, 2 } }),
		Color = ColorSequence.new(el.Secondary, el.Core),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.16 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.3 }, { 1, 0.1 } }),
		Speed = NumberRange.new(radius * 1.3, radius * 1.5),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.38, 0.42),
		Rate = math.floor(budget:take("particles", 50) * 1.2),
	})
	streaks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local inner = Common.part({ Size = Vector3.one * full * 3, CFrame = CFrame.new(point), Transparency = 1 })
	local wisps = Common.emitter(inner, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(BLACK, el.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 2.6 }, { 1, 0.6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.35 }, { 1, 0.7 } }),
		Speed = NumberRange.new(full * 2.2, full * 2.6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.5, 0.6),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Rate = 22 * lod + 6,
	})
	wisps.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	-- a pool of shadow spreading on the ground under it, a faint violet rim round the pool
	local poolR = math.min(radius * 0.55, 12)
	local pool = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, 1, 1),
		CFrame = CFrame.lookAt(floor + Vector3.new(0, 0.06, 0), floor + Vector3.new(0, 2, 0))
			* CFrame.Angles(0, math.rad(90), 0),
		Color = BLACK,
		Transparency = 0.25,
		Material = Enum.Material.SmoothPlastic,
	})
	local poolRim = Arcane.neon("RingThin", el.Primary, 0.4)
	local poolRimTpl = poolRim and poolRim.Size
	Kit.floorLight(floor, el.Light, math.min(radius, 16), 1, time + 0.3, { budget = budget })
	local live: { Instance } = { shell, inner }

	local nextTendril = 0
	Kit.every(function(dt, t)
		if not orb.alive then
			streaks.Enabled = false
			wisps.Enabled = false
			for _, p in ipairs(live) do
				Common.cleanup(p, 1.2)
			end
			Kit.fade(pool, 0.4)
			if poolRim then
				Kit.fade(poolRim, 0.3, { thin = "Y" })
			end
			return false
		end
		if t > time + 1.5 then -- safety: no "end" came
			ShadowVortex["end"](data)
			return false
		end
		if not orb.collapsing then
			local k = math.clamp(t / 0.3, 0, 1)
			local e = 1 - (1 - k) ^ 3
			orb.size = FLY + (full - FLY) * e
			orb.pos = from:Lerp(point, e)
			-- the edge breathes: brighter, then dimmer (never a flat glow)
			orb.rim.OutlineTransparency = 0.1 + 0.15 * math.sin(t * 6)
			if orb.halo then
				orb.halo.Transparency = 0.45 + 0.2 * math.sin(t * 6 + 1)
			end
			placeOrb(orb, dt * 1.4)
		end
		-- the pool spreads in the first half second
		local pk = math.clamp(t / 0.5, 0, 1)
		local pr = poolR * (1 - (1 - pk) ^ 2)
		pool.Size = Vector3.new(0.1, pr * 2, pr * 2)
		if poolRim and poolRimTpl then
			local s = math.max(pr, 0.1) / (poolRimTpl.X / 2)
			poolRim.Size = Vector3.new(poolRimTpl.X * s, poolRimTpl.Y, poolRimTpl.Z * s)
			poolRim.CFrame = Mesh.up(floor + Vector3.new(0, 0.1, 0), Vector3.yAxis, t * 0.5)
		end
		-- tendrils of darkness curling up out of the pool toward the ball
		nextTendril -= dt
		if nextTendril <= 0 and t > 0.2 and t < time - 0.3 then
			nextTendril = if lod >= 1 then 0.16 else 0.35
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local base = floor + out * pr * (0.4 + math.random() * 0.5)
			if Mesh.has("ShadowTendril") then
				local up = (orb.pos - base).Unit
				local sc = 0.7 + math.random() * 0.6
				Mesh.play("ShadowTendril", {
					cf = Mesh.up(base + up * 2 * sc, up, -a),
					scale = sc,
					grow = 1.6,
					time = 0.8,
					hold = 0.2,
					alpha = { 0.15, 1 },
					color = BLACK,
					material = Enum.Material.SmoothPlastic,
					vel = up * 4,
					spin = Vector3.new(0, (math.random() - 0.5) * 3, 0),
				})
			else
				local _, att = Common.anchor(CFrame.lookAt(base, orb.pos), 1.5)
				Common.burst(att, 3, {
					Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
					Color = ColorSequence.new(BLACK),
					LightEmission = 0,
					LightInfluence = 0,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(8, 8),
					Speed = NumberRange.new(6, 9),
					Size = Common.nseq({ { 0, 1.2 }, { 1, 0.3 } }),
					Lifetime = NumberRange.new(0.6, 0.8),
				})
			end
		end
		return true
	end)
end

-- ===== carry: swallowed by the void =====

function ShadowVortex.carry(data)
	local el = Common.element(data.spell)
	local victim: Model? = data.victim
	local r = victim and Targets.root(victim)
	if not victim or not r then
		return
	end
	local time: number = data.time or 2
	Kit.starFlash(r.Position, el.Primary, 4, 2)
	Kit.hitOverlay(victim, BLACK, time + 0.2)
	Common.sound("HookGrab", r.Position)
	local smoke = Common.emitter(r, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(BLACK, el.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 2.2 }, { 1, 3.6 } }),
		Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.4, 0.6),
		Rate = 30,
	})
	task.delay(time + 0.2, function()
		smoke.Enabled = false
		Common.cleanup(smoke, 1)
	end)
end

-- ===== end: it caves in =====

ShadowVortex["end"] = function(data)
	local el = Common.element(data.spell)
	local o = orbs[key(data)]
	orbs[key(data)] = nil
	local at: Vector3 = if o and o.alive then o.pos else data.point
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	if data.blocked or not o or not o.alive then
		Kit.starFlash(at, el.Primary, 3, 2, { pop = false })
		Common.sound("CastFizzle", at)
		if o then
			kill(o)
		end
		return
	end
	local orb = o :: Orb
	local s0 = orb.size
	-- the ball caves in on itself in 0.12 s, then the 2-frame star and the rings racing out
	orb.held = true
	orb.collapsing = true
	Kit.every(function(dt, t)
		if not orb.alive then
			return false
		end
		local k = math.clamp(t / 0.12, 0, 1)
		orb.size = s0 * (1 - k * k) + 0.05
		placeOrb(orb, dt * 3)
		if k >= 1 then
			kill(orb, true)
			Kit.starFlash(at, el.Primary, s0 * 2, 2)
			Arcane.ring(CFrame.new(at), 0.5, s0 * 3, 0.3, el.Secondary, { thick = 1.6 })
			Arcane.ring(
				CFrame.new(at) * CFrame.Angles(0, 0.3, 0),
				0.6,
				s0 * 3.3,
				0.36,
				BLACK,
				{ thick = 2, alpha = 0.3, material = Enum.Material.SmoothPlastic }
			)
			Kit.flipBurst(
				at,
				"SmokeRoll",
				if budget.lod >= 1 then 6 else 3,
				Arcane.smoke(BLACK, {
					Speed = NumberRange.new(8, 14),
					Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				}),
				{ budget = budget }
			)
			Kit.sparks(at, 24, { el = el, speed = { 20, 40 }, life = { 0.2, 0.35 }, budget = budget })
			Common.shake(0.3, 0.25, at, 40)
			Common.sound("SlamImpact", at)
			return false
		end
		return true
	end)
end

-- ===== bodies hit (the swallow itself) =====

function ShadowVortex.hit(point: Vector3, el, _data)
	Kit.starFlash(point, el.Primary, 3, 2, { pop = false })
end

return ShadowVortex
