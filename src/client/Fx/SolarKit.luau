-- Shared pieces for the Solar Flare family (Epic wave 2: Solar Flare Bolt, Slam, Beam, Orb, Wall, Rain, Hook, Dash),
-- so the family looks like one Reaction. Solar Flare's palette (Config Elements.SolarFlare: white-gold heart, sun
-- orange-gold, gold, burnt-umber dark) and pieces (StarCorona, SolarLoop prominences, LightRays, ScorchStar meshes,
-- gold fire, embers) come from the Rare (Fx/SolarFlare.luau). Each spell still draws its own shapes (W-038); this
-- only holds what they all reuse.
--
-- Brightness rule (EPIC_WAVES_BRIEF + the wave-2 prompt): bright sun-fire, but never a white-out of the screen or
-- the sky. Star flashes are 2 frames and capped in size (FLASH_MAX), world dims are worldOnly, <= 0.25 and held
-- <= 0.15 s. Blind is the victim's own screen effect (StatusService / ShadowVision), never drawn here.
--
--   SolarKit.sun(pos, r, el, opts?)            a small sun: white-gold heart, a see-through spinning corona (StarCorona,
--                                              Transparency >= 0.45), thin prominence loops (SolarLoop) circling it, a
--                                              gold fire skin and a soft glow: :place(pos, r), :off()
--   SolarKit.charge(data, windUp, opts?)       a sun forming at a point (palm, between palms, over the head...), streaks
--                                              of light sucked in, embers rising, a floor light growing -> { stop }
--   SolarKit.ray(a, b, el, opts?)              a ray of sun-fire between two points (white core, gold rim, orange halo),
--                                              a lick of fire where it lands; fades by thinning
--   SolarKit.flare(point, normal, el, opts?)   THE family's signature: a flare bursting round a point: a short capped
--                                              star, sun rays snapping out, a ring of fire racing over the ground to
--                                              opts.radius, soft prominences (arcs of fire particles
--                                              and a fading trail, no meshes) arching up along it, streak sparks,
--                                              embers, a dark smoke ring, a sun-shaped scorch -> budget
--   SolarKit.body(victim, point, el)           a struck body: gold fire licks up it for a moment, a small star, sparks,
--                                              a sun-orange flash (once a second at most)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local SolarKit = {}

local WHITE = Color3.new(1, 1, 1)
local HOT = Color3.fromRGB(255, 214, 160) -- warm white for fire flipbooks (tinted, never pure white)
local FLASH_MAX = 7 -- the biggest star flash any Solar Flare spell draws (studs)

function SolarKit.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

function SolarKit.flash(at: any, el, size: number, frames: number?, opts: any?)
	Kit.starFlash(at, el.Secondary, math.min(size, FLASH_MAX), frames or 2, opts)
end

-- ===== the small sun =====

export type Sun = {
	heart: BasePart,
	att: Attachment,
	r: number,
	place: (self: Sun, pos: Vector3, r: number?) -> (),
	off: (self: Sun) -> (),
}

-- opts: loops (prominence loops, default 2), flame (fire skin rate, default 45), corona (false = none),
-- coronaAlpha (default 0.5)
function SolarKit.sun(pos: Vector3, r: number, el, opts: any?): Sun
	local o = opts or {}
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 0.85,
		CFrame = CFrame.new(pos),
		Color = el.Core,
	})
	local corona = if o.corona ~= false
		then Mesh.clone("StarCorona", {
			Size = Vector3.one * r * 2.6,
			CFrame = CFrame.new(pos),
			Material = Enum.Material.Neon,
			Color = el.Secondary,
			Transparency = o.coronaAlpha or 0.5,
			Parent = heart,
		})
		else nil
	local loops: { BasePart } = {}
	for i = 1, (o.loops or 2) do
		local m = Mesh.clone("SolarLoop", {
			Material = Enum.Material.Neon,
			Color = if i % 2 == 0 then el.Secondary else el.Primary,
			Transparency = 0.45,
			Size = Vector3.new(0.6, 0.4, 0.1),
			Parent = heart,
		})
		if m then
			table.insert(loops, m)
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	local skin = Common.emitter(
		att,
		FR.flame({
			LockedToPart = true,
			Rate = o.flame or 45,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(r * 2),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.3, 0.8),
			RotSpeed = NumberRange.new(-260, 260),
			LightEmission = 0.45,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(r * 4),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	local seed = math.random() * 10
	local s = { heart = heart, att = att, r = r } :: any
	function s.place(self, p: Vector3, rr: number?)
		local radius = rr or self.r
		self.r = radius
		local t = os.clock() + seed
		heart.CFrame = CFrame.new(p)
		heart.Size = Vector3.one * radius * 0.85 * (1 + (math.random() - 0.5) * 0.08)
		if corona then
			corona.Size = Vector3.one * radius * 2.6
			corona.CFrame = CFrame.new(p) * CFrame.Angles(t * 1.6, t * 2.4, 0)
		end
		for i, m in ipairs(loops) do
			local a = t * (1.3 + i * 0.4) + i * 2.1
			local k = radius * (1.1 + i * 0.2)
			m.Size = Vector3.new(1.4 * k, 0.92 * k, 0.12 * k)
			m.CFrame = CFrame.new(p) * CFrame.Angles(a, a * 0.7, i) * CFrame.new(0, radius * 0.7, 0)
		end
		skin.Size = Common.nseq({ { 0, radius * 1.8 }, { 1, radius * 2.4 } })
		glow.Size = NumberSequence.new(radius * 4)
	end
	function s.off(_self)
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				d:Clear()
			elseif d:IsA("BasePart") then
				d.Transparency = 1
			elseif d:IsA("PointLight") then
				d.Enabled = false
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
	end
	s:place(pos, r)
	return s :: Sun
end

-- ===== the charge =====

-- A sun forming at a point. opts:
--   point   function() -> Vector3?: where it sits (default the right palm, FR.palm)
--   r0, r1  start / full radius (0.12, 0.5)
--   loops   prominence loops on the sun (default 2)
--   light   false: no floor light;  sound (default "CastCharge")
--   onStep  function(k, p, lod): extra drawing each frame;  onStop  function(cancelled)
function SolarKit.charge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local r0, r1 = o.r0 or 0.12, o.r1 or 0.5
	local function where(): Vector3?
		if o.point then
			return o.point()
		end
		return FR.palm(char, data.spell, 0.3)
	end
	local p0 = where()
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local sun = SolarKit.sun(p0, r0, el, { loops = o.loops or 2, flame = 40 })
	-- streaks of light sucked in from all round
	local pull = Common.emitter(sun.att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Rate = 35 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.04 } }),
		Speed = NumberRange.new(-16, -11),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	-- embers drifting up off it
	Common.emitter(
		sun.att,
		FR.embers(el, {
			Rate = 10 * lod,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(40, 40),
			Speed = NumberRange.new(1.5, 3.5),
			Lifetime = NumberRange.new(0.5, 0.9),
		})
	)
	SolarKit.flash(p0, el, 1.6, 2, { pop = false, streak = false })
	local light = if o.light ~= false then Kit.floorLight(p0, el.Light, 10, 1.8, 0.35, { grow = windUp }) else nil
	Common.sound(o.sound or "CastCharge", sun.heart)

	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = r0 + (r1 - r0) * e
		local p = where()
		if not p then
			return true
		end
		sun:place(p, r)
		pull.Rate = (20 + 60 * k) * lod
		if o.onStep then
			o.onStep(k, p, lod)
		end
		return true
	end)

	local handle = { t0 = t0, sun = sun }
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = sun.heart.Position
		sun:off()
		if o.onStop then
			o.onStop(cancelled)
		end
		if cancelled then
			Kit.popLight(light, true)
			Kit.sparks(p, 14, { el = el, speed = { 8, 18 }, gravity = 45, life = { 0.2, 0.4 }, lod = lod })
			local _, puff = Common.anchor(CFrame.new(p), 1.5)
			Common.burst(
				puff,
				2,
				FR.smoke(el.Dark, {
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 0.5 }, { 1, 1.6 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== a ray of sun-fire =====

-- opts: width (core, 0.35), life (0.18), halo (3.5), lick (true: a lick of fire where it lands), budget
function SolarKit.ray(a: Vector3, b: Vector3, el, opts: any?)
	local o = opts or {}
	local life = o.life or 0.18
	local pa = Common.anchor(CFrame.new(a), life + 0.4)
	local pb = Common.anchor(CFrame.new(b), life + 0.4)
	local a0 = Instance.new("Attachment")
	a0.Parent = pa
	local a1 = Instance.new("Attachment")
	a1.Parent = pb
	local beams = Kit.beam(a0, a1, {
		color = el.Secondary,
		core = el.Core,
		width = o.width or 0.35,
		halo = o.halo or 3.5,
		taper = 0.6,
	})
	-- the wide orange halo (the gold rim reads on the dark floor, this makes it a sunbeam, not a laser)
	local halo = Kit.beam(a0, a1, {
		color = el.Primary,
		core = el.Primary,
		width = (o.width or 0.35) * 2.5,
		soft = "glow",
		halo = 3,
		alpha = 0.35,
	})
	for _, h in ipairs(halo) do
		table.insert(beams, h)
	end
	Kit.fade(beams, life, { delay = life * 0.3 })
	if o.lick ~= false then
		Kit.flipBurst(b, "FireBurstHD", 2, {
			Color = ColorSequence.new(HOT, el.Primary),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.3, 0.42),
			LightEmission = 0.5,
		}, { budget = o.budget })
	end
end

-- ===== a solar prominence (review 2026-12-10: no neon arch meshes) =====

-- A soft arc of fire thrown up from a to b and back down (a real prominence, not a neon "^"): a carrier runs along
-- the arc leaving a gold-to-orange Trail that fades at both ends and sheds small fire and ember particles; all at
-- low opacity. opts: up (the arc's up, default world up), time (s to run the arc, default 0.4), width (trail width,
-- default 0.9), lod
function SolarKit.prominence(a: Vector3, b: Vector3, height: number, el, opts: any?)
	local o = opts or {}
	local up: Vector3 = o.up or Vector3.yAxis
	local time: number = o.time or 0.4
	local w: number = o.width or 0.9
	local lod: number = o.lod or 1
	local mid = (a + b) / 2 + up * height * 2 -- the Bezier control point (the arc peaks at about `height`)
	local function at(k: number): Vector3
		local u = 1 - k
		return a * (u * u) + mid * (2 * u * k) + b * (k * k)
	end
	local carrier = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(a) })
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, w * 0.5, 0)
	a0.Parent = carrier
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -w * 0.5, 0)
	a1.Parent = carrier
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.Lifetime = time * 0.9
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Texture = Common.Tex.Glow
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Color = Common.seq(el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.75 }, { 0.15, 0.5 }, { 0.7, 0.62 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 0.5 }, { 0.3, 1 }, { 1, 0.3 } })
	trail.Parent = carrier
	local att = Instance.new("Attachment")
	att.Parent = carrier
	local fire = Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 60 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, w * 1.2 }, { 1, w * 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 0.6, 0.65 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			LightEmission = 0.5,
		})
	)
	local embers = Common.emitter(
		att,
		FR.embers(el, {
			Rate = 18 * lod,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -6, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
		})
	)
	local t0 = os.clock()
	Kit.every(function()
		if not carrier.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / time, 0, 1)
		carrier.CFrame = CFrame.new(at(1 - (1 - k) ^ 1.5))
		if k >= 1 then
			fire.Enabled = false
			embers.Enabled = false
			trail.Enabled = false
			Common.cleanup(carrier, 0.6)
			return false
		end
		return true
	end)
end

-- ===== the flare burst =====

-- opts: radius (studs the ring races out to, default 6), size (look scale, 1 = a bolt's flare), budget / mine,
-- dim (true: a short world dim, worldOnly, 0.2 for 0.12 s), shake (default 0.3), sound (false = none),
-- scorch (false = none), loops (prominence loops along the ring; default by size), roll (s for the ring to reach
-- the edge; default 0.28), light (false = no floor light)
function SolarKit.flare(point: Vector3, normal: Vector3, el, opts: any?)
	local o = opts or {}
	local radius: number = o.radius or 6
	local size: number = o.size or 1
	local budget = o.budget or Kit.budget.new(point, o.mine)
	local lod = budget.lod
	local feet, up = FR.ground(point, 6)
	if (feet - point).Magnitude > 7 then -- high in the air (a bolt hitting a wall): no ground ring
		feet, up = point, normal
	end
	local roll: number = o.roll or 0.28

	if o.dim then
		Kit.stage({ from = point, worldOnly = true, world = 0.2, hold = 0.12, tint = el.Light })
	end
	-- frame one: a short capped star, sun rays snapping out, the corona blown open
	SolarKit.flash(point, el, 4 * size, 2)
	Kit.starFlash(point, el.Core, math.min(2.2 * size, 4), 2, { streak = false, pop = false })
	Mesh.play("LightRays", {
		cf = CFrame.new(point) * CFrame.Angles(0, math.random() * 6, 0),
		scale = 1.3 * size,
		grow = 1.9,
		time = 0.2,
		hold = 0,
		color = el.Secondary,
		spin = Vector3.new(0, 3, 0),
		alpha = { 0.15, 1 },
	})
	Mesh.energy("StarCorona", {
		cf = CFrame.new(point),
		scale = 0.9 * size,
		grow = 2.6,
		time = 0.16,
		hold = 0,
		alpha = { 0.25, 1 },
		dark = false,
	}, el)
	if o.sound ~= false then
		Common.sound("FlashBurst", point)
		Common.sound("OrbImpact", point)
	end
	Common.shake(o.shake or 0.3, 0.25, point, 40)
	Kit.flipBurst(point + up * 0.5, "FireBurstHD", math.max(2, math.floor(3 * size)), {
		Color = ColorSequence.new(HOT, el.Primary),
		Size = Common.nseq({ { 0, 2.2 * size }, { 1, 4.2 * size } }),
		Speed = NumberRange.new(4 * size, 9 * size),
		Drag = 5,
		Acceleration = Vector3.new(0, 5, 0),
		Lifetime = NumberRange.new(0.32, 0.46),
		LightEmission = 0.5,
	}, { budget = budget })

	-- the ring of fire racing out over the ground
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + up * 0.15, up),
		scale = Vector3.new(1, 4, 1),
		grow = Vector3.new(math.max(radius, 1.5), 0.2, math.max(radius, 1.5)),
		time = roll * 1.3,
		hold = 0.35,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	if radius >= 3 and budget:take("emitters", 1) >= 1 then
		local holder, lane = Common.anchor(CFrame.new(feet), roll + 1.2)
		local em = Common.emitter(
			lane,
			FR.burst({
				Color = ColorSequence.new(HOT, el.Primary),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Speed = NumberRange.new(4, 8),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 1.6 + radius * 0.08 }, { 1, 3 + radius * 0.16 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
				LightEmission = 0.5,
				Rate = 0,
			})
		)
		local t0 = os.clock()
		local per = if lod >= 1 then 3 elseif lod >= 0.5 then 2 else 1
		Kit.every(function()
			local k = math.clamp((os.clock() - t0) / roll, 0, 1)
			local r = 1 + (radius - 1) * (1 - (1 - k) ^ 2)
			if not holder.Parent then
				return false
			end
			for _ = 1, per do
				local a = math.random() * math.pi * 2
				lane.WorldPosition = feet + Vector3.new(math.cos(a) * r, 0.7, math.sin(a) * r)
				em:Emit(1)
			end
			return k < 1
		end)
	end

	-- +35 ms streak sparks, +70 ms prominence loops arching up along the ring
	task.delay(0.035, function()
		Kit.sparks(point, math.floor(28 * size), {
			el = el,
			spread = 180,
			speed = { 35 * size, 75 * size },
			life = { 0.18, 0.4 },
			gravity = 30,
			size = 0.22,
			budget = budget,
		})
	end)
	local loopN = o.loops or (if size >= 1.3 then 6 elseif size >= 1 then 4 else 3)
	if lod < 0.5 then
		loopN = math.min(loopN, 2)
	end
	for i = 1, loopN do
		task.delay(0.05 + i * 0.03, function()
			local a = (i / loopN) * math.pi * 2 + math.random() * 0.5
			local r = math.max(radius, 2) * (0.4 + math.random() * 0.4)
			local pos = feet + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			local span = (1.6 + math.random() * 1.2) * math.clamp(radius / 8, 0.6, 1.6)
			SolarKit.prominence(pos - tangent * span, pos + tangent * span, span * 1.1, el, { up = up, lod = lod })
		end)
	end

	-- the tail: embers drifting up, a thin dark smoke ring, a sun-shaped scorch
	task.delay(0.15, function()
		local n = budget:take("particles", math.floor(18 * size))
		if n > 0 then
			local _, att = Common.anchor(CFrame.new(feet + up * 0.6), 3)
			Common.burst(
				att,
				n,
				FR.embers(el, {
					Shape = Enum.ParticleEmitterShape.Disc,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(30, 30),
					Speed = NumberRange.new(3, 8),
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(0.8, 1.6),
				})
			)
		end
		if lod >= 0.5 then
			local jobs = {}
			local m = 6
			for i = 1, m do
				local a = (i / m) * math.pi * 2
				jobs[i] =
					{ at = feet + Vector3.new(math.cos(a) * radius * 0.9, 1.5, math.sin(a) * radius * 0.9), n = 1 }
			end
			Kit.emitMany(
				FR.smoke(el.Dark, {
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 1.5 + radius * 0.15 }, { 1, 3 + radius * 0.35 } }),
					Transparency = Common.nseq({ { 0, 0.62 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.5),
				}),
				jobs,
				{ lanes = 1, budget = budget }
			)
		end
	end)
	if o.scorch ~= false and (feet - point).Magnitude < 7 then
		Mesh.play("ScorchStar", {
			cf = Mesh.up(feet + up * 0.06, up, math.random() * 6),
			scale = Vector3.new(math.max(radius, 2) * 0.32, 0.3, math.max(radius, 2) * 0.32),
			time = 3,
			hold = 0.6,
			color = el.Dark,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.15, 1 },
		})
		Kit.groundMark("magma", feet, up, math.clamp(radius * 0.6, 2.5, 9), { el = el, budget = budget, coolTime = 2 })
	end
	if o.light ~= false then
		Kit.floorLight(feet, el.Light, math.max(radius * 1.6, 8), 2.4, 0.55, { budget = budget })
	end
	return budget
end

-- ===== a struck body =====

function SolarKit.body(victim: Model?, point: Vector3, el)
	local budget = Kit.budget.new(point, Kit.isMine(nil, victim))
	SolarKit.flash(point, el, 2.6, 2, { pop = false, streak = false })
	Kit.sparks(point, 10, { el = el, speed = { 18, 36 }, gravity = 30, life = { 0.15, 0.3 }, budget = budget })
	if victim then
		-- gold fire licking up the body for a moment (refreshes instead of stacking)
		FR.lasting("SolarFlareBody", victim, 0.7, function(torso)
			local fire = Common.emitter(
				torso,
				FR.flame({
					Color = Common.seq(el.Secondary, el.Primary),
					Rate = 26,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 5, 0),
					Size = Common.nseq({ { 0, 1.2 }, { 0.5, 1.6 }, { 1, 0.4 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.3, 0.45),
					LightEmission = 0.45,
				})
			)
			local embers = Common.emitter(
				torso,
				FR.embers(el, {
					Rate = 12,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(40, 40),
					Speed = NumberRange.new(2, 5),
					Lifetime = NumberRange.new(0.5, 0.9),
				})
			)
			return { fire, embers }
		end)
		FR.overlay(victim, el.Primary)
	else
		Kit.flipBurst(point, "FireBurstHD", 2, {
			Color = ColorSequence.new(HOT, el.Primary),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 2.8 } }),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.35, 0.5),
		}, { budget = budget })
	end
end

SolarKit.WHITE = WHITE
SolarKit.HOT = HOT

return SolarKit
