-- Shared pieces for the Epic Dark Flame family (Epic wave 2, Fire + Shadow + a Form: Fx/DarkFlameBolt, Slam, Beam,
-- Orb, Wall, Rain, Hook, Dash). Palette: Config Elements.DarkFlame (black fire with a deep violet edge; violet,
-- never pink or magenta, W-042). The recipe comes from the Rare Fx/DarkFlame.luau: black fire can't glow, so every
-- black flame rides on a wider violet flame behind it. The violet is the rim, a pale violet heat at the root is the
-- hot core, the black is the fire itself. Each spell still draws its own shapes (W-038); this only holds what they
-- share.
-- Review fix (2026-12-10): the fire sheets (FireLoop / FireBurstHD) keep their own orange-red colours, so tinting
-- them violet came out red / salmon-pink, and turned at random angles their thin tongues read as glass shards. All
-- Dark Flame fire now uses the GREYSCALE soft flame sheet FireFlip (tints cleanly), kept upright (fire rises), and
-- sparks, streaks and magma cracks are soft round violet glows instead.
--
-- DK.black / DK.violet / DK.smoke / DK.embers / DK.glow   emitter presets (DK.FLAME: the flame flipbook name)
-- DK.flipBurst(at, name, n, props, opts)  Kit.flipBurst, but DK.FLAME flames stay upright
-- DK.sparks(at, n, opts) / DK.streaks(color, props)  soft violet glow embers (Kit.sparks / FR.streaks options)
-- DK.mark(pos, n, size, o)  scorched ground with a soft violet glow cooling off it (o: el, coolTime, budget)
-- DK.burnOn(part, el, o)    black fire burning on a box part (a patch of ground, a strip, a body) -> handle
-- DK.charge(data, windUp, o) black fire catching at a point that follows the caster (palm, between the palms)
-- DK.burst(point, n, el, budget, o)  a black-fire blast: a short violet star, violet fire under black fire bursting
--                            out, a thin violet ring, black smoke (see-through), violet glow embers
-- DK.scorch(pos, n, size, el, budget, cool)  scorched ground with a violet glow cooling to black
-- DK.hit(point, el, data, size)  a struck body: black fire licks off it; it flashes violet (once a second at most)

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local DK = {}

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- the flame: a greyscale soft flame tongue (4x4 OneShot: licks up, thins into wisps, burns out)
DK.FLAME = "FireFlip"
local GLOW = Common.Tex.GlowSoft or Common.Tex.Glow
local UPRIGHT = NumberRange.new(-12, 12)
local SWAY = NumberRange.new(-25, 25)

local function upright(p)
	if p.Rotation == nil then
		p.Rotation = UPRIGHT
	end
	p.RotSpeed = p.RotSpeed or SWAY
	p.Squash = nil
	p.Orientation = nil
	return p
end

function DK.flame(props)
	local p = merge({}, props)
	local rot, spin = p.Rotation, p.RotSpeed
	local base = Kit.flip(DK.FLAME, {
		Rotation = rot or UPRIGHT,
		RotSpeed = spin or SWAY,
		LightInfluence = 0,
	})
	p.Rotation, p.RotSpeed = nil, nil
	return merge(base, p)
end

-- the black fire itself: no glow, near-black with a hint of violet at the tips; it fades in a moment after the
-- violet so the pale-violet root shows first (the hot core)
function DK.black(el, props)
	return DK.flame(merge({
		Color = Common.seq(el.Dark, el.Dark, el.Dark:Lerp(el.Primary, 0.3)),
		Transparency = Common.nseq({ { 0, 0.35 }, { 0.15, 0.05 }, { 0.7, 0.25 }, { 1, 1 } }),
		LightEmission = 0,
		LightInfluence = 0,
		Brightness = 1,
	}, props))
end

-- its deep violet edge (a little bigger, behind the black): pale violet where it is born (the hot core), deep
-- violet as it licks up
function DK.violet(el, props)
	return DK.flame(merge({
		Color = Common.seq(el.Core, el.Light, el.Primary),
		LightEmission = 1,
		Brightness = 1.6,
		ZOffset = -0.4,
	}, props))
end

-- a soft round deep-violet glow (halo behind the fire, a comet's body light)
function DK.glow(el, props)
	return merge({
		Texture = GLOW,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.5,
		Size = NumberSequence.new(2),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3),
		Speed = NumberRange.new(0),
		ZOffset = -0.8,
	}, props)
end

-- thin black smoke with a violet cast, always see-through (never hides a player)
function DK.smoke(el, props)
	return FR.smoke(
		el.Dark:Lerp(el.Primary, 0.12),
		merge({ Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }) }, props)
	)
end

-- soft round glowing embers (no streak or spark frames)
function DK.embers(el, props)
	return merge({
		Texture = GLOW,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.3 }, { 0.6, 0.2 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.15 }, { 1, 1 } }),
		Rotation = NumberRange.new(0),
	}, props)
end

-- Kit.flipBurst; the DK.FLAME tongues stay upright (a random turn makes them read as shards)
function DK.flipBurst(at: any, name: string, count: number, props: any?, opts: any?)
	local p = merge({}, props)
	if name == DK.FLAME then
		upright(p)
		if p.LightInfluence == nil then
			p.LightInfluence = 0
		end
	end
	return Kit.flipBurst(at, name, count, p, opts)
end

-- Kit.sparks's options (el, dir, spread, speed, life, gravity, budget, lod), drawn as soft violet glow embers that
-- drift up instead of hard spark streaks
function DK.sparks(at: any, n: number, o: any?)
	local opt = o or {}
	local el = opt.el
	local pos: Vector3 = if typeof(at) == "Vector3"
		then at
		elseif typeof(at) == "CFrame" then at.Position
		else at.WorldPosition
	local sp = opt.speed or { 20, 40 }
	local lf = opt.life or { 0.2, 0.4 }
	local spread = opt.spread or (if opt.dir then 35 else 180)
	local dir: Vector3 = opt.dir or Vector3.yAxis
	if dir.Magnitude < 0.1 then
		dir = Vector3.yAxis
	end
	local _, att = Common.anchor(CFrame.lookAt(pos, pos + dir.Unit), (lf[2] or lf[1]) * 2 + 0.8)
	return Kit.flipBurst(
		att,
		"GlowSoft",
		n,
		DK.embers(el, {
			FlipbookLayout = Enum.ParticleFlipbookLayout.None,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(spread, spread),
			Speed = NumberRange.new(sp[1] * 0.35, (sp[2] or sp[1]) * 0.35),
			Drag = 3,
			Acceleration = Vector3.new(0, 5, 0),
			Lifetime = NumberRange.new(lf[1] * 2, (lf[2] or lf[1]) * 2),
			Size = Common.nseq({ { 0, 0.45 }, { 0.6, 0.28 }, { 1, 0 } }),
		}),
		{ budget = opt.budget, lod = opt.lod }
	)
end

-- FR.streaks's arguments, drawn as soft round glow embers (no stretched squares)
function DK.streaks(color: ColorSequence, props)
	local p = merge({
		Texture = GLOW,
		Color = color,
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
	}, props)
	p.Squash = nil
	p.Orientation = nil
	return p
end

-- scorched ground with a soft violet glow pooled on it that cools off (instead of magma cracks), and a few glow
-- embers rising. o: el, coolTime (2), budget, life
function DK.mark(pos: Vector3, n: Vector3?, size: number, o: any?)
	local opt = o or {}
	local el = opt.el
	local up: Vector3 = n or Vector3.yAxis
	local g = Ground.find(pos + up, up, 6)
	if not g then
		return
	end
	local cool: number = opt.coolTime or 2
	Ground.scorch(g.position, g.normal, size * 1.1, opt.life or (cool + 1.5), 0.15)
	local _, att = Common.anchor(CFrame.lookAt(g.position + g.normal * 0.1, g.position + g.normal), cool + 0.5)
	-- the glow lies flat on the ground: a particle facing its (upward) velocity
	Kit.flipBurst(att, "GlowSoft", 2, {
		Texture = GLOW,
		FlipbookLayout = Enum.ParticleFlipbookLayout.None,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.01),
		Color = Common.seq(el.Light, el.Primary, el.Dark),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.4,
		Size = Common.nseq({ { 0, size * 0.7 }, { 0.2, size * 0.8 }, { 1, size * 0.6 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 0.6, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(cool),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	}, { budget = opt.budget })
	DK.sparks(g.position, math.ceil(size * 1.5), {
		el = el,
		dir = g.normal,
		spread = 50,
		speed = { 6, 16 },
		life = { 0.4, 0.8 },
		budget = opt.budget,
	})
end

-- ===== a patch of black fire on a box part =====
-- o: size (flame height-ish, studs), rate (flames per second), lod, smoke (false = none), embers (false = none),
--    up (Acceleration up, 6), disc (true: a round patch on a flat square part)
function DK.burnOn(part: BasePart, el, o: any?)
	local opt = o or {}
	local size: number = opt.size or 1.6
	local rate: number = opt.rate or 12
	local lod: number = opt.lod or 1
	local up: number = opt.up or 6
	local shape = if part:IsA("BasePart") and part.Size.Magnitude > 1.5 then Enum.ParticleEmitterShape.Box else nil
	if opt.disc then -- a round patch (the part is a flat X-Z square: its cylinder volume is the disc)
		shape = Enum.ParticleEmitterShape.Cylinder
	end
	local list: { ParticleEmitter } = {}
	local function add(props)
		if shape then
			props.Shape = shape
			props.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		end
		table.insert(list, Common.emitter(part, props))
	end
	add(DK.violet(el, {
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(8, 8),
		Speed = NumberRange.new(1, 2.5),
		Acceleration = Vector3.new(0, up, 0),
		Size = Common.nseq({ { 0, size * 0.7 }, { 0.45, size * 1.25 }, { 1, size * 0.25 } }),
		Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.75),
		Rate = rate * math.max(lod, 0.4),
	}))
	add(DK.black(el, {
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(8, 8),
		Speed = NumberRange.new(1, 2.5),
		Acceleration = Vector3.new(0, up, 0),
		Size = Common.nseq({ { 0, size * 0.55 }, { 0.45, size }, { 1, size * 0.2 } }),
		Transparency = Common.nseq({ { 0, 0.08 }, { 0.7, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.75),
		Rate = rate * math.max(lod, 0.4),
		ZOffset = 0.2,
	}))
	if opt.smoke ~= false and lod > 0.3 then
		add(DK.smoke(el, {
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, size * 0.8 }, { 1, size * 2.4 } }),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = rate * 0.25,
			ZOffset = -1,
		}))
	end
	if opt.embers ~= false and lod >= 0.5 then
		add(DK.embers(el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(2, 5),
			Drag = 1,
			Lifetime = NumberRange.new(0.6, 1),
			Rate = rate * 0.4,
		}))
	end
	local handle = { emitters = list }
	function handle.scale(k: number) -- brighter / bigger burning (a flare), or smaller (guttering out)
		for i, e in ipairs(list) do
			if i <= 2 then
				local s = if i == 1 then 1.25 else 1
				e.Size = Common.nseq({ { 0, size * 0.6 * s * k }, { 0.45, size * s * k }, { 1, size * 0.2 * s * k } })
			end
		end
	end
	function handle.stop()
		for _, e in ipairs(list) do
			e.Enabled = false
		end
	end
	return handle
end

-- ===== charge: black fire catching at a point =====
-- o: where = function() -> Vector3? (the point; default the spell's Source), size (studs across at full charge,
--    1), pull (violet sparks drawn in, true), light (true), ground = Vector3? (cracks under the caster)
function DK.charge(data, windUp: number, o: any?)
	local opt = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local where = opt.where or function()
		return Common.castPoint(char, data.spell)
	end
	local p0 = where()
	if not p0 then
		return nil
	end
	local full: number = opt.size or 1
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.08,
		CFrame = CFrame.new(p0),
		Color = el.Core,
		Material = Enum.Material.Neon,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local top = Instance.new("Attachment")
	top.Parent = heart
	local rim = Common.emitter(
		att,
		DK.violet(el, {
			LockedToPart = true,
			Rate = 40,
			Size = NumberSequence.new(0.4),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-260, 260),
		})
	)
	local black = Common.emitter(
		att,
		DK.black(el, {
			LockedToPart = true,
			Rate = 40,
			Size = NumberSequence.new(0.3),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Speed = NumberRange.new(0.2, 0.6),
			RotSpeed = NumberRange.new(-260, 260),
			ZOffset = 0.3,
		})
	)
	local tongues = Common.emitter(
		top,
		DK.black(el, {
			Rate = 14,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.08 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
		})
	)
	local pull
	if opt.pull ~= false then
		pull = Common.emitter(att, {
			Texture = GLOW,
			Rate = 30 * lod,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 1,
			Brightness = 2,
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.08 } }),
			Speed = NumberRange.new(-12, -8),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.14),
			LockedToPart = true,
		})
		pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end
	local wisp = Common.emitter(
		top,
		DK.smoke(el, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.6 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	local light = if opt.light == false
		then nil
		else Kit.floorLight(p0, el.Light, 9 + full * 2, 1.6, 0.35, { grow = windUp })
	if opt.ground then
		DK.mark(opt.ground, Vector3.yAxis, 3 + full * 2, { el = el, coolTime = windUp + 1.2 })
	end
	Kit.starFlash(p0, el.Primary, 1.4, 2, { pop = false, streak = false })
	Common.sound(opt.sound or "FlameCast", heart)

	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = (0.12 + 0.88 * e) * full * 0.5
		local p = where()
		if not p then
			return true
		end
		local wob = 1 + math.sin(t * 23) * 0.06
		heart.CFrame = CFrame.new(p)
		heart.Size = Vector3.one * r * 0.45 * wob
		rim.Size = Common.nseq({ { 0, r * 2.4 }, { 1, r * 3 } })
		black.Size = Common.nseq({ { 0, r * 1.8 }, { 1, r * 2.3 } })
		tongues.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 0.4 } })
		if pull then
			pull.Rate = (25 + 70 * k) * lod
		end
		top.WorldCFrame = CFrame.new(p + Vector3.new(0, r * 0.6, 0))
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d ~= wisp then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
		if cancelled then
			if light then
				Kit.popLight(light, true)
			end
			DK.sparks(p, 12, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			DK.flipBurst(
				p,
				"SmokeRoll",
				3,
				DK.smoke(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2.2 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	handle.heart = heart
	return handle
end

-- ===== a black-fire blast =====
-- o: size (1 = a bolt hit), victim, mine, ring (true), smoke (true), star (true), up (Vector3 the fire rolls toward)
function DK.burst(point: Vector3, n: Vector3, el, budget, o: any?)
	local opt = o or {}
	local s: number = opt.size or 1
	local center = point + n * 1.1 * s
	local _, att = Common.anchor(CFrame.lookAt(center, center + n), 3)
	if opt.star ~= false then
		Kit.starFlash(center, el.Primary, 7 * s, 2, { core = el.Core })
	end
	-- violet fire bursting out, black fire bursting just in front of it (the black reads against the violet)
	DK.flipBurst(att, DK.FLAME, math.ceil(5 * s), {
		Color = Common.seq(el.Secondary, el.Primary),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(80, 80),
		Speed = NumberRange.new(5 * s, 10 * s),
		Drag = 4,
		Acceleration = Vector3.new(0, 6, 0),
		Size = Common.nseq({ { 0, 1.8 * s }, { 0.5, 3.6 * s }, { 1, 4.4 * s } }),
		Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.35, 0.5),
		LightEmission = 0.6,
		ZOffset = -0.4,
	}, { budget = budget })
	DK.flipBurst(att, DK.FLAME, math.ceil(4 * s), {
		Color = Common.seq(el.Dark, el.Dark:Lerp(el.Primary, 0.3)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(4 * s, 8 * s),
		Drag = 4,
		Acceleration = Vector3.new(0, 6, 0),
		Size = Common.nseq({ { 0, 1.4 * s }, { 0.5, 2.8 * s }, { 1, 3.4 * s } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.35, 0.5),
		LightEmission = 0,
		LightInfluence = 0,
		ZOffset = 0.2,
	}, { budget = budget })
	task.delay(0.035, function()
		DK.sparks(center, math.floor(22 * s), {
			el = el,
			dir = n,
			spread = 85,
			speed = { 25 * s, 50 * s },
			life = { 0.2, 0.4 },
			gravity = 40,
			budget = budget,
		})
	end)
	if opt.ring ~= false then
		task.delay(0.06, function()
			local g = Ground.find(point + n, Vector3.yAxis, 5)
			local gp = if g then g.position else point
			local gn = if g then g.normal else Vector3.yAxis
			Mesh.play("RingThin", {
				cf = Mesh.up(gp + gn * 0.15, gn),
				scale = Vector3.new(0.8 * s, 3, 0.8 * s),
				grow = Vector3.new(4.5, 0.2, 4.5),
				time = 0.3,
				hold = 0.05,
				color = el.Primary,
				alpha = { 0.15, 1 },
				dark = el.Dark,
			})
		end)
	end
	if opt.smoke ~= false and budget.lod > 0.3 then
		task.delay(0.15, function()
			if att.Parent then
				Common.burst(
					att,
					Kit.budget.count(4, budget.lod),
					DK.smoke(el, {
						SpreadAngle = Vector2.new(60, 60),
						Speed = NumberRange.new(2, 5),
						Acceleration = Vector3.new(0, 4, 0),
						Size = Common.nseq({ { 0, 2 * s }, { 1, 5 * s } }),
						Lifetime = NumberRange.new(0.9, 1.3),
					})
				)
			end
		end)
	end
	Kit.floorLight(point, el.Light, 10 * s, 1.8, 0.45, { budget = budget })
	if opt.victim then
		FR.overlay(opt.victim, el.Primary)
	end
end

-- ===== scorched ground: a violet glow cooling to black =====
function DK.scorch(pos: Vector3, n: Vector3, size: number, el, budget, cool: number?)
	DK.mark(pos, n, size, { el = el, budget = budget, coolTime = cool or 2 })
end

-- ===== a struck body =====
local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function DK.hit(point: Vector3, el, data, size: number?)
	local victim = data and data.victim
	if victim then
		local now = os.clock()
		if now - (lastHit[victim] or -10) < 0.4 then
			return
		end
		lastHit[victim] = now
	end
	local s = size or 1
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, victim))
	Kit.starFlash(point, el.Primary, 2.6 * s, 2, { pop = false })
	local dir: Vector3 = (data and data.dir) or Vector3.yAxis
	if dir.Magnitude < 0.1 then
		dir = Vector3.yAxis
	end
	local _, att = Common.anchor(CFrame.lookAt(point, point + dir.Unit), 1.5)
	DK.flipBurst(
		att,
		DK.FLAME,
		3,
		DK.violet(el, {
			EmissionDirection = Enum.NormalId.Front,
			Size = Common.nseq({ { 0, 1.2 * s }, { 1, 2.8 * s } }),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 7, 0),
			Lifetime = NumberRange.new(0.4, 0.55),
			SpreadAngle = Vector2.new(45, 45),
		}),
		{ budget = budget }
	)
	DK.flipBurst(
		att,
		DK.FLAME,
		2,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			Size = Common.nseq({ { 0, 0.9 * s }, { 1, 2.1 * s } }),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 7, 0),
			Lifetime = NumberRange.new(0.4, 0.55),
			SpreadAngle = Vector2.new(40, 40),
			ZOffset = 0.3,
		}),
		{ budget = budget }
	)
	DK.sparks(point, 8, { el = el, dir = dir, spread = 60, speed = { 18, 36 }, gravity = 30, budget = budget })
	FR.overlay(victim, el.Primary)
end

return DK
