-- Shared look pieces for the Geyser family of Epics (Epic wave 2, 2026-12-10: Geyser Bolt, Slam, Beam, Orb, Wall,
-- Rain, Hook, Dash). Geyser's palette and recipe come from the Rare Geyser (Fx/Geyser.luau): bright hot clear water
-- with white foam, thin steam, orange heat glowing in wet cracks, droplets raining back down. Every spell still draws
-- its own shapes in its own module (W-038); only the recipe and the shared beats live here.
-- Wave 1 lessons: steam stays see-through and never hides players (GK.steam is thinned to half opacity like
-- SteamKit); water columns are built from REAL PARTICLES thrown up against gravity (a true fountain: they rise, bunch
-- at the top and rain back down) plus soft glossy meshes at the foot (WaterCrown, FoamRing, Puddle), never a
-- lattice / net mesh.
--   GK.steam(el, props)                   the see-through steam emitter preset
--   GK.column(ground, up, el, o)          a geyser erupting and spouting for o.time s (handle: stop())
--   GK.spout(ground, up, el, height, budget, o)  one short burst of a geyser (rings, rain, end of a dash)
--   GK.boil(ground, up, el, radius, time, budget)  the warning: wet ground, foam ring, orange cracks, bubbles, hiss
--   GK.spring(ground, el, radius, duration, budget)  a boiling hot spring left on the ground (the server's Linger)
--   GK.splash(at, normal, el, size, budget) a splash of boiling water (impacts)
--   GK.palmCharge(data, windUp, o)        a ball of water forming at the palm, boiling, heat glowing in it
--   GK.groundCharge(data, windUp, o)      the ground bubbling and spitting at a few points (slam, wall, dash)
--   GK.hit(point, el, data)               scalding water and steam off a struck body; it flashes hot-water blue
--   GK.waterStreak / waterBody / foamGlow / heatGlow(props), GK.v0(height)   the spout presets (for Kit.emitMany)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)

local GK = {}

GK.HEAT = Common.Config.Spells.Elements.Fire -- the orange heat accents (cracks, the vent's glow)
GK.WET = Color3.fromRGB(18, 24, 32) -- the soaked ground
GK.G = 70 -- gravity (studs/s²) for the water particles: they fly up and rain back down

-- How opaque Geyser's steam may get, as a share of what each caller asks for (wave 1 lesson: Steam had to be thinned
-- to half opacity, steam must never hide players).
GK.OPACITY = 0.5

function GK.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- a frame at `pos` whose UpVector (an Attachment's Top) is `up`
function GK.upFrame(pos: Vector3, up: Vector3): CFrame
	local right = up:Cross(Vector3.zAxis)
	if right.Magnitude < 0.1 then
		right = -up:Cross(Vector3.xAxis)
	end
	return CFrame.fromMatrix(pos, right.Unit, up.Unit)
end

function GK.flat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function thin(seq: NumberSequence, opacity: number?): NumberSequence
	local o = opacity or GK.OPACITY
	local kps = {}
	for _, kp in ipairs(seq.Keypoints) do
		table.insert(kps, NumberSequenceKeypoint.new(kp.Time, 1 - (1 - kp.Value) * o, kp.Envelope))
	end
	return NumberSequence.new(kps)
end

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- white steam, lit a little by the world; always see-through (Transparency thinned by GK.OPACITY)
function GK.steam(el, props)
	local p = FR.smoke(el.Secondary, {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.12,
		LightInfluence = 0.35,
		Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 0.7, 0.5 }, { 1, 1 } }),
	})
	merge(p, props)
	p.Transparency = thin(p.Transparency)
	return p
end

-- the soft round texture every water body / foam particle uses (review 2026-12-10: the old SmokeSim streaks were a
-- 4x4 flipbook sheet drawn without its grid, so big particles read as striped "TV static" blobs)
local SOFT = Common.Tex.Glow

-- the jets inside a spout: THIN bright streaks of water flying along their velocity (a real fountain when thrown up
-- against GK.G). Always small: the caller's Size is ignored (props.Thick sets the width, default 0.16 studs); the
-- body of the water comes from GK.waterBody / foamGlow (soft round) and the WaterSplash spray flipbook.
local function waterStreak(el, props)
	local p = merge({
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.6,
		LightInfluence = 0.25,
		Acceleration = Vector3.new(0, -GK.G, 0),
		Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } }),
	}, props)
	local thick: number = p.Thick or 0.16
	p.Thick = nil
	p.Texture = Common.Tex.Square
	p.Orientation = Enum.ParticleOrientation.VelocityParallel
	p.Squash = Common.nseq({ { 0, 3.5 }, { 0.5, 2.6 }, { 1, 1.8 } })
	p.Size = Common.nseq({ { 0, thick }, { 1, thick * 0.6 } })
	p.Rotation = NumberRange.new(0)
	p.RotSpeed = NumberRange.new(0)
	p.FlipbookLayout = Enum.ParticleFlipbookLayout.None
	return p
end

-- the body of the water in a spout: soft round, camera-facing puffs of clear blue-white water riding the same arc
local function waterBody(el, props)
	return merge({
		Texture = SOFT,
		Color = Common.seq(el.Secondary, el.Light),
		LightEmission = 0.35,
		LightInfluence = 0.3,
		Acceleration = Vector3.new(0, -GK.G, 0),
		Transparency = Common.nseq({ { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	}, props)
end

-- the white foam glow riding up the middle of a spout (reads on the dark floor)
local function foamGlow(el, props)
	return merge({
		Texture = SOFT,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.7,
		LightInfluence = 0,
		Acceleration = Vector3.new(0, -GK.G, 0),
		Transparency = Common.nseq({ { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } }),
		ZOffset = 0.4,
	}, props)
end

-- the orange heat glowing at a vent
local function heatGlow(props)
	return merge({
		Texture = SOFT,
		Color = Common.seq(GK.HEAT.Core, GK.HEAT.Primary),
		LightEmission = 1,
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.18),
		ZOffset = -0.5,
	}, props)
end

-- launch speed for a spout reaching `height` studs
local function v0(height: number): number
	return math.sqrt(2 * GK.G * math.max(height, 1))
end

-- the presets, for spells that emit many spouts at once (Kit.emitMany)
GK.waterStreak = waterStreak
GK.waterBody = waterBody
GK.foamGlow = foamGlow
GK.heatGlow = heatGlow
GK.v0 = v0

-- ===== a geyser erupting =====

-- o: height (studs, 16), width (studs across the jet, 2.4), time (seconds it keeps spouting, 1), budget, heat (orange
-- glow at the vent, true), crown (soft glossy crown at the foot, true), sound (true), light (true), star (true).
-- The column is particles only: streaks and foam glow thrown up at the speed that reaches `height`, slowing and
-- bunching at the top and raining back down; a churning splash at the foot; droplets; thin steam off the top.
-- Returns a handle: stop() (the jet stops: what is in the air falls back), top() (the top's position).
function GK.column(ground: Vector3, up: Vector3, el, o)
	o = o or {}
	local height: number = o.height or 16
	local width: number = o.width or 2.4
	local time: number = o.time or 1
	local budget = o.budget or Kit.budget.new(ground, false)
	local lod = budget.lod
	local speed = v0(height)
	local rise = speed / GK.G -- seconds to the top
	local top = ground + up * height
	if o.star ~= false then
		Kit.starFlash(ground + up * 1.5, el.Core, math.min(width * 3.5, 10), 3)
		Kit.starFlash(ground + up * 0.5, GK.HEAT.Secondary, math.min(width * 1.8, 5), 2, { streak = false })
	end
	if o.sound ~= false then
		Common.sound("PillarRise", ground)
		Common.sound("SplashCast", ground)
	end

	local vent = Common.part({ -- its Top points along `up`
		Size = Vector3.new(width * 0.6, 0.2, width * 0.6),
		CFrame = GK.upFrame(ground + up * 0.3, up),
		Transparency = 1,
	})
	Common.cleanup(vent, time + rise * 2 + 2)
	local emitters: { ParticleEmitter } = {}
	local function add(e: ParticleEmitter?)
		if e then
			table.insert(emitters, e)
		end
		return e
	end
	-- 1. the jets: thin bright streaks of water thrown up, falling back
	add(Common.emitter(
		vent,
		waterStreak(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = (50 + width * 16) * math.max(lod, 0.4),
			SpreadAngle = Vector2.new(4, 4),
			Speed = NumberRange.new(speed * 0.82, speed),
			Thick = 0.18,
			Lifetime = NumberRange.new(rise * 1.2, rise * 1.7),
			Drag = 0.15,
		})
	))
	-- 1b. the body of the water: soft round puffs riding the same arc
	add(Common.emitter(
		vent,
		waterBody(el, {
			EmissionDirection = Enum.NormalId.Top,
			Rate = (14 + width * 4) * math.max(lod, 0.5),
			SpreadAngle = Vector2.new(4, 4),
			Speed = NumberRange.new(speed * 0.8, speed),
			Size = Common.nseq({ { 0, width * 0.6 }, { 1, width * 1.1 } }),
			Lifetime = NumberRange.new(rise * 1.1, rise * 1.6),
		})
	))
	-- 2. the white foam core riding up the middle
	add(Common.emitter(
		vent,
		foamGlow(el, {
			EmissionDirection = Enum.NormalId.Top,
			Rate = 26 * math.max(lod, 0.5),
			SpreadAngle = Vector2.new(2, 2),
			Speed = NumberRange.new(speed * 0.9, speed),
			Size = Common.nseq({ { 0, width * 0.8 }, { 1, width * 1.3 } }),
			Lifetime = NumberRange.new(rise * 0.9, rise * 1.05),
		})
	))
	-- 3. spray: water splash flipbooks thrown up a little wider, falling as a fringe round the column
	if lod >= 0.5 then
		add(Common.emitter(
			vent,
			Kit.flip("WaterSplash", {
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 0.2,
				LightInfluence = 0.5,
				EmissionDirection = Enum.NormalId.Top,
				Rate = 10 + width * 3,
				SpreadAngle = Vector2.new(9, 9),
				Speed = NumberRange.new(speed * 0.55, speed * 0.85),
				Acceleration = Vector3.new(0, -GK.G, 0),
				Size = Common.nseq({ { 0, width * 0.9 }, { 1, width * 1.6 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(rise * 1.1, rise * 1.5),
				Rotation = NumberRange.new(-15, 15),
				RotSpeed = NumberRange.new(0),
			})
		))
	end
	-- 4. droplets falling out of the top
	add(Common.emitter(vent, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.4,
		EmissionDirection = Enum.NormalId.Top,
		Rate = 30 * lod,
		SpreadAngle = Vector2.new(16, 16),
		Speed = NumberRange.new(speed * 0.7, speed * 1.02),
		Acceleration = Vector3.new(0, -GK.G, 0),
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.14 } }),
		Lifetime = NumberRange.new(rise * 1.6, rise * 2.2),
	}))
	-- 5. the churning foot and the heat at the vent
	local footAtt = Instance.new("Attachment")
	footAtt.Parent = vent
	add(Common.emitter(
		footAtt,
		Kit.flip("WaterSplash", {
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.2,
			LightInfluence = 0.55,
			EmissionDirection = Enum.NormalId.Top,
			Rate = 8 + width * 2,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, width * 1.1 }, { 1, width * 1.6 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.75, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.55),
			Rotation = NumberRange.new(-12, 12),
			RotSpeed = NumberRange.new(0),
		})
	))
	if o.heat ~= false then
		add(Common.emitter(footAtt, heatGlow({ Rate = 14, Size = NumberSequence.new(width * 1.4) })))
	end
	budget:take("emitters", #emitters)

	-- the crown of water at its foot and a foam ring racing out (soft glossy meshes)
	if o.crown ~= false then
		Water.crown(ground, up, width * 2.6, el, { time = 0.55, tall = 1.1 })
		Water.foamRing(ground, up, width * 0.5, width * 2.8, 0.6, el, 0.2)
	end
	-- steam: thin wisps off the top as the jet slows there (see-through)
	local steamAtt = select(2, Common.anchor(CFrame.new(top), time + 3)) :: Attachment
	add(Common.emitter(
		steamAtt,
		GK.steam(el, {
			Rate = 5 * math.max(lod, 0.5),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, width * 0.8 }, { 1, width * 2.2 } }),
			Lifetime = NumberRange.new(1, 1.4),
			RotSpeed = NumberRange.new(-30, 30),
		})
	))
	local light = if o.light ~= false
		then Kit.floorLight(ground, el.Light, math.min(height * 0.8, 16), 1.6, time + 0.5, { budget = budget })
		else nil
	local handle = { stopped = false }
	function handle.top(): Vector3
		return top
	end
	function handle.stop()
		if handle.stopped then
			return
		end
		handle.stopped = true
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		if light then
			Kit.fade(light, 0.5)
		end
		-- what is in the air falls back: a last thin breath of steam at the foot
		Kit.flipBurst(
			ground + up * 0.8,
			"SmokeRoll",
			Kit.budget.count(3, lod),
			GK.steam(el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(40, 40),
				Speed = NumberRange.new(2, 4),
				Size = Common.nseq({ { 0, width }, { 1, width * 2.4 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}),
			{ lod = lod }
		)
		task.delay(rise * 1.6, function()
			Water.foamRing(ground, up, width * 0.8, width * 2.2, 0.5, el, 0.3) -- the water landing back
		end)
	end
	if time > 0 then
		task.delay(time, handle.stop)
	end
	return handle
end

-- ===== one short burst of a geyser =====

-- o: width (2), star (true), crown (true), steam (true). A one-shot spout `height` studs tall.
function GK.spout(ground: Vector3, up: Vector3, el, height: number, budget, o)
	o = o or {}
	local width: number = o.width or 2
	local speed = v0(height)
	local rise = speed / GK.G
	local lod = budget and budget.lod or 1
	local _, att = Common.anchor(GK.upFrame(ground + up * 0.3, up), rise * 2.4 + 1)
	if o.star ~= false then
		Kit.starFlash(ground + up * 1.2, el.Core, math.min(width * 3, 7), 2)
	end
	Common.burst(
		att,
		Kit.budget.count(math.floor(14 + width * 5), lod),
		waterStreak(el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(5, 5),
			Speed = NumberRange.new(speed * 0.75, speed),
			Thick = 0.16,
			Lifetime = NumberRange.new(rise * 1.2, rise * 1.7),
		})
	)
	Common.burst(
		att,
		Kit.budget.count(6, lod),
		waterBody(el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(5, 5),
			Speed = NumberRange.new(speed * 0.75, speed),
			Size = Common.nseq({ { 0, width * 0.6 }, { 1, width * 1 } }),
			Lifetime = NumberRange.new(rise * 1.1, rise * 1.6),
		})
	)
	Common.burst(
		att,
		Kit.budget.count(6, lod),
		foamGlow(el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(3, 3),
			Speed = NumberRange.new(speed * 0.8, speed),
			Size = Common.nseq({ { 0, width * 0.8 }, { 1, width * 1.2 } }),
			Lifetime = NumberRange.new(rise * 0.9, rise * 1.05),
		})
	)
	Water.drops(att, Kit.budget.count(12, lod), el, {
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(18, 18),
		Speed = NumberRange.new(speed * 0.6, speed * 0.95),
		Acceleration = Vector3.new(0, -GK.G, 0),
		Lifetime = NumberRange.new(rise * 1.6, rise * 2.1),
	}, budget)
	Water.splash(ground + up * (width * 0.5), 1, el, {
		Size = NumberSequence.new(width * 2.2),
		Lifetime = NumberRange.new(0.45, 0.55),
	}, budget)
	if o.heat ~= false then
		Common.burst(att, 2, heatGlow({ Size = NumberSequence.new(width * 1.5), Lifetime = NumberRange.new(0.18) }))
	end
	if o.crown ~= false then
		Water.foamRing(ground, up, width * 0.4, width * 2, 0.45, el, 0.25)
	end
	if o.steam ~= false and lod >= 0.5 then
		task.delay(rise, function()
			Kit.flipBurst(
				ground + up * height,
				"SmokeRoll",
				2,
				GK.steam(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, width * 0.8 }, { 1, width * 2 } }),
					Lifetime = NumberRange.new(0.8, 1.1),
				}),
				{ lod = lod }
			)
		end)
	end
end

-- ===== the warning: the ground boils =====

-- The wet dark patch, a foam ring marking the reach, hot orange cracks in the wet ground, bubbles and thin hissing
-- steam for `time` s. Returns a handle: stop() (ends the bubbling early).
function GK.boil(ground: Vector3, up: Vector3, el, radius: number, time: number, budget)
	local lod = budget and budget.lod or 1
	Mesh.play("Puddle", {
		cf = Mesh.up(ground + up * 0.05, up, math.random() * 6),
		scale = Vector3.new(radius * 0.45, 0.3, radius * 0.45),
		grow = Vector3.new(1.5, 1, 1.5),
		time = time + 2.5,
		hold = 0.7,
		color = GK.WET,
		material = Enum.Material.SmoothPlastic,
		reflect = 0.3,
		alpha = { 0.25, 1 },
	})
	Mesh.play("FoamRing", { -- the reach of what is coming (look rule 10)
		cf = Mesh.up(ground + up * 0.12, up, math.random() * 6),
		scale = Vector3.new(radius * 0.95, 0.6, radius * 0.95),
		time = time + 0.15,
		hold = 0.85,
		color = el.Secondary,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.35, 1 },
	})
	Ground.crack(ground, up, math.max(radius * 0.9, 2.5), {
		glow = GK.HEAT.Primary,
		glowCore = GK.HEAT.Core,
		glowTime = time + 0.4,
		life = time + 2.5,
	})
	local pad = Common.part({
		Size = Vector3.new(radius * 1.4, 0.2, radius * 1.4),
		CFrame = GK.upFrame(ground + up * 0.3, up),
		Transparency = 1,
	})
	Common.cleanup(pad, time + 2)
	local bubbles = Common.emitter(pad, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.6,
		Rate = (20 + radius * 4) * math.max(lod, 0.4),
		EmissionDirection = Enum.NormalId.Top,
		Size = Common.nseq({ { 0, 0.15 }, { 0.8, 0.4 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	local hiss = Common.emitter(
		pad,
		GK.steam(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 6 + radius,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2.4 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	local heat = Common.emitter(
		pad,
		heatGlow({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 6 + radius,
			Size = NumberSequence.new(math.min(radius * 0.6, 3)),
			Lifetime = NumberRange.new(0.2, 0.3),
			Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		})
	)
	if budget then
		budget:take("emitters", 3)
	end
	-- small spits of water popping up as it nears the eruption
	local alive = true
	task.spawn(function()
		local t0 = os.clock()
		while alive and os.clock() - t0 < time do
			local k = (os.clock() - t0) / math.max(time, 0.05)
			local p = ground + GK.flat() * math.random() * radius * 0.7
			local _, att = Common.anchor(GK.upFrame(p + up * 0.3, up), 1)
			Water.drops(att, Kit.budget.count(4, lod), el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(5 + k * 6, 9 + k * 8),
				Lifetime = NumberRange.new(0.3, 0.5),
			})
			task.wait(0.14 - k * 0.07)
		end
	end)
	Common.sound("PillarWarn", ground)
	Common.shake(0.08, time, ground, 25)
	local handle = {}
	function handle.stop()
		if not alive then
			return
		end
		alive = false
		bubbles.Enabled = false
		hiss.Enabled = false
		heat.Enabled = false
	end
	task.delay(time + 0.05, handle.stop)
	return handle
end

-- ===== a boiling hot spring left on the ground =====

-- The server's Linger burns whoever stands in it; this only draws: a glossy hot-water pool on dark wet ground,
-- boiling (bubbles, small spits), the heat glowing orange under the surface, thin steam wisps (never a cloud).
function GK.spring(ground: Vector3, el, radius: number, duration: number, budget)
	local lod = budget and budget.lod or 1
	local c = Water.colors(el)
	Water.wetGround(ground, Vector3.yAxis, radius * 2.2, duration + 1.5, el)
	if Mesh.has("Puddle") then
		Mesh.play("Puddle", {
			cf = Mesh.up(ground + Vector3.yAxis * 0.05, Vector3.yAxis, math.random() * 6),
			scale = Vector3.new(radius * 0.5, 0.6, radius * 0.5),
			grow = Vector3.new(1.6, 1, 1.6),
			growEase = "out",
			time = duration + 1,
			hold = 0.85,
			color = c.water:Lerp(c.deep, 0.3),
			material = Enum.Material.Glass,
			reflect = 0.55,
			alpha = { 0.3, 1 },
		})
	end
	Ground.crack(ground, Vector3.yAxis, radius * 0.9, {
		glow = GK.HEAT.Primary,
		glowCore = GK.HEAT.Core,
		glowTime = duration * 0.6,
		life = duration + 1.5,
	})
	local pad = Common.part({
		Size = Vector3.new(radius * 1.5, 0.2, radius * 1.5),
		CFrame = CFrame.new(ground + Vector3.yAxis * 0.25),
		Transparency = 1,
	})
	Common.cleanup(pad, duration + 3)
	local list = {
		Common.emitter(pad, { -- boiling bubbles
			Shape = Enum.ParticleEmitterShape.Box,
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.6,
			Rate = (25 + radius * 4) * math.max(lod, 0.4),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 0.15 }, { 0.8, 0.4 }, { 1, 0 } }),
			Speed = NumberRange.new(0.5, 2),
			Lifetime = NumberRange.new(0.3, 0.5),
		}),
		Common.emitter(
			pad,
			heatGlow({ -- the heat under the surface
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 4 + radius,
				Size = NumberSequence.new(math.min(radius * 0.7, 4)),
				Lifetime = NumberRange.new(0.6, 0.9),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
				ZOffset = -2,
			})
		),
		Common.emitter(
			pad,
			GK.steam(el, { -- thin wisps (never a cloud)
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 3 + radius * 0.4,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(10, 10),
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
			})
		),
	}
	if budget then
		budget:take("emitters", #list)
	end
	local tEnd = os.clock() + duration
	task.spawn(function() -- small spits of boiling water
		while os.clock() < tEnd - 0.2 do
			local p = ground + GK.flat() * math.random() * radius * 0.75
			local _, att = Common.anchor(CFrame.fromMatrix(p + Vector3.yAxis * 0.3, Vector3.xAxis, Vector3.yAxis), 1.2)
			Water.drops(att, Kit.budget.count(5, lod), el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Speed = NumberRange.new(7, 13),
				Lifetime = NumberRange.new(0.35, 0.6),
			})
			if math.random() < 0.35 then
				Water.splash(p + Vector3.yAxis * 0.4, 1, el, {
					Size = NumberSequence.new(1.6),
					Lifetime = NumberRange.new(0.35, 0.45),
				})
			end
			task.wait(0.18 + math.random() * 0.12)
		end
	end)
	task.delay(duration, function()
		for _, e in ipairs(list) do
			e.Enabled = false
		end
	end)
end

-- ===== a splash of boiling water =====

-- size ~ a Kit.impact size (1 = a bolt hit). Kept modest on screen (pilot lesson: impacts about size 1.0-1.4).
function GK.splash(at: Vector3, normal: Vector3, el, size: number, budget)
	Kit.starFlash(at, el.Core, 4 * size, 2)
	Kit.starFlash(at, GK.HEAT.Secondary, 2 * size, 2, { streak = false, pop = false })
	local _, att = Common.anchor(GK.upFrame(at, normal), 2)
	Water.splash(at + normal * size, 2, el, {
		Size = Common.nseq({ { 0, 3 * size }, { 1, 4.2 * size } }),
		SpreadAngle = Vector2.new(25, 25),
		Lifetime = NumberRange.new(0.45, 0.55),
	}, budget)
	Water.drops(att, Kit.budget.count(math.floor(18 * size), budget and budget.lod or 1), el, {
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(12 * size, 26 * size),
	}, budget)
	Kit.flipBurst(
		att,
		"SmokeRoll",
		3,
		GK.steam(el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 1.2 * size }, { 1, 3 * size } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		}),
		{ budget = budget }
	)
	Common.burst(att, 2, heatGlow({ Size = NumberSequence.new(3 * size), Lifetime = NumberRange.new(0.16) }))
end

-- ===== charges =====

-- A ball of water forming at the palm (Water.orb), boiling: thin steam curling off, bubbles, the heat glowing orange
-- in it, a warm floor light growing. o: point(char) -> Vector3? (default the right palm), r0 / r1, leap, wet.
-- Returns a handle: stop(cancelled), center().
function GK.palmCharge(data, windUp: number, o: any?)
	o = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local at = o.point or function(ch: Model): Vector3?
		return FR.palm(ch, data.spell, (o.r1 or 1.1) * 0.5)
	end
	local p0 = at(char)
	if not p0 then
		return nil
	end
	local inner = Water.orb(data, windUp, {
		point = at,
		r0 = o.r0 or 0.25,
		r1 = o.r1 or 1.1,
		leap = o.leap,
		wet = o.wet or 4,
		skin = 0.35,
	})
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	local list = {
		Common.emitter(
			att,
			GK.steam(el, {
				Rate = 16,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(1.5, 3),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 0.4 }, { 1, 1.6 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		),
		Common.emitter(att, heatGlow({ Rate = 14, Size = NumberSequence.new((o.r1 or 1.1) * 1.6) })),
		Common.emitter(att, { -- bubbles boiling up out of it
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.8,
			Rate = 24 * lod,
			Shape = Enum.ParticleEmitterShape.Sphere,
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 0 } }),
			Speed = NumberRange.new(1, 2.5),
			Lifetime = NumberRange.new(0.25, 0.4),
		}),
	}
	local light = Kit.floorLight(p0, el.Light, 9, 1.4, 0.4, { grow = windUp })
	local done = false
	local center = p0
	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local p = at(char)
		if p then
			center = p
			holder.CFrame = CFrame.new(p)
		end
		return true
	end)
	local handle = {}
	function handle.center(): Vector3
		return center
	end
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, e in ipairs(list) do
			e.Enabled = false
		end
		if inner then
			inner.stop(cancelled)
		end
		if cancelled then
			Kit.popLight(light, true)
		end
	end
	return handle
end

-- The ground bubbling and spitting at a few points (o.points() -> { Vector3 }, called once): wet patches, thin
-- orange-glowing cracks, bubbles, spits of water higher and faster as the charge builds, a warm floor light.
-- o.light: where the light sits; o.crack: crack size. Returns a handle: stop(cancelled).
function GK.groundCharge(data, windUp: number, o)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local pts: { Vector3 } = o.points()
	if #pts == 0 then
		return nil
	end
	local lod = Kit.budget.lod(pts[1], Kit.isMine(char, nil))
	local done = false
	local list: { ParticleEmitter } = {}
	for i, p in ipairs(pts) do
		local g = Ground.find(p + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
		local gp = if g then g.position else p
		local gn = if g then g.normal else Vector3.yAxis
		Ground.crack(gp, gn, o.crack or 2, {
			glow = GK.HEAT.Primary,
			glowCore = GK.HEAT.Core,
			glowTime = windUp + 0.4,
			life = windUp + 2,
		})
		Water.sheen(gp, gn, (o.crack or 2) * 1.2, windUp + 1.5, el)
		if i <= 6 or lod >= 1 then
			local _, att = Common.anchor(GK.upFrame(gp + gn * 0.25, gn), windUp + 1.5)
			table.insert(
				list,
				Common.emitter(att, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.6,
					Rate = 18 * math.max(lod, 0.5),
					Shape = Enum.ParticleEmitterShape.Sphere,
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 0.12 }, { 0.8, 0.3 }, { 1, 0 } }),
					Speed = NumberRange.new(1, 2.5),
					Lifetime = NumberRange.new(0.25, 0.4),
				})
			)
			if i % 2 == 1 then
				table.insert(
					list,
					Common.emitter(
						att,
						GK.steam(el, {
							Rate = 4 * math.max(lod, 0.5),
							EmissionDirection = Enum.NormalId.Top,
							SpreadAngle = Vector2.new(15, 15),
							Speed = NumberRange.new(2, 4),
							Acceleration = Vector3.new(0, 2, 0),
							Size = Common.nseq({ { 0, 0.5 }, { 1, 2 } }),
							Lifetime = NumberRange.new(0.6, 0.9),
						})
					)
				)
			end
		end
	end
	local light = Kit.floorLight(o.light or pts[1], el.Light, o.lightRange or 12, 1.6, 0.4, { grow = windUp })
	Common.sound("PillarWarn", o.light or pts[1])
	Common.shake(0.08, windUp, o.light or pts[1], 30)
	local t0 = os.clock()
	task.spawn(function() -- spits of boiling water, higher and faster as it builds
		while not done and os.clock() - t0 < windUp do
			local k = (os.clock() - t0) / math.max(windUp, 0.05)
			local p = pts[math.random(1, #pts)]
			local _, att = Common.anchor(CFrame.fromMatrix(p + Vector3.yAxis * 0.3, Vector3.xAxis, Vector3.yAxis), 1.2)
			Water.drops(att, Kit.budget.count(5, lod), el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(15, 15),
				Speed = NumberRange.new(6 + k * 10, 10 + k * 14),
				Lifetime = NumberRange.new(0.35, 0.6),
			})
			task.wait(0.12 - k * 0.06)
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, e in ipairs(list) do
			e.Enabled = false
		end
		if cancelled then
			Kit.popLight(light, true)
			Common.sound("CastFizzle", o.light or pts[1])
		else
			Kit.popLight(light)
		end
	end
	return handle
end

-- ===== a struck body =====

function GK.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(nil, data and data.victim))
	Kit.starFlash(point, el.Core, 2.4, 2, { pop = false })
	Water.splash(point, 1, el, { Size = NumberSequence.new(3.6), Lifetime = NumberRange.new(0.3, 0.4) }, budget)
	Kit.flipBurst(
		point,
		"SmokeRoll",
		2,
		GK.steam(el, {
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		}),
		{ budget = budget }
	)
	Water.drops(point, Kit.budget.count(10, budget.lod), el, {
		SpreadAngle = Vector2.new(180, 180),
		Speed = NumberRange.new(6, 14),
	}, budget)
	FR.overlay(data and data.victim, el.Primary)
end

return GK
