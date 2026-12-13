-- Light element pieces shared by the Light row looks (Phase E, 2026-12-10): Light Arrow, Radiant Slam, Sunray,
-- Star Orb, Light Barrier, Starfall, Light Tether, Blink, and the Heal glow. Look rules:
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1. Light = warm white-gold sunlight: a white-hot core, a gold rim,
-- sun-flare rays, lens streaks, lit motes hanging in the air; bright, but the brightness is in the SHAPES, not in
-- strong lights (one modest shadowless floor light per cast, bodies must not wash out). Never pink, never cartoony.
-- The dark neighbour for light is a warm brown haze and burnt, darkened ground (el.Dark).
-- Colours: Config.Spells.Elements.Light (gold Primary, pale gold Secondary, white Core, warm Light, brown Dark).
-- Meshes (Blender, Tools/VfxMeshes/vfxkit_e_light.py): LightBow, SunSigil, StarCorona, LightCurtain, HaloRing;
-- plus kit LightRays, Lance, RingThin, RingBand, StarSpike. Every use falls back when a mesh is missing.
--
-- Radiance.neon(name, color, alpha) -> MeshPart?           a Neon copy of a kit mesh
-- Radiance.pair(name, el, coreAlpha?, rimAlpha?, rimScale?) a white core copy inside a gold rim copy
-- Radiance.camFacing(center, spin?) -> CFrame              Y toward the camera (flat discs seen face-on)
-- Radiance.flare(at, el, size, opts)                       the sun-flare: star, rays disc, lens streak (2-3 frames)
-- Radiance.streak(at, el, size, time?)                     a wide flat lens streak
-- Radiance.motes(at, n, el, opts)                          lit dust motes drifting in the light (the quiet tail)
-- Radiance.glints(at, n, el, opts)                         small 4-point glints twinkling
-- Radiance.haze(at, n, el, opts)                           the warm dark haze (the dark neighbour)
-- Radiance.sunMark(pos, normal, size, el, opts) -> handle  the SunSigil burnt into the ground, cooling to dark
-- Radiance.halo(cf, r0, r1, time, el, opts)                a HaloRing (or RingThin) racing out and thinning
-- Radiance.charge(data, windUp, opts) -> handle            a small sun forming at a point (the Light charges)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Radiance = {}

local WHITE = Color3.new(1, 1, 1)
Radiance.WHITE = WHITE

function Radiance.neon(name: string, color: Color3, alpha: number?): MeshPart?
	return Mesh.clone(name, { Material = Enum.Material.Neon, Color = color, Transparency = alpha or 0 })
end

-- A white core copy inside a gold rim copy of one mesh. handle.place(cf, size) puts both (rim rimScale bigger);
-- handle.alpha(a) fades both; handle.destroy(). handle.tpl = the template size (nil without the mesh).
function Radiance.pair(name: string, el, coreAlpha: number?, rimAlpha: number?, rimScale: number?)
	local core = Radiance.neon(name, WHITE, coreAlpha or 0)
	local rim = Radiance.neon(name, el.Primary, rimAlpha or 0.45)
	local ca, ra, rs = coreAlpha or 0, rimAlpha or 0.45, rimScale or 1.25
	local h = { core = core, rim = rim, tpl = if core then core.Size else nil }
	function h.place(cf: CFrame, size: Vector3)
		if core then
			core.Size = size
			core.CFrame = cf
		end
		if rim then
			rim.Size = size * rs
			rim.CFrame = cf
		end
	end
	function h.alpha(a: number)
		if core then
			core.Transparency = ca + (1 - ca) * a
		end
		if rim then
			rim.Transparency = ra + (1 - ra) * a
		end
	end
	function h.destroy()
		if core then
			core:Destroy()
		end
		if rim then
			rim:Destroy()
		end
	end
	return h
end

function Radiance.camFacing(center: Vector3, spin: number?): CFrame
	local cam = workspace.CurrentCamera
	local to = if cam then (cam.CFrame.Position - center) else Vector3.zAxis
	return Mesh.up(center, if to.Magnitude > 0.1 then to.Unit else Vector3.zAxis, spin or math.random() * 6.28)
end

-- A wide flat lens streak (a squashed glow): the anamorphic line across a bright flash.
function Radiance.streak(at: Vector3, el, size: number, time: number?)
	local _, att = Common.anchor(CFrame.new(at), (time or 0.25) + 0.1)
	Common.burst(att, 1, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Squash = NumberSequence.new(-2.6),
		Size = Common.nseq({ { 0, size }, { 1, size * 1.6 } }),
		Transparency = Common.nseq({ { 0, 0.05 }, { 0.5, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(time or 0.25),
		Speed = NumberRange.new(0),
		ZOffset = 1.2,
	})
end

-- The sun-flare on a spawn or hit: a hard white-gold star (frames), a disc of thin rays facing the camera that
-- is cut after a few frames, a second gold ray disc turning and thinning out, and a lens streak.
-- opts: frames (3), rays (true), streak (true), pop (Kit star pop), budget.
function Radiance.flare(at: Vector3, el, size: number, opts: any?)
	local o = opts or {}
	Kit.starFlash(at, el.Primary, size, o.frames or 3, { pop = o.pop, core = WHITE })
	if o.rays ~= false and Mesh.has("LightRays") then
		Mesh.play("LightRays", { -- white burst of rays: 3 frames then cut
			cf = Radiance.camFacing(at),
			scale = size * 0.42,
			grow = 1.25,
			time = 0.05,
			cut = true,
			color = WHITE,
			alpha = { 0, 0.3 },
		})
		Mesh.play("LightRays", { -- the gold flare turning and thinning away
			cf = Radiance.camFacing(at),
			scale = size * 0.3,
			grow = 1.8,
			spin = Vector3.new(0, 1.2, 0),
			time = 0.26,
			hold = 0.1,
			color = el.Secondary,
			colorTo = el.Primary,
			alpha = { 0.1, 1 },
		})
	end
	if o.streak ~= false then
		Radiance.streak(at, el, size * 0.9, 0.22)
	end
end

-- Lit dust motes: tiny gold-white specks drifting slowly in the light, hanging in the air (the long quiet tail).
-- opts: speed {min,max} (2, 6), life {min,max} (1.2, 2.2), rise (0.8), spread (180), dir (NormalId Top), size (0.12)
function Radiance.motes(at: any, n: number, el, opts: any?): ParticleEmitter?
	local o = opts or {}
	local count = if o.budget then o.budget:take("particles", n) else Kit.budget.count(n, o.lod)
	if count <= 0 then
		return nil
	end
	local parent = at
	if typeof(at) == "Vector3" then
		local _, att = Common.anchor(CFrame.new(at), (o.life and o.life[2] or 2.2) + 0.3)
		parent = att
	end
	local sp = o.speed or { 2, 6 }
	local life = o.life or { 1.2, 2.2 }
	local sz = o.size or 0.12
	return Common.burst(parent, count, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 1.5,
		Size = Common.nseq({ { 0, 0 }, { 0.08, sz }, { 0.75, sz * 0.7 }, { 1, 0 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Speed = NumberRange.new(sp[1], sp[2]),
		Drag = 3,
		Acceleration = Vector3.new(0, o.rise or 0.8, 0),
		SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180),
		EmissionDirection = o.dir or Enum.NormalId.Top,
		Lifetime = NumberRange.new(life[1], life[2]),
	})
end

-- Small 4-point glints twinkling (crisp StarFlash4 picture when uploaded).
function Radiance.glints(at: any, n: number, el, opts: any?): ParticleEmitter?
	local o = opts or {}
	local count = if o.budget then o.budget:take("particles", n) else Kit.budget.count(n, o.lod)
	if count <= 0 then
		return nil
	end
	local parent = at
	if typeof(at) == "Vector3" then
		local _, att = Common.anchor(CFrame.new(at), 1.5)
		parent = att
	end
	local sp = o.speed or { 4, 12 }
	return Common.burst(parent, count, {
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0 }, { 0.15, o.size or 0.9 }, { 1, 0 } }),
		Speed = NumberRange.new(sp[1], sp[2]),
		Drag = 5,
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(-8, 8),
		Lifetime = NumberRange.new(0.3, o.life or 0.6),
		ZOffset = 0.5,
	})
end

-- The dark neighbour: a warm brown haze (light's "smoke"), drawn behind the glow.
function Radiance.haze(at: any, n: number, el, opts: any?)
	local o = opts or {}
	local props = Kit.flip("SmokeRoll", {
		Color = Common.seq(el.Dark, el.Dark:Lerp(Color3.fromRGB(60, 52, 44), 0.5)),
		LightEmission = 0,
		LightInfluence = 0.35,
		Size = o.size or Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 0.6 }, { 0.3, 0.55 }, { 1, 1 } }),
		Speed = o.speed or NumberRange.new(1.5, 4),
		Acceleration = Vector3.new(0, 2.5, 0),
		Lifetime = o.life or NumberRange.new(0.8, 1.2),
		ZOffset = -1,
	})
	return Kit.flipBurst(at, "SmokeRoll", n, props, { budget = o.budget })
end

-- A HaloRing (spoked ring of light; RingThin without it) lying in cf's XZ plane, racing from radius r0 to r1 in
-- `time`, full speed on frame one, getting thinner as it goes. opts: color (el.Secondary), alpha, thick, spin.
function Radiance.halo(cf: CFrame, r0: number, r1: number, time: number, el, opts: any?)
	local o = opts or {}
	local name = if Mesh.has("HaloRing") then "HaloRing" else "RingThin"
	local p = Radiance.neon(name, o.color or el.Secondary, o.alpha or 0)
	if not p then
		return
	end
	p.CFrame = cf
	local tpl = p.Size
	-- HaloRing: the ring itself is radius 1 of a 2.44-wide mesh (its spokes stick out past it)
	local half = if name == "HaloRing" then tpl.X / 2.44 else tpl.X / 2
	local a0 = o.alpha or 0
	local h = tpl.Y * (o.thick or 1)
	Kit.every(function(_dt, t)
		local k = t / time
		if k >= 1 or not p.Parent then
			p:Destroy()
			return false
		end
		local g = 1 - (1 - k) ^ 3
		local s = (r0 + (r1 - r0) * g) / half
		p.Size = Vector3.new(tpl.X * s, math.max(h * (1 - k), 0.01), tpl.Z * s)
		p.Transparency = a0 + (1 - a0) * math.max(0, (k - 0.25) / 0.75) ^ 1.4
		p.CFrame = cf * CFrame.Angles(0, (o.spin or 0) * t, 0)
		return true
	end)
end

-- The SunSigil burnt into the ground: white-hot on frame one, cooling white -> gold -> dim ember -> near-black,
-- getting thinner, fading after `life` (default 2.2). size = diameter. Without the mesh: the Kit rune mark.
-- opts: life, alpha (start, 0), spin (rad/s), budget. Returns { stop() } or nil.
function Radiance.sunMark(pos: Vector3, normal: Vector3?, size: number, el, opts: any?)
	local o = opts or {}
	local look = Kit.findGround(pos + (normal or Vector3.yAxis) * 0.5, normal or Vector3.yAxis, 8)
	if not look then
		return nil
	end
	local up: Vector3 = look.normal
	local base: Vector3 = look.position + up * 0.04
	local life = o.life or 2.2
	local core = Radiance.neon("SunSigil", WHITE, o.alpha or 0)
	local rim = Radiance.neon("SunSigil", el.Primary, 0.35)
	if not core then
		if rim then
			rim:Destroy()
		end
		return Kit.groundMark("rune", base, up, size, { el = el, life = life })
	end
	local tpl = core.Size
	local s = size / tpl.X
	local angle = math.random() * 6.28
	local dim = el.Dark:Lerp(Color3.fromRGB(20, 16, 12), 0.6)
	local stopped = false
	local stopT = life
	Kit.every(function(_dt, t)
		if not core.Parent then
			if rim then
				rim:Destroy()
			end
			return false
		end
		if stopped and t < stopT then
			stopT = t
		end
		local cool = math.clamp(t / life, 0, 1)
		local fade = math.clamp((t - stopT) / 0.6, 0, 1)
		local cf = Mesh.up(base, up, angle + (o.spin or 0) * t)
		local thin = math.max(1 - cool * 0.7, 0.25) * (1 - fade * 0.9)
		core.Size = Vector3.new(tpl.X * s, tpl.Y * 2.5 * thin, tpl.Z * s)
		core.CFrame = cf
		local c = if cool < 0.15
			then WHITE:Lerp(el.Secondary, cool / 0.15)
			elseif cool < 0.5 then el.Secondary:Lerp(el.Primary:Lerp(el.Dark, 0.5), (cool - 0.15) / 0.35)
			else el.Primary:Lerp(el.Dark, 0.5):Lerp(dim, (cool - 0.5) / 0.5)
		core.Color = c
		if cool > 0.6 then
			core.Material = Enum.Material.SmoothPlastic
		end
		core.Transparency = (o.alpha or 0) + (1 - (o.alpha or 0)) * math.max(fade, cool * 0.35)
		if rim then
			rim.Size = Vector3.new(tpl.X * s * 1.02, tpl.Y * 1.5 * thin, tpl.Z * s * 1.02)
			rim.CFrame = cf * CFrame.new(0, -0.01, 0)
			rim.Transparency = 0.35 + 0.65 * math.max(cool * 1.6, fade)
		end
		if fade >= 1 then
			core:Destroy()
			if rim then
				rim:Destroy()
			end
			return false
		end
		return true
	end)
	return {
		stop = function()
			stopped = true
		end,
	}
end

-- ===== the charge: a small sun forming at a point =====

-- opts: point (function(char) -> Vector3?, default the spell's Source), size (final core radius, 0.35),
--       corona (true: a StarCorona turning round it), floor (true: a growing floor light), glint (true)
-- Returns { stop(cancelled), position() } or nil.
function Radiance.charge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local function where(): Vector3?
		if o.point then
			return o.point(char)
		end
		return Common.castPoint(char, data.spell)
	end
	local p0 = where()
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local R = o.size or 0.35
	local sun = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.1,
		CFrame = CFrame.new(p0),
		Color = el.Core,
	})
	local skin = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.2,
		CFrame = CFrame.new(p0),
		Color = el.Primary,
		Transparency = 0.55,
	})
	local att = Instance.new("Attachment")
	att.Parent = sun
	local pull = Common.emitter(att, { -- streaks of light pulled in from all round
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.06 }, { 1, 0.11 } }),
		Speed = NumberRange.new(-14, -10),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		Rate = 50 * lod,
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local glow = Common.emitter(att, { -- the soft gold glow
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(1),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 24,
		LockedToPart = true,
	})
	local motes = Common.emitter(att, { -- motes lit by it, drifting up off it
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 2, 0),
		Drag = 2,
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 18 * lod,
	})
	local corona = if o.corona ~= false then Radiance.pair("StarCorona", el, 0.15, 0.6, 1.2) else nil
	local light = if o.floor ~= false and lod > 0.3
		then Kit.floorLight(p0, el.Light, 8, 1.2, 0.35, { grow = windUp, lod = lod })
		else nil
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })
	Common.sound("BeamCharge", p0)
	local done = false
	local glinted = false
	local last = p0
	local h = {}
	function h.position(): Vector3
		return last
	end
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		pull.Enabled = false
		glow.Enabled = false
		motes.Enabled = false
		sun.Transparency = 1
		skin.Transparency = 1
		Common.cleanup(sun, 1)
		Common.cleanup(skin, 0.1)
		if corona then
			corona.destroy()
		end
		if light then
			Kit.popLight(light, cancelled)
		end
		if cancelled then
			Kit.sparks(last, 10, { el = el, speed = { 6, 14 }, gravity = 25, life = { 0.2, 0.35 }, lod = lod })
			Radiance.motes(last, 10, el, { speed = { 1, 3 }, life = { 0.5, 0.9 }, lod = lod })
			Common.sound("CastFizzle", last)
		end
	end
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			h.stop(false)
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = where() or last
		last = p
		local flick = 1 + math.sin(t * 33) * 0.06
		local r = (0.08 + (R - 0.08) * e) * flick
		sun.CFrame = CFrame.new(p)
		sun.Size = Vector3.one * r * 2
		skin.CFrame = sun.CFrame
		skin.Size = Vector3.one * r * 2.7
		glow.Size = NumberSequence.new(1 + 5 * R * e)
		if corona and corona.tpl then
			local d = r * 5
			corona.place(
				CFrame.new(p) * CFrame.Angles(t * 1.3, t * 2.1, 0),
				corona.tpl * (d / math.max(corona.tpl.Y, 0.01))
			)
		end
		if o.glint ~= false and not glinted and k >= 0.8 then
			glinted = true
			Kit.starFlash(p, el.Core, 2.5 + 4 * R, 2, { pop = false })
		end
		return true
	end)
	return h
end

return Radiance
