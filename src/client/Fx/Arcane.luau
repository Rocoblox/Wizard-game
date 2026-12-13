-- Arcane element pieces shared by the Arcane spell looks (Phase C, 2026-12-10): ArcaneBolt, ForceSlam, ArcaneOrb,
-- ArcaneWall, ArcaneHook, ArcaneBeam, ArcaneDash, ArcaneRain. Look rules: Docs/VfxReference/VFX_OVERHAUL_PLAN.md
-- section 1; reference: the fighter reel (fighter_breakdown.md): blue-white energy with white-hot cores, thin
-- rings and crescents, runes, a star on every spawn and hit, dark smoke and dark rock next to the glow.
-- Colours come from Config.Spells.Elements.Arcane (electric blue rim, cyan highlight, white-hot core, navy dark).
-- GOLD is Elements.Light.Primary, used only as a thin "force" accent on the heavy hits (fighter reel: gold = force).
--
-- Arcane.palmCharge(data, windUp, opts) -> { stop(cancelled) }   the energy forming at the spell's Source
-- Arcane.gyro(opts) -> handle            a cage of thin crossed rings spinning round a moving centre
-- Arcane.ring(cf, r0, r1, time, color, opts)   a flat thin ring racing out and thinning (cf Y = its normal)
-- Arcane.crossSlash / Arcane.risingSlashes      thin crescents at a hit
-- Arcane.overlayNear(center, radius, caster, color, race)   hit overlay on the bodies in an area
-- Arcane.smoke / Arcane.embers           SmokeRoll / EmberSpecks presets (the dark neighbour, the quiet tail)
-- Arcane.sigil(pos, normal, size, opts) -> { stop() }   the crisp RuneSigil mesh drawn on the ground (telegraph)
-- Arcane.shatter(at, count, el, opts)   faceted LanceShard pieces flying apart (crystal breaking)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Arcane = {}

Arcane.WHITE = Color3.new(1, 1, 1)
Arcane.GOLD = Common.Config.Spells.Elements.Light.Primary
Arcane.ROCK = Color3.fromRGB(24, 26, 34) -- dark rock thrown out of the heavy hits
Arcane.DUST = Color3.fromRGB(150, 150, 160) -- cool grey dust

-- ===== small helpers =====

function Arcane.every(fn: (number, number) -> boolean)
	Kit.every(fn)
end

function Arcane.neon(name: string, color: Color3, alpha: number?): MeshPart?
	return Mesh.clone(name, { Material = Enum.Material.Neon, Color = color, Transparency = alpha or 0 })
end

function Arcane.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- The point just off the open right palm (R15: the palm faces the hand's -X), `out` studs away from it;
-- without an R15 hand: the spell's Source point.
function Arcane.palm(char: Model, spellId: string, out: number): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local dir = (-cf.RightVector + Vector3.yAxis * 0.5).Unit
		return cf.Position - cf.UpVector * 0.15 + dir * (hand.Size.X * 0.5 + out)
	end
	return Common.castPoint(char, spellId)
end

function Arcane.smoke(color: Color3, props)
	local base = Kit.flip("SmokeRoll", {
		Color = ColorSequence.new(color),
		LightEmission = 0,
		LightInfluence = 0.4,
	})
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

function Arcane.embers(el, props)
	local base = Kit.flip("EmberSpecks", {
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.16 }, { 0.6, 0.1 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	})
	if not Kit.hasFlip("EmberSpecks") then -- the fallback (Specs) is one dot: no grid
		base.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		base.FlipbookMode = nil
	end
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- ===== rings =====

-- A flat ring mesh (RingThin or RingBand) lying in cf's XZ plane, growing from radius r0 to r1 (studs) in `time`,
-- full speed on frame one, getting THINNER as it goes (look rule 3).
-- opts: name ("RingThin"), material (Neon), alpha (start transparency, 0), thick (height multiplier, 1),
-- spin (radians/s round its own Y).
function Arcane.ring(cf: CFrame, r0: number, r1: number, time: number, color: Color3, opts: any?)
	local o = opts or {}
	local p = Mesh.clone(o.name or "RingThin", {
		Material = o.material or Enum.Material.Neon,
		Color = color,
		Transparency = o.alpha or 0,
		CFrame = cf,
	})
	if not p then
		local _, att = Common.anchor(cf * CFrame.Angles(-math.pi / 2, 0, 0), time + 0.1)
		Common.sharpRing(att, color, Color3.new(0, 0, 0), r0 * 2, r1 * 2, time)
		return
	end
	local tpl = p.Size
	local a0 = o.alpha or 0
	local h = tpl.Y * (o.thick or 1)
	local half = tpl.X / 2
	local spin = o.spin or 0
	local function size(r: number, hk: number): Vector3
		local s = r / half
		return Vector3.new(tpl.X * s, math.max(h * hk, 0.01), tpl.Z * s)
	end
	p.Size = size(r0, 1)
	Kit.every(function(_dt, t)
		local k = t / time
		if k >= 1 or not p.Parent then
			p:Destroy()
			return false
		end
		local g = 1 - (1 - k) ^ 3
		p.Size = size(r0 + (r1 - r0) * g, math.max(1 - k, 0.05))
		p.Transparency = a0 + (1 - a0) * math.max(0, (k - 0.3) / 0.7) ^ 1.5
		if spin ~= 0 then
			p.CFrame = cf * CFrame.Angles(0, spin * t, 0)
		end
		return true
	end)
end

-- A white ring, a coloured one a beat later and a dark twin just outside it (the dark neighbour on the floor).
function Arcane.shockRings(at: Vector3, normal: Vector3, r: number, el, time: number?)
	local t = time or 0.3
	local cf = Mesh.up(at + normal * 0.08, normal)
	Arcane.ring(cf, r * 0.12, r, t * 0.8, Arcane.WHITE, { name = "RingBand", thick = 0.5 })
	Arcane.ring(
		cf * CFrame.Angles(0, 1.1, 0),
		r * 0.1,
		r * 0.85,
		t * 1.2,
		el.Secondary,
		{ name = "RingBand", thick = 0.8, alpha = 0.05 }
	)
	Arcane.ring(cf * CFrame.Angles(0, 1.1, 0), r * 0.11, r * 0.89, t * 1.2, el.Dark, {
		name = "RingBand",
		thick = 0.8,
		alpha = 0.35,
		material = Enum.Material.SmoothPlastic,
	})
end

-- ===== the gyroscope cage =====
-- n thin rings round centre() (a function returning a Vector3, nil ends it), each turning on its own tilted axis.
-- handle.radius / handle.alpha can be changed every frame; handle.burst(r1, time) flings them out and thins them;
-- handle.stop() removes them at once.
function Arcane.gyro(opts)
	local n = opts.count or 3
	local colors = opts.colors or { Arcane.WHITE }
	local rings = {}
	for i = 1, n do
		local p = Arcane.neon("RingThin", colors[(i - 1) % #colors + 1], opts.alpha or 0.1)
		if p then
			table.insert(rings, {
				part = p,
				tpl = p.Size,
				axis = CFrame.Angles(math.random() * math.pi, math.random() * math.pi, 0),
				rate = (if i % 2 == 0 then -1 else 1) * (opts.spin or 6) * (0.8 + math.random() * 0.5),
				thick = 1 + i * 0.35,
			})
		end
	end
	local h = { radius = opts.radius or 1, alpha = opts.alpha or 0.1, alive = true }
	local bursting: { r1: number, time: number, t0: number, r0: number }? = nil
	function h.stop()
		h.alive = false
		for _, r in ipairs(rings) do
			r.part:Destroy()
		end
	end
	function h.burst(r1: number, time: number)
		bursting = { r1 = r1, time = time, t0 = os.clock(), r0 = h.radius }
	end
	Kit.every(function(_dt, t)
		if not h.alive then
			return false
		end
		local c = opts.centre()
		if not c then
			h.stop()
			return false
		end
		local radius, thin, alpha = h.radius, 1, h.alpha
		if bursting then
			local k = (os.clock() - bursting.t0) / bursting.time
			if k >= 1 then
				h.stop()
				return false
			end
			radius = bursting.r0 + (bursting.r1 - bursting.r0) * (1 - (1 - k) ^ 3)
			thin = math.max(1 - k, 0.05)
			alpha = alpha + (1 - alpha) * k * k
		end
		for _, r in ipairs(rings) do
			local s = radius / (r.tpl.X / 2)
			r.part.Size = Vector3.new(r.tpl.X * s, math.max(r.tpl.Y * r.thick * thin, 0.01), r.tpl.Z * s)
			r.part.CFrame = CFrame.new(c) * r.axis * CFrame.Angles(t * r.rate * 0.3, t * r.rate, 0)
			r.part.Transparency = alpha
		end
		return true
	end)
	return h
end

-- ===== slashes =====

-- Two thin crescents crossing in an X over a hit, facing out of the surface (35 ms apart, look rule 4).
function Arcane.crossSlash(pos: Vector3, normal: Vector3, el, size: number, colors: { Color3 }?)
	local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local c = colors or { el.Secondary, el.Primary }
	for i = 1, 2 do
		task.delay((i - 1) * 0.035, function()
			-- the crescent lies in the plane facing the viewer side of the surface: Y = n
			local cf = Mesh.up(pos + n * 0.4, n, (i - 1) * math.pi / 2 + math.random() * 0.4 + 0.6)
			Kit.slash(cf, {
				el = el,
				color = c[(i - 1) % #c + 1],
				size = size,
				time = 0.2,
				hold = 0.15,
				sweep = (if i == 1 then 1 else -1) * 0.8,
			})
		end)
	end
end

-- Crescent ribbons rising and curling up out of an impact (fighter reel f193-f210).
function Arcane.risingSlashes(p: Vector3, el, count: number, colors: { Color3 }, height: number?)
	for i = 1, count do
		task.delay(0.02 + (i - 1) * 0.03, function()
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local look = (Vector3.yAxis * 1.4 + out).Unit
			local faceN = out:Cross(Vector3.yAxis).Unit
			local base = p + out * (1.5 + math.random() * 2.5) + Vector3.new(0, 0.8 + math.random() * (height or 2), 0)
			local cf = CFrame.fromMatrix(base, faceN:Cross(-look), faceN, -look)
			Kit.slash(cf, {
				el = el,
				color = colors[(i - 1) % #colors + 1],
				variant = "SlashThinB",
				size = (3 + math.random() * 2) * 0.42,
				time = 0.24,
				hold = 0.15,
				sweep = (if i % 2 == 0 then 1 else -1) * (0.9 + math.random() * 0.4),
				drift = Vector3.new(0, 14, 0) + out * 4,
			})
		end)
	end
end

-- ===== bodies =====

-- Hit overlay on every body (not the caster) within `radius` of `center`, reached `race` seconds after the hit at
-- the edge (look only: the server decides who really takes damage).
function Arcane.overlayNear(center: Vector3, radius: number, caster: Instance?, color: Color3, race: number?)
	for _, victim in ipairs(Targets.all()) do
		local vr = Targets.root(victim)
		if victim ~= caster and vr then
			local d = (vr.Position - center).Magnitude
			if d <= radius then
				task.delay(0.02 + d / radius * (race or 0), function()
					Kit.hitOverlay(victim, color)
				end)
			end
		end
	end
end

-- ===== the charge at the Source =====

-- The arcane energy forming at the spell's Source while it charges (W-037): a 2-frame spark, then a white-hot
-- heart wrapped in a cyan skin that swells to full size by the release, a cage of thin rings spinning round it
-- and tightening, streak sparks pulled in, small arcs snapping to the fingers, a navy wisp, a small floor light,
-- and a 4-point star glint just before it lets go (the "about to release" cue, fighter reel f175).
-- opts: size (final heart radius, default 0.45), rings (count, 2), cage (cage radius at the start, 1.6),
--       point (function(char, r) -> Vector3?, default Arcane.palm), arcs (true), gold (true: one ring in gold)
function Arcane.palmCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(char:GetPivot().Position, Kit.isMine(char, nil))
	local R1 = o.size or 0.45
	local R0 = R1 * 0.2
	local point = o.point or function(c: Model, r: number)
		return Arcane.palm(c, data.spell, r)
	end
	local p0 = point(char, R0)
	if not p0 then
		return nil
	end
	local done = false
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R0 * 2,
		CFrame = CFrame.new(p0),
		Color = el.Core,
	})
	local skin = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R0 * 3,
		CFrame = CFrame.new(p0),
		Color = el.Secondary,
		Transparency = 0.6,
		Parent = heart,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local halo = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 22,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(R0 * 6),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 2 } }),
		Rate = math.floor(40 * lod + 0.5),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-13, -9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		att,
		Arcane.smoke(el.Dark, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.6),
		})
	)
	local light: PointLight? = nil
	if lod > 0.3 then
		light = Common.light(heart, el.Light, 4, 0.2)
	end
	local cage0 = o.cage or 1.6
	local ringColors = if o.gold == false
		then { Arcane.WHITE, el.Secondary }
		else { Arcane.WHITE, el.Secondary, Arcane.GOLD }
	local cage = Arcane.gyro({
		count = o.rings or 2,
		colors = ringColors,
		radius = cage0,
		alpha = 0.25,
		spin = 7,
		centre = function()
			return if heart.Parent and not done then heart.Position else nil
		end,
	})
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })
	Common.sound("CastCharge", heart)

	local handle = {}
	local nextArc = 0
	local glinted = false
	Kit.every(function(dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then -- safety: the release / cancel never came
			task.defer(handle.stop, false)
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = R0 + (R1 - R0) * e
		local p = point(char, r)
		if not p then
			return true
		end
		local flicker = 1 + (math.random() - 0.5) * 0.1
		heart.CFrame = CFrame.new(p)
		heart.Size = Vector3.one * r * 1.5 * flicker
		skin.CFrame = heart.CFrame
		skin.Size = Vector3.one * r * 2.3 * flicker
		halo.Size = NumberSequence.new(r * 5)
		pull.Rate = (25 + 90 * k) * lod
		cage.radius = cage0 + (r * 1.8 - cage0) * e
		cage.alpha = 0.45 - 0.35 * k
		if light then
			light.Range = 4 + 5 * e
			light.Brightness = (0.2 + 0.9 * e) * flicker
		end
		nextArc -= dt
		if o.arcs ~= false and nextArc <= 0 and lod >= 0.5 then
			nextArc = 0.07 - 0.03 * k
			local d = Arcane.randomUnit()
			Common.arc(p + d * r, p + d * (r + 0.4 + 0.7 * k), el.Core, 0.04, 0.05, nil, 3)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(heart.Position, el.Secondary, 2.4 + 2 * R1, 3, { pop = false })
		end
		return true
	end)

	function handle.position(): Vector3
		return heart.Position
	end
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
		skin.Transparency = 1
		if light then
			light.Enabled = false
		end
		cage.stop()
		Common.cleanup(heart, 1)
		if cancelled then
			-- it collapses: sparks drop out, a puff of navy smoke
			Kit.sparks(p, 12, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Common.burst(
				att,
				3,
				Arcane.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 0.5 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- A charge that draws nothing (for spells whose Form module already draws the charge).
Arcane.NoCharge = {
	charge = function(_data, _windUp)
		return nil
	end,
}

-- ===== Blender meshes (vfxkit_c_arcane.py, asset VfxKitArcaneC) =====

-- The rune telegraph: the RuneSigil mesh (a crisp magic circle of thin lines) drawn on the ground, a white Neon
-- copy (opts.core, never clearer than opts.alpha) inside a faint cyan one (opts.color), popping in from a little smaller under a small star, turning slowly, holding
-- `life` seconds (or until stop()), then fading out by thinning. size = diameter. Without the mesh (or ground):
-- Kit.groundMark "rune" with the same options.
function Arcane.sigil(pos: Vector3, normal: Vector3?, size: number, opts: any?)
	local o = opts or {}
	local el = o.el
	local look = Kit.findGround(pos, normal or Vector3.yAxis, o.reach or 8)
	local white = look and Arcane.neon("RuneSigil", o.core or Arcane.WHITE, 1)
	if not look or not white then
		if white then
			white:Destroy()
		end
		return Kit.groundMark("rune", pos, normal, size, o)
	end
	local glow = Arcane.neon("RuneSigil", o.color or (el and el.Secondary) or Arcane.WHITE, 1)
	local tpl = white.Size
	local up = look.normal
	local at = look.position + up * 0.06
	local life = o.life or 2
	local spin = o.spin or 0.6
	local fadeAt = life
	local stopped = false
	Kit.starFlash(at + up * 0.3, o.color or (el and el.Secondary) or Arcane.WHITE, math.min(size * 0.35, 6), 2, {
		pop = false,
		streak = false,
	})
	Kit.every(function(_dt, t)
		if not white.Parent then
			if glow then
				glow:Destroy()
			end
			return false
		end
		local grow = 1 - (1 - math.clamp(t / 0.16, 0, 1)) ^ 3
		local fade = math.clamp((t - fadeAt) / 0.25, 0, 1)
		if fade >= 1 then
			white:Destroy()
			if glow then
				glow:Destroy()
			end
			return false
		end
		local d = size * (0.7 + 0.3 * grow)
		local sc = d / tpl.X
		local thin = math.max(1 - fade, 0.05)
		local cf = Mesh.up(at, up, t * spin)
		white.Size = Vector3.new(tpl.X * sc, tpl.Y * thin, tpl.Z * sc)
		white.CFrame = cf
		white.Transparency = math.max(1 - grow * 0.9 + fade * 0.9 + math.sin(t * 17) * 0.03, o.alpha or 0)
		if glow then
			glow.Size = Vector3.new(tpl.X * sc * 1.02, tpl.Y * 2 * thin, tpl.Z * sc * 1.02)
			glow.CFrame = cf * CFrame.new(0, -0.02, 0)
			glow.Transparency = 1 - grow * 0.55 + fade * 0.55
		end
		return true
	end)
	return {
		stop = function(_self)
			if not stopped then
				stopped = true
				fadeAt = 0
			end
		end,
	}
end

local SHARDS = { "LanceShardA", "LanceShardB", "LanceShardC" }

-- Faceted crystal pieces (the LanceShard set) flying apart from `at`: white and cyan Neon, spinning, falling,
-- cooling to blue and fading. opts: dir (main direction, default up), spread (0..1), speed {min, max}, scale,
-- gravity, time. Without the meshes: CrystalShardC.
function Arcane.shatter(at: Vector3, count: number, el, opts: any?)
	local o = opts or {}
	local dir: Vector3 = o.dir or Vector3.yAxis
	local spread = o.spread or 0.8
	local sp = o.speed or { 12, 26 }
	local have = Mesh.has(SHARDS[1])
	for i = 1, count do
		local name = if have then SHARDS[(i - 1) % 3 + 1] else "CrystalShardC"
		local out = (dir + Arcane.randomUnit() * spread * 1.5).Unit
		Mesh.play(name, {
			cf = CFrame.new(at + Arcane.randomUnit() * 0.3) * Mesh.randomTurn(),
			scale = (o.scale or 1) * (0.7 + math.random() * 0.6),
			vel = out * (sp[1] + math.random() * (sp[2] - sp[1])),
			gravity = o.gravity or 60,
			spin = Arcane.randomUnit() * 16,
			time = (o.time or 0.7) * (0.8 + math.random() * 0.4),
			hold = 0.5,
			color = if i % 3 == 0 then Arcane.WHITE else el.Secondary,
			colorTo = el.Primary,
			alpha = { 0, 1 },
		})
	end
end

return Arcane
