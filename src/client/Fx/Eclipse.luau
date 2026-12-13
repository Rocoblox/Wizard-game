-- Eclipse look (Rare Reaction Shadow + Light, Form Pillar, Source BothHands, Phase E wave 2; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). "The area goes dark, then bursts with light" (Blind, big
-- damage). Colours: Config Elements.Eclipse (a black disc with a white-gold corona, the darkness near-black).
-- A big one, so it is staged (Kit.stage, world only: the world darkens, the corona and the burst stay bright).
-- Called through Fx/Earth.luau (PillarOwn: PillarCast -> warn, PillarRise -> rise) and Fx/Charge.luau (OWN).
-- The Blind on the victims is drawn by Void.blind (server Status "Blind"; their screen darkens: ShadowVision).
--
-- In plain words, phase by phase:
--   charge   (pose "Eclipse": both hands raised high overhead, holding something between them) a dark sun forms
--            between the palms: a black disc growing, a thin white-gold corona (Blender "EclipseCorona") turning
--            round its edge with wavy streamers, gold motes pulled in; the world around the caster starts to dim.
--   warning  (1.0 s, so it can be escaped) the dark sun hangs high over the aimed spot and the area goes dark: a
--            pool of shadow spreads over the whole circle, dark smoke rolls low inside it, a thin gold ring marks
--            its edge, the world dims further; the corona slowly widens and brightens, cold specks drift down.
--   rise     the light breaks through. Frame one: a huge white-gold sun-flare at the sun and a column of light
--            slamming down to the ground (white core, gold rim) that thins out in 0.25 s; the corona blasts
--            outward and the black disc collapses; a spoked halo, a thin white ring and a low gold light wall race
--            out along the ground to the edge; a burst of thin gold rays on the floor; gold streak sparks; the
--            darkness is torn away outward as dark smoke; FOV kick (stage pulse); a short floor light; every body
--            in the circle flashes gold.
--   tail     a sun sigil burnt into the ground cooling white -> gold -> dark, lit motes and a warm haze hanging.
-- Visual only: the server hits and blinds people (Forms/Pillar.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local Eclipse = {}

local SKY = 13 -- studs above the spot where the dark sun hangs
local SUN = 4.5 -- studs across, the dark sun over the spot

type Sun = { ball: BasePart, corona: BasePart?, inner: BasePart?, size: number, at: Vector3, spin: number }

-- the darkness and the stages, per cast (so the rise can end them)
local casts: { [string]: { sun: Sun?, parts: { BasePart }, emitters: { ParticleEmitter }, stage: any? } } = {}
local charging: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any -- caster -> charge stage

local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

-- ===== the dark sun =====

local function makeSun(el, size: number): Sun
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size,
		Color = el.Dark,
		Material = Enum.Material.SmoothPlastic,
	})
	local corona = Mesh.clone("EclipseCorona", { Material = Enum.Material.Neon, Color = el.Primary })
	local inner = Mesh.clone("EclipseCorona", { Material = Enum.Material.Neon, Color = el.Core, Transparency = 0.2 })
	if not corona then -- without the mesh: a thin ring
		corona = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary })
	end
	return { ball = ball, corona = corona, inner = inner, size = size, at = Vector3.zero, spin = 0 }
end

-- place the sun at `at`, `size` across, corona facing the camera and turning
local function placeSun(s: Sun, at: Vector3, size: number, t: number, flare: number?)
	s.at, s.size = at, size
	s.ball.Size = Vector3.one * size
	s.ball.CFrame = CFrame.new(at)
	local face = Radiance.camFacing(at, t * 0.4)
	local f = flare or 1
	if s.corona then
		-- EclipseCorona's ring is radius 1 in a 3.35-wide mesh; RingThin's radius 1 in 2 studs
		local tpl = if s.corona.Name == "EclipseCorona" then 3.35 else 2
		local k = (size * 0.5 * 1.04) * f
		s.corona.Size = Vector3.new(tpl * k, 0.02 * k + 0.02, tpl * k)
		s.corona.CFrame = face
	end
	if s.inner then
		local k = size * 0.5 * 1.0 * (1 + (f - 1) * 0.6)
		s.inner.Size = Vector3.new(3.35 * k * 0.8, 0.02, 3.35 * k * 0.8)
		s.inner.CFrame = face * CFrame.Angles(0, -t * 0.7, 0)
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

-- ===== charge: a dark sun between the raised hands =====

function Eclipse.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local sun = makeSun(el, 0.2)
	placeSun(sun, p0, 0.2, 0)
	Kit.starFlash(p0, el.Primary, 2, 2, { pop = false, streak = false })
	local _, att = Common.anchor(CFrame.new(p0), windUp + 1)
	local pull = Common.emitter(att, { -- gold motes pulled in to the disc
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.05 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.InAndOut,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = NumberRange.new(-7, -5),
		Lifetime = NumberRange.new(0.25, 0.35),
		Rate = 40 * lod,
	})
	-- the world around the caster starts to dim (held through the warning; ended by the rise or a cancel)
	local stage = Kit.stage({ manual = true, from = p0, worldOnly = true, world = 0.35, desaturate = 0.2 })
	charging[char] = stage
	Common.sound("CloudCast", p0)
	local done = false
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell)
		if p then
			placeSun(sun, p, 0.2 + 1.4 * (1 - (1 - k) ^ 2), t)
			att.WorldPosition = p
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			pull.Enabled = false
			if cancelled then
				charging[char] = nil
				stage:release()
				Kit.fade(sunParts(sun), 0.25, { thin = "XZ" })
			else
				-- thrown up to the sky: a 2-frame star and it is gone (the warning's sun takes over)
				Kit.starFlash(sun.at, el.Primary, 4, 2, { core = el.Core })
				for _, p in ipairs(sunParts(sun)) do
					p:Destroy()
				end
			end
		end,
	}
end

-- ===== warning: the area goes dark =====

function Eclipse.warn(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 1
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local c =
		{ sun = nil :: Sun?, parts = {} :: { BasePart }, emitters = {} :: { ParticleEmitter }, stage = nil :: any }
	casts[key(data)] = c

	-- the stage moves from the caster to the spot: darker now
	local old = charging[data.caster]
	charging[data.caster] = nil
	c.stage = Kit.stage({ manual = true, from = point, worldOnly = true, world = 0.6, desaturate = 0.3 })
	if old then
		task.delay(0.05, function()
			old:release()
		end)
	end

	-- the dark sun hanging over the spot, slowly widening
	local sky = point + normal * SKY
	local sun = makeSun(el, SUN)
	c.sun = sun
	placeSun(sun, sky, SUN * 0.8, 0)
	Kit.starFlash(sky, el.Primary, 6, 2, { core = el.Core })
	local t0 = os.clock()
	Kit.every(function()
		if not sun.ball.Parent or casts[key(data)] ~= c then
			return false
		end
		local t = os.clock() - t0
		local k = math.clamp(t / warning, 0, 1)
		placeSun(sun, sky - normal * k * 1.5, SUN * (0.8 + 0.25 * k), t, 1 + 0.25 * k)
		return true
	end)

	-- the pool of shadow spreading over the circle
	local look = Kit.findGround(point + normal, normal, 8)
	local floor = if look then look.position else point
	local up = if look then look.normal else normal
	local pool = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, 2, 2),
		CFrame = CFrame.lookAt(floor + up * 0.05, floor + up) * CFrame.Angles(0, math.rad(90), 0),
		Color = el.Dark,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.3,
	})
	Common.tween(pool, 0.3, { Size = Vector3.new(0.05, r * 2, r * 2) }, Enum.EasingStyle.Quad)
	table.insert(c.parts, pool)
	-- the thin gold ring at its edge (where it can be escaped)
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.1 })
	if ring then
		local s = r / (ring.Size.X / 2)
		ring.Size = Vector3.new(ring.Size.X * s, ring.Size.Y * 2.5, ring.Size.Z * s)
		ring.CFrame = Mesh.up(floor + up * 0.1, up)
		table.insert(c.parts, ring)
		local r0 = os.clock()
		Kit.every(function()
			if not ring.Parent then
				return false
			end
			ring.CFrame = Mesh.up(floor + up * 0.1, up, (os.clock() - r0) * -0.5)
			return true
		end)
	end
	-- dark smoke rolling low inside it, cold specks drifting down out of the dark sun
	local holder = Common.anchor(CFrame.lookAt(floor + up * 0.8, floor + up * 3), warning + 3)
	holder.Size = Vector3.new(r * 1.6, r * 1.6, 0.4)
	if budget:take("emitters", 2) >= 2 then
		table.insert(
			c.emitters,
			Common.emitter(
				holder,
				Kit.flip("SmokeRoll", {
					Color = Common.seq(el.Dark, Color3.fromRGB(30, 28, 44)),
					LightEmission = 0,
					LightInfluence = 0.3,
					Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(0.5, 1.5),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(80, 80),
					Lifetime = NumberRange.new(0.8, 1.1),
					Rate = 22 * budget.lod,
				})
			)
		)
		local _, satt = Common.anchor(CFrame.lookAt(sky, sky - up), warning + 2)
		table.insert(
			c.emitters,
			Common.emitter(satt, {
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Secondary, el.Primary),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
				Speed = NumberRange.new(4, 9),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(35, 35),
				Lifetime = NumberRange.new(0.8, 1.2),
				Rate = 18 * budget.lod,
			})
		)
	end
	Common.sound("CloudCast", point)
	Common.sound("PillarWarn", point)
	Common.shake(0.15, warning, point, 40)
	-- safety: if the rise never comes, clear up
	task.delay(warning + 1.5, function()
		if casts[key(data)] == c then
			casts[key(data)] = nil
			if c.stage then
				c.stage:release()
			end
			for _, p in ipairs(c.parts) do
				Kit.fade(p, 0.3)
			end
			if c.sun then
				Kit.fade(sunParts(c.sun), 0.3)
			end
			for _, e in ipairs(c.emitters) do
				e.Enabled = false
			end
		end
	end)
end

-- ===== rise: the light bursts out =====

function Eclipse.rise(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)
	local floor = if look then look.position else point
	local n: Vector3 = if look then look.normal else normal
	local c = casts[key(data)]
	casts[key(data)] = nil
	local sky = point + normal * (SKY - 1.5)
	local sun = c and c.sun

	-- the stage: FOV kick + blur on this frame, then back
	local stage = (c and c.stage) or Kit.stage({ manual = true, from = point, worldOnly = true, world = 0.6 })
	stage:pulse()
	task.delay(0.2, function()
		stage:release()
	end)

	-- 1. frame one: the huge sun-flare, the column of light slamming down, the darkness swept off
	if sun then
		sky = sun.at
		-- the corona blasts outward and the disc collapses
		local s0 = sun.size
		local b0 = os.clock()
		Kit.every(function()
			local k = math.clamp((os.clock() - b0) / 0.25, 0, 1)
			if not sun.ball.Parent then
				return false
			end
			placeSun(sun, sky, math.max(s0 * (1 - k * 1.2), 0.05), k, 1 + 2.5 * k)
			if sun.corona then
				sun.corona.Transparency = k
			end
			if sun.inner then
				sun.inner.Transparency = 0.2 + 0.8 * k
			end
			if k >= 1 then
				for _, p in ipairs(sunParts(sun)) do
					p:Destroy()
				end
				return false
			end
			return true
		end)
	end
	Radiance.flare(sky, el, 26, { budget = budget })
	Kit.starFlash(floor + n * 1.5, el.Primary, 18, 3, { core = el.Core })
	local height = (sky - floor).Magnitude
	local mid = floor + (sky - floor) * 0.5
	local column = Common.part({ -- the white core (its long Y axis along the ground's up)
		Size = Vector3.new(1.6, height, 1.6),
		CFrame = Mesh.up(mid, n),
		Color = el.Core,
	})
	local rim = Common.part({ -- the gold rim round it
		Size = Vector3.new(3.6, height, 3.6),
		CFrame = column.CFrame,
		Color = el.Primary,
		Transparency = 0.55,
	})
	Kit.fade({ column, rim }, 0.25, { thin = "XZ", delay = 0.04 })
	if c then
		for _, e in ipairs(c.emitters) do
			e.Enabled = false
		end
		for _, p in ipairs(c.parts) do
			Kit.fade(p, 0.15)
		end
	end
	Kit.floorLight(floor, el.Light, 18, 2.4, 0.6, { budget = budget })
	-- every body in the circle flashes gold
	for _, body in ipairs(Targets.all()) do
		local vr = Targets.root(body)
		if body ~= data.caster and vr then
			local o = vr.Position - floor
			if Vector3.new(o.X, 0, o.Z).Magnitude <= r + 1 and o.Y > -3 and o.Y < 9 then
				Kit.hitOverlay(body, el.Primary, 0.5)
			end
		end
	end

	-- 2. +35 ms: the halo, a thin white ring and a low gold light wall racing out to the edge; rays on the floor
	task.delay(0.035, function()
		Radiance.halo(Mesh.up(floor + n * 0.25, n), 1, r * 1.15, 0.4, el)
		Mesh.play("RingThin", {
			cf = Mesh.up(floor + n * 0.15, n),
			scale = Vector3.new(1, 4, 1),
			grow = Vector3.new(r * 1.1, 0.15, r * 1.1),
			time = 0.35,
			hold = 0.15,
			color = el.Core,
			alpha = { 0, 1 },
		})
		Mesh.play("ShockWall", {
			cf = Mesh.up(floor + n * 0.4, n),
			scale = Vector3.new(1.2, 1.1, 1.2),
			grow = Vector3.new(r * 0.85, 0.4, r * 0.85),
			time = 0.4,
			hold = 0.1,
			color = el.Primary,
			alpha = { 0.3, 1 },
		})
		if Mesh.has("LightRays") then
			Mesh.play("LightRays", {
				cf = Mesh.up(floor + n * 0.2, n, math.random() * 6.28),
				scale = r * 0.5,
				grow = 2.2,
				spin = Vector3.new(0, 0.8, 0),
				time = 0.35,
				hold = 0.15,
				color = el.Secondary,
				colorTo = el.Primary,
				alpha = { 0, 1 },
			})
		end
	end)
	-- 3. +60 ms: gold streak sparks up and out; the darkness torn away outward as dark smoke
	task.delay(0.06, function()
		local _, att = Common.anchor(CFrame.lookAt(floor + n * 1, floor + n * 3), 3)
		Kit.sparks(att, 60, {
			el = el,
			dir = n,
			spread = 75,
			speed = { 60, 130 },
			life = { 0.2, 0.5 },
			gravity = 50,
			drag = 4,
			budget = budget,
		})
		local _, low = Common.anchor(CFrame.lookAt(floor + n * 0.8, floor + n * 2), 3)
		Kit.flipBurst(low, "SmokeRoll", 14, {
			Color = Common.seq(el.Dark, Color3.fromRGB(40, 36, 50)),
			LightEmission = 0,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 3 }, { 1, r * 0.6 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(r * 2, r * 2.8),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 6),
			EmissionDirection = Enum.NormalId.Right,
			Lifetime = NumberRange.new(0.8, 1.1),
		}, { budget = budget })
	end)
	-- 4. tail: the sun sigil burnt into the ground, motes and a warm haze
	Radiance.sunMark(floor, n, r * 1.4, el, { life = 2.4, spin = 0.15 })
	task.delay(0.15, function()
		Radiance.motes(floor + n * 2.5, 20, el, { budget = budget })
		Radiance.haze(floor + n * 1, 4, el, { budget = budget })
	end)

	Common.sound("FlashBurst", floor)
	Common.sound("SlamImpact", floor)
	Common.shake(0.9, 0.35, floor, 60)
end

function Eclipse.hit(point: Vector3, el, data)
	Kit.starFlash(point, el.Primary, 4, 2, { pop = false })
	if data and data.victim then
		Kit.hitOverlay(data.victim, el.Primary, 0.5)
	end
end

return Eclipse
