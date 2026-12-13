-- Downpour look (Water + Rain, Source "BothHands", pose "Downpour"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1; real water reads through shape and motion, not glow: Fx/Water).
-- A heavy cloudburst: a black-blue cloud opens over the area and dumps a wall of rain on it.
--
--   charge   a ball of water forms between the raised hands (Water.orb), drops leaping up off the floor to it.
--   release  the hands sweep down and the water is flung into the sky: a white glint, a spray of drops thrown up
--            and a thin blue needle climbing into the cloud.
--   warning  a pale foam-blue ring marks the area (dark twin outside it) and the ground inside goes dark and wet.
--            Overhead a heavy black-blue cloud rolls in; the first fat drops start falling.
--   rain     the cloud bursts: sheets of rain (Blender RainCurtain, see-through, sliding down) and a dense rain
--            of thin streaks over the whole area, a haze of spray and little splashes all over the floor.
--   drop     each heavy burst of the cloudburst (the server's hits) smashes into the floor: a splash flipbook, a
--            glossy splash crown now and then, a ring of foam racing out, drops thrown up; anyone close flashes
--            water blue (and gets Soaked: ElementFx draws the dripping).
--   end      the rain thins and stops, the cloud tears apart, puddles are left on the dark wet floor, a low mist.
-- Landing spots and timing come from the server (server/Forms/Rain.luau), shared plumbing in Fx/SkyRain.luau.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyRain = require(script.Parent.SkyRain)
local Water = require(script.Parent.Water)

local Downpour = {}

local HIGH = 26 -- studs above the area where the cloud hangs
local CLOUD = Color3.fromRGB(44, 54, 72) -- heavy rain cloud: black-blue grey
local FALL_SPEED = 75 -- studs/s the rain sheets slide down

-- ===== charge =====

function Downpour.charge(data, windUp: number)
	local h = Water.orb(data, windUp, { r0 = 0.3, r1 = 1.4, leap = true })
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if cancelled then
			return
		end
		local char: Model? = data.caster
		local p = char and Common.castPoint(char, data.spell)
		if not p then
			return
		end
		Water.glint(p, el, 4, 2)
		Water.drops(p, 14, el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(25, 40),
		}, nil)
		SkyRain.skyCall(char, data.spell, el, el.Secondary, { height = HIGH + 4, width = 0.2 })
		Common.sound("SplashCast", p)
	end
	return h
end

-- ===== the cast =====

function Downpour.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	local c = Water.colors(el)
	Common.sound("RainWarn", R.point)
	local edge = SkyRain.edge(R, el.Secondary, { alpha = 0.3 })
	Water.wetGround(R.base, R.up, R.r * 2.3, R.total + 3, el)

	-- the cloud
	local cloud = SkyRain.deck(R, HIGH + 2, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(CLOUD, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.45,
		Size = Common.nseq({ { 0, R.r * 0.9 }, { 1, R.r * 1.7 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.15 }, { 0.8, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-15, 15),
		Lifetime = NumberRange.new(1.6, 2),
		Rate = if R.lod >= 0.5 then 22 else 10,
	}, 2.6)
	-- the rain itself: thin fast streaks from the whole cloud (few at first, the full burst when the rain starts)
	local rain = SkyRain.deck(R, HIGH, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(6),
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.4,
		Size = NumberSequence.new(0.07),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 0.55 } }),
		Speed = NumberRange.new(70, 85),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(4, 4),
		Lifetime = NumberRange.new(HIGH / 80, HIGH / 75),
		Rate = 25,
	}, 1.9)
	-- spray and little splashes all over the floor while it pours
	local floor = Common.part({
		Size = Vector3.new(R.r * 1.9, 0.2, R.r * 1.9),
		CFrame = CFrame.new(R.base + R.up * 0.5),
		Transparency = 1,
	})
	Common.cleanup(floor, R.total + 3)
	local spray = Common.emitter(
		floor,
		Kit.flip("WaterSplash", {
			Shape = Enum.ParticleEmitterShape.Box,
			Color = ColorSequence.new(c.foam, el.Secondary),
			LightEmission = 0.2,
			LightInfluence = 0.55,
			Size = Common.nseq({ { 0, 0.7 }, { 1, 1.2 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(0, 1),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.3, 0.4),
			Rate = 0,
		})
	)
	local haze = Common.emitter(floor, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Smoke,
		Color = ColorSequence.new(c.mist),
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.8 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(1, 1.5),
		Rate = 0,
	})

	-- sheets of rain: two RainCurtain copies sliding down, half a cycle apart, so the rain never stops
	local curtains = {}
	local pouring = false
	local function startCurtains()
		for k = 1, if R.lod >= 0.5 then 2 else 1 do
			local cur = Mesh.clone("RainCurtain", {
				Material = Enum.Material.Glass,
				Color = el.Secondary:Lerp(c.foam, 0.4),
				Transparency = 0.55,
			})
			if cur then
				local base = cur.Size
				cur.Size = Vector3.new(base.X * R.r * 0.95, HIGH, base.Z * R.r * 0.95)
				table.insert(curtains, { part = cur, phase = (k - 1) * 0.5, turn = math.random() * math.pi * 2 })
			end
		end
		Kit.every(function(_dt, t)
			if #curtains == 0 or not curtains[1].part.Parent then
				return false
			end
			for _, cu in ipairs(curtains) do
				local cycle = HIGH / FALL_SPEED
				local k = ((t / cycle) + cu.phase) % 1
				-- slides from the cloud down to the floor, then starts again from the cloud
				local y = R.base.Y + HIGH * 0.5 + HIGH * (0.5 - k) * 0.5
				cu.part.CFrame = CFrame.new(R.base.X, y, R.base.Z) * CFrame.Angles(0, cu.turn, 0)
			end
			return pouring
		end)
	end

	local lit = false
	SkyRain.run(R, {
		form = function(i: number)
			if i == 1 then
				Kit.starFlash(R.base + Vector3.new(0, HIGH, 0), el.Secondary, 5, 2, { pop = false })
			end
		end,
		fall = function(i: number)
			if i ~= 1 then
				return
			end
			-- the cloud bursts
			pouring = true
			rain.Rate = 260 * math.max(R.lod, 0.3)
			spray.Rate = 40 * R.lod
			haze.Rate = if R.lod >= 0.5 then 6 else 0
			startCurtains()
			Common.sound("SplashCast", R.point)
		end,
		land = function(i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			if not lit then
				lit = true
				Kit.floorLight(R.base, el.Light, 16, 1.2, R.rainTime + 0.3, { budget = R.budget })
			end
			if i % 3 == 1 then
				Common.sound("RainDrop", gp)
			end
			Water.splash(gp + gn * 0.8, 1, el, { Size = Common.nseq({ { 0, 2.2 }, { 1, 3 } }) }, db)
			Water.foamRing(gp, gn, 0.4, R.spell.DropRadius * 1.1, 0.55, el, 0.25)
			if i % 3 == 0 and db.lod >= 0.5 then
				Water.crown(gp, gn, 2.6, el, { time = 0.4 })
			end
			local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.3, gp + gn * 2), 1.5)
			Water.drops(att, 8, el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(60, 60),
				Speed = NumberRange.new(8, 16),
			}, db)
			for _, v in ipairs(SkyRain.struck(R, at)) do
				Water.overlay(v, el)
			end
		end,
		finish = function()
			edge.stop()
			pouring = false
			rain.Rate = 0
			spray.Rate = 0
			haze.Rate = 0
			cloud.Enabled = false
			local list = {}
			for _, cu in ipairs(curtains) do
				table.insert(list, cu.part)
			end
			Kit.fade(list, 0.4, { thin = "XZ" })
			-- what it leaves: puddles on the dark wet floor, a low mist
			Water.puddle(R.base, R.up, R.r * 1.2, el, 3)
			for k = 1, if R.lod >= 0.5 then 3 else 1 do
				local a = k / 3 * math.pi * 2 + math.random()
				local p = R.base + Vector3.new(math.cos(a), 0, math.sin(a)) * R.r * 0.6
				local pg = SkyRain.ground(p, 4)
				Water.puddle(pg.position, pg.normal, R.r * (0.4 + math.random() * 0.3), el, 2.5)
			end
			Water.mist(R.base + R.up * 0.5, 5, el, {
				Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
				SpreadAngle = Vector2.new(80, 80),
				Speed = NumberRange.new(1, 3),
			}, R.budget)
		end,
	})
	-- safety
	task.delay(R.total + 4, function()
		pouring = false
		for _, cu in ipairs(curtains) do
			if cu.part.Parent then
				cu.part:Destroy()
			end
		end
	end)
end

return Downpour
