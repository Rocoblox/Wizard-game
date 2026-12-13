-- Eclipse Bolt look (Epic pilot, Light + Shadow + Bolt = a Bolt made of Eclipse, Wizard Combo Spells §6; Blind, big
-- damage). Server: Forms/Bolt.luau (BoltFire / BoltEnd) + Forms/AfterBurst.luau (SpellStep "dark", "burst"). Look
-- rules: Phase C/E (Docs/VfxReference/KIT.md). Colours: Config Elements.Eclipse (a black disc in a white-gold
-- corona, near-black darkness). Reads as Eclipse (its dark sun with the Blender "EclipseCorona", "the area goes dark,
-- then bursts with light", Fx/Eclipse.luau) but is its own spell (W-038): not a sun hung over an area, but a small
-- black sun thrown flat and fast, that leaves a pocket of night where it lands and then bursts. The world dim is
-- kept short (owner): only a 0.2 s hold while the pocket of night is there.
--
-- In plain words, phase by phase:
--   charge   (pose "EclipseBolt": the right hand drawn back at the hip, palm up, the left hand forward) a small
--            dark sun forms in the right palm: a black disc growing, a thin white-gold corona turning round its
--            edge, gold motes pulled in, a dark wisp curling off it.
--   release  a 2-frame gold star at the hand, a thin gold ring punched along the throw, a puff of dark smoke.
--   flight   the black sun flies with its corona always facing you, a white-gold streak behind it with a dark
--            smoke wake, gold motes shed; flying low it leaves a faint dark smudge on the floor.
--   impact   a hard gold star (3 frames), gold streak sparks; a struck body flashes gold.
--   dark     (AfterBurst, server) where it struck, the light is sucked in: dark smoke rolls inward over a circle
--            of AfterBurst.Radius, a black disc swells in the middle with its corona brightening, a thin gold ring
--            marks the edge, specks are pulled in; the world around dims for a moment (short).
--   burst    the light breaks out: a white-gold sun-flare, a spoked halo and a thin ring racing to the edge, gold
--            rays on the floor, the darkness torn away outward as smoke, gold streak sparks, a sun sigil burnt in
--            that cools; bodies caught flash gold.
--   hit      a small gold star on the body; it flashes gold (once a second at most).
--
-- Interface: EclipseBolt.charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau
-- Own), dark / burst (SpellStep), EclipseBolt.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local EclipseBolt = {}

local NIGHT = Color3.fromRGB(40, 36, 50)

type Sun = { ball: BasePart, corona: BasePart?, inner: BasePart?, size: number, at: Vector3 }

local function makeSun(el, size: number): Sun
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size,
		Color = el.Dark,
		Material = Enum.Material.SmoothPlastic,
	})
	local corona = Mesh.clone("EclipseCorona", { Material = Enum.Material.Neon, Color = el.Primary })
	local inner = Mesh.clone("EclipseCorona", { Material = Enum.Material.Neon, Color = el.Core, Transparency = 0.3 })
	if not corona then
		corona = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary })
	end
	return { ball = ball, corona = corona, inner = inner, size = size, at = Vector3.zero }
end

-- the sun at `at`, `size` across, corona facing the camera and turning; flare widens the corona
local function placeSun(s: Sun, at: Vector3, size: number, t: number, flare: number?)
	s.at, s.size = at, size
	s.ball.Size = Vector3.one * size
	s.ball.CFrame = CFrame.new(at)
	local face = Radiance.camFacing(at, t * 0.5)
	local f = flare or 1
	if s.corona then
		local tpl = if s.corona.Name == "EclipseCorona" then 3.35 else 2
		local k = size * 0.5 * 1.04 * f
		s.corona.Size = Vector3.new(tpl * k, 0.02 * k + 0.02, tpl * k)
		s.corona.CFrame = face
	end
	if s.inner then
		local k = size * 0.5 * (1 + (f - 1) * 0.6)
		s.inner.Size = Vector3.new(3.35 * k * 0.8, 0.02, 3.35 * k * 0.8)
		s.inner.CFrame = face * CFrame.Angles(0, -t * 0.8, 0)
	end
end

local function sunParts(s: Sun): { BasePart }
	local list = { s.ball }
	if s.corona then
		table.insert(list, s.corona)
	end
	if s.inner then
		table.insert(list, s.inner)
	end
	return list
end

local function goldMotesIn(att: Attachment, el, rate: number): ParticleEmitter
	return Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.05 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.InAndOut,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = NumberRange.new(-7, -5),
		Lifetime = NumberRange.new(0.25, 0.35),
		Rate = rate,
	})
end

-- ===== charge: a small dark sun in the right palm =====

function EclipseBolt.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local sun = makeSun(el, 0.15)
	placeSun(sun, p0, 0.15, 0)
	Kit.starFlash(p0, el.Primary, 1.6, 2, { pop = false, streak = false })
	local _, att = Common.anchor(CFrame.new(p0), windUp + 1)
	local pull = goldMotesIn(att, el, 36 * lod)
	local wisp = Common.emitter(att, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Dark, NIGHT),
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 0.4 }, { 1, 1.2 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, 2, 0),
		Lifetime = NumberRange.new(0.5, 0.7),
		Rate = 8 * math.max(lod, 0.5),
	})
	Common.sound("CastCharge", p0)
	local done = false
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell)
		if p then
			placeSun(sun, p, 0.15 + 0.85 * (1 - (1 - k) ^ 2), t)
			att.WorldPosition = p
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			pull.Enabled = false
			wisp.Enabled = false
			if cancelled then
				Kit.fade(sunParts(sun), 0.25, { thin = "XZ" })
				Common.sound("CastFizzle", sun.at)
			else
				for _, p in ipairs(sunParts(sun)) do
					p:Destroy()
				end
			end
		end,
	}
end

-- ===== the bolt (Fx/Bolt.luau Own) =====

local suns: { [BasePart]: { sun: Sun, t: number, nextSmudge: number } } = setmetatable({}, { __mode = "k" }) :: any

function EclipseBolt.muzzle(origin: Vector3, dir: Vector3, el, _data)
	Kit.starFlash(origin, el.Primary, 4, 2, { pop = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(origin + dir * 1.5, dir),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(2.5, 0.2, 2.5),
		vel = dir * 12,
		time = 0.18,
		hold = 0,
		color = el.Primary,
		alpha = { 0, 1 },
	})
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Common.burst(att, 4, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Dark, NIGHT),
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
		Speed = NumberRange.new(4, 8),
		Drag = 4,
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Front,
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	Common.sound("BoltCast", origin)
end

function EclipseBolt.make(origin: Vector3, _dir: Vector3, el, data)
	local sun = makeSun(el, 1.2)
	placeSun(sun, origin, 1.2, 0)
	local core = sun.ball
	local lod = Kit.budget.lod(origin, Kit.isMine(data.caster))
	-- the white-gold streak behind it
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.35, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.35, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.16
	trail.LightEmission = 1
	trail.Texture = Common.Tex.Swoosh
	trail.Color = Common.seq(el.Core, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.FaceCamera = true
	trail.Parent = core
	local mid = Instance.new("Attachment")
	mid.Parent = core
	-- the dark smoke wake and gold motes shed behind it
	Common.emitter(mid, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Dark, NIGHT),
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Speed = NumberRange.new(0.2, 1),
		Lifetime = NumberRange.new(0.3, 0.45),
		Rate = 40 * math.max(lod, 0.5),
	})
	Common.emitter(mid, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 30 * lod,
	})
	suns[core] = { sun = sun, t = 0, nextSmudge = 0 }
	return core
end

function EclipseBolt.step(entry, pos: Vector3, _dir: Vector3, dt: number)
	local s = suns[entry.core]
	if not s then
		entry.core.CFrame = CFrame.new(pos)
		return
	end
	s.t += dt
	placeSun(s.sun, pos, 1.2, s.t * 3)
	s.nextSmudge -= dt
	if s.nextSmudge <= 0 then -- flying low: a faint dark smudge on the floor under it
		s.nextSmudge = 0.06
		local g = Ground.find(pos, Vector3.yAxis, 4)
		if g then
			Ground.scorch(g.position, g.normal, 1.6, 0.8, 0.7)
		end
	end
end

function EclipseBolt.stop(entry, _data)
	local s = suns[entry.core]
	if s then
		suns[entry.core] = nil
		for _, p in ipairs(sunParts(s.sun)) do
			if p ~= entry.core then
				Kit.fade(p, 0.1, { thin = "XZ" })
			end
		end
	end
	entry.core.Transparency = 1
	Common.cleanup(entry.core, 0.5)
end

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		EclipseBolt.hit(data.point or Vector3.zero, el, data)
	end
end

function EclipseBolt.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function EclipseBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	if data.fizzle then
		Kit.starFlash(point, el.Primary, 3, 2, { pop = false, streak = false })
		return
	end
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	Kit.starFlash(point + n * 0.5, el.Primary, 8, 3, { core = el.Core })
	task.delay(0.035, function()
		Kit.sparks(point + n * 0.5, 26, {
			el = el,
			dir = n,
			spread = 70,
			speed = { 40, 80 },
			life = { 0.15, 0.35 },
			gravity = 40,
			budget = budget,
		})
	end)
	overlay(entry, data, el)
	Common.sound("BoltImpact", point)
	Common.shake(0.25, 0.15, point, 40)
end

-- ===== the pocket of night and its burst (Forms/AfterBurst.luau, SpellStep) =====

local pockets: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

function EclipseBolt.dark(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = data.radius or 8
	local delay: number = data.delay or 0.45
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local floor = if look then look.position else point
	local up = if look then look.normal else Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local at = floor + up * 2.5
	-- the black disc swelling, its corona brightening
	local sun = makeSun(el, 0.3)
	placeSun(sun, at, 0.3, 0)
	local alive = true
	Kit.every(function(_dt, t)
		if not alive or not sun.ball.Parent then
			return false
		end
		local k = math.clamp(t / delay, 0, 1)
		placeSun(sun, at, 0.3 + 2.2 * (1 - (1 - k) ^ 2), t, 1 + 0.3 * k)
		return true
	end)
	-- dark smoke rolling inward over the circle, specks pulled in
	local _, att = Common.anchor(CFrame.new(floor + up * 0.8), delay + 2)
	local holder = att.Parent :: BasePart
	holder.Size = Vector3.new(r * 2, 0.5, r * 2)
	local inward = Common.emitter(holder, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(el.Dark, NIGHT),
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, r * 0.35 }, { 1, r * 0.2 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.3 }, { 1, 0.8 } }),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Speed = NumberRange.new(r * 1.4, r * 1.8),
		Lifetime = NumberRange.new(delay * 0.8, delay),
		Rate = 30 * math.max(budget.lod, 0.5),
	})
	local heart = Instance.new("Attachment")
	heart.Parent = sun.ball
	local pull = goldMotesIn(heart, el, 0)
	pull.Speed = NumberRange.new(-12, -9)
	pull.Rate = 50 * budget.lod
	budget:take("emitters", 2)
	-- a thin gold ring marks the edge
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.45 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(floor + up * 0.08, up)
		Common.cleanup(ring, delay + 1)
	end
	-- the world around dims for a moment (short: owner)
	local stage = Kit.stage({ from = point, worldOnly = true, world = 0.4, hold = math.min(delay, 0.2), pulse = false })
	Common.sound("CloudCast", point)
	pockets[key(data)] = {
		sun = sun,
		emitters = { inward, pull },
		ring = ring,
		stage = stage,
		stop = function()
			alive = false
		end,
	}
	-- safety: if the burst never comes, the night still ends
	task.delay(delay + 1, function()
		local p = pockets[key(data)]
		if p then
			pockets[key(data)] = nil
			p.stop()
			Kit.fade(sunParts(p.sun), 0.2, { thin = "XZ" })
			for _, e in ipairs(p.emitters) do
				e.Enabled = false
			end
		end
	end)
end

function EclipseBolt.burst(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = data.radius or 8
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local floor = if look then look.position else point
	local n = if look then look.normal else Vector3.yAxis
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local p = pockets[key(data)]
	pockets[key(data)] = nil
	local at = floor + n * 2.5
	if p then
		p.stop()
		for _, e in ipairs(p.emitters) do
			e.Enabled = false
		end
		if p.ring then
			Kit.fade(p.ring, 0.1)
		end
		-- the corona blasts outward and the disc collapses
		local sun = p.sun
		local s0 = sun.size
		at = sun.at
		Kit.every(function(_dt, t)
			local k = math.clamp(t / 0.22, 0, 1)
			if not sun.ball.Parent then
				return false
			end
			placeSun(sun, at, math.max(s0 * (1 - k * 1.2), 0.05), k, 1 + 2.5 * k)
			if sun.corona then
				sun.corona.Transparency = k
			end
			if sun.inner then
				sun.inner.Transparency = 0.3 + 0.7 * k
			end
			if k >= 1 then
				for _, q in ipairs(sunParts(sun)) do
					q:Destroy()
				end
				return false
			end
			return true
		end)
	end
	-- frame one: the sun-flare (white-hot 0.1 s), a floor light
	Radiance.flare(at, el, 14, { budget = budget })
	Kit.floorLight(floor, el.Light, r * 1.6, 2, 0.5, { budget = budget })
	-- +35 ms: a spoked halo and a thin ring racing to the edge, gold rays on the floor
	task.delay(0.035, function()
		Radiance.halo(Mesh.up(floor + n * 0.25, n), 1, r * 1.15, 0.35, el)
		Mesh.play("RingThin", {
			cf = Mesh.up(floor + n * 0.15, n),
			scale = Vector3.new(1, 4, 1),
			grow = Vector3.new(r * 1.1, 0.15, r * 1.1),
			time = 0.3,
			hold = 0.12,
			color = el.Core,
			alpha = { 0, 1 },
		})
		if Mesh.has("LightRays") then
			Mesh.play("LightRays", {
				cf = Mesh.up(floor + n * 0.2, n, math.random() * 6.28),
				scale = r * 0.5,
				grow = 2,
				spin = Vector3.new(0, 0.8, 0),
				time = 0.3,
				hold = 0.12,
				color = el.Secondary,
				colorTo = el.Primary,
				alpha = { 0, 1 },
			})
		end
	end)
	-- +60 ms: gold streak sparks; the darkness torn away outward as smoke
	task.delay(0.06, function()
		Kit.sparks(at, 40, {
			el = el,
			dir = n,
			spread = 85,
			speed = { 50, 100 },
			life = { 0.2, 0.45 },
			gravity = 45,
			drag = 4,
			budget = budget,
		})
		local _, low = Common.anchor(CFrame.lookAt(floor + n * 0.8, floor + n * 2), 3)
		Kit.flipBurst(low, "SmokeRoll", 10, {
			Color = Common.seq(el.Dark, NIGHT),
			LightEmission = 0,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 2.5 }, { 1, r * 0.6 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(r * 2, r * 2.6),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 6),
			EmissionDirection = Enum.NormalId.Right,
			Lifetime = NumberRange.new(0.7, 1),
		}, { budget = budget })
	end)
	-- tail: a sun sigil burnt into the ground, cooling; a few lit motes
	Radiance.sunMark(floor, n, r * 1.1, el, { life = 1.8, spin = 0.2 })
	task.delay(0.15, function()
		Radiance.motes(floor + n * 2, 12, el, { budget = budget })
	end)
	Common.sound("FlashBurst", floor)
	Common.shake(if mine then 0.5 else 0.2, 0.25, floor, 50)
end

-- ===== a struck body =====

local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function EclipseBolt.hit(point: Vector3, el, data)
	local victim = data and data.victim
	if not victim then
		return
	end
	local now = os.clock()
	if now - (lastHit[victim] or -10) < 1 then
		return
	end
	lastHit[victim] = now
	Kit.starFlash(point, el.Primary, 3.5, 2, { pop = false })
	Kit.hitOverlay(victim, el.Primary, 0.5)
end

return EclipseBolt
