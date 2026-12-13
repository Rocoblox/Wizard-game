-- Firestorm Rain look (Epic wave 1, Fire + Wind + Rain = a Rain made of Firestorm, Wizard Combo Spells §6; Knockback
-- + Burn). Server: Forms/Rain.luau ("RainCast": the warning, then Drops whirls one after another; option Linger:
-- after the last one the fire wind keeps spinning over the circle and burns whoever is inside, Forms/Linger.luau).
-- Colours: Config Elements.Firestorm; shared family pieces in Fx/FirestormKit.luau, timing in Fx/SkyRain.luau.
-- Reads as Firestorm but is its own spell (W-038): not a ring racing out, fire whirls dropping out of a burning sky.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormRain": both hands raised and circling over the head) a fire whirl spins up between the
--            raised hands; on the release a thin orange needle shoots from the hands into the sky.
--   warning  a thin orange ring marks the circle (a dark twin outside it). High over it the sky starts to burn and
--            turn: grey ash smoke lit orange from below, a slow spiral of fire wind spinning in it. Under each
--            landing spot a little whirl of ash starts turning on the floor.
--   drops    one by one fire whirls drop out of the spiral, spinning, trailing flame, and land in a fire explosion
--            that blows outward over the floor (flame skirt, ash, a ring of air); a magma scorch is left.
--   linger   after the last one the fire wind keeps spinning low over the circle: whirls of fire walking round it,
--            a low ring of flame and ash at its edge, a warm floor light (inside it you keep burning), then it
--            dies down to smoke and embers.
--   hit      flames and a wind streak rip past the body; it flashes deep orange.
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Rain.luau Own), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyRain = require(script.Parent.SkyRain)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormRain = {}

local HIGH = 30 -- studs above the circle where the sky burns

-- ===== charge: a fire whirl between the raised hands, then flung into the sky =====

function FirestormRain.charge(data, windUp: number)
	local h = FK.palmCharge(data, windUp, { size = 1.8 })
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if not cancelled then
			SkyRain.skyCall(data.caster, data.spell, el, el.Primary, { height = 36, width = 0.25, time = 0.35 })
			Common.sound("GustCast", h.at())
		end
	end
	return h
end

-- ===== the cast =====

function FirestormRain.cast(data)
	local R = SkyRain.begin(data)
	local el, spell = R.el, R.spell
	Common.sound("RainWarn", R.point)
	Common.sound("GustCast", R.point)
	local linger = spell.Linger or { Duration = 3, Radius = R.r * 0.9 }
	local edge = SkyRain.edge(R, el.Primary, { life = R.total + (linger.Duration or 3) + 0.5 })
	local sky = R.base + Vector3.new(0, HIGH, 0)

	-- the burning sky: ash smoke lit orange from below, a slow spiral of fire wind in it
	local smoke = SkyRain.deck(
		R,
		HIGH + 2,
		FR.smoke(el.Dark:Lerp(FK.ASH, 0.45), {
			Rate = if R.lod >= 0.5 then 8 else 4,
			Size = Common.nseq({ { 0, R.r * 0.8 }, { 1, R.r * 1.3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 0.75, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			RotSpeed = NumberRange.new(-25, 25),
			Lifetime = NumberRange.new(1.6, 2.1),
			ZOffset = -2,
		}),
		1.6
	)
	local glow, glowBox = SkyRain.deck(R, HIGH, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(R.r * 1.2),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.5, 0.7),
		Rate = 6,
	}, 1)
	local _ = glowBox
	local spirals = {}
	for i, spec in ipairs({
		{ el.Primary, Enum.Material.Neon, 0.68, 0.55 },
		{ FK.ASH, Enum.Material.SmoothPlastic, 0.6, 0.7 },
	}) do
		local p = Mesh.clone("Swirl", { Material = spec[2], Color = spec[1], Transparency = 1 })
		if p then
			Common.cleanup(p, R.total + 2)
			spirals[i] = { part = p, a = spec[3], s = spec[4], dir = if i == 1 then 1 else -0.7 }
		end
	end
	local skyEnd = R.total + 0.4
	Kit.every(function(_dt, t)
		if t > skyEnd + 0.6 then
			return false
		end
		local fadeIn = math.min(t / 0.5, 1)
		local fadeOut = math.clamp((t - skyEnd) / 0.6, 0, 1)
		for _, sp in ipairs(spirals) do
			if sp.part.Parent then
				local s = R.r * sp.s * (0.7 + 0.3 * fadeIn)
				sp.part.Size = Vector3.new(s * 1.72, 0.6, s * 1.81)
				sp.part.CFrame = Mesh.up(sky, Vector3.yAxis, t * 1.6 * sp.dir)
				sp.part.Transparency = sp.a + (1 - sp.a) * math.max(1 - fadeIn, fadeOut)
			end
		end
		return true
	end)
	Kit.floorLight(R.base, el.Light, math.min(R.r * 1.5, 20), 1.4, R.total + 0.3, { budget = R.budget })

	-- under each landing spot: a little whirl of ash starting to turn on the floor
	local spots = {}
	SkyRain.run(R, {
		formShare = 0.7,
		form = function(i: number, at: Vector3)
			local g = SkyRain.ground(at, 6)
			local db = SkyRain.dropBudget(R, at)
			if db.lod < 0.5 then
				return
			end
			local _, a = Common.anchor(CFrame.new(g.position + g.normal * 0.4), R.warning + R.rainTime)
			local e = Common.emitter(
				a,
				FK.ash({
					Rate = 6,
					Shape = Enum.ParticleEmitterShape.Disc,
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(30, 30),
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
					Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.4, 0.6),
					RotSpeed = NumberRange.new(200, 360),
				})
			)
			spots[i] = e
		end,
		fall = function(i: number, at: Vector3)
			local g = SkyRain.ground(at, 6)
			local from = sky + (at - R.point) * 0.4 + Vector3.new(0, -2, 0)
			local to = g.position
			local db = SkyRain.dropBudget(R, at)
			-- the fire whirl dropping: flames corkscrewing up round it as it falls, a thin flame ribbon climbing
			-- it (no mesh cage), a flame trail behind
			local whirl = FK.spinFire(el, {
				spin = 18,
				life = R.fall + 1,
				alpha = 0.55,
				ribbons = if db.lod >= 0.5 then 1 else 0,
				climb = 2.4,
				rings = {
					{
						y = -0.45,
						r = 0.32,
						n = 2,
						props = FK.whirlFlame(el, 1.2, 9, { 0.25, 0.35 }, 16 * math.max(db.lod, 0.5)),
					},
				},
			})
			local head = Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.new(from) })
			Common.cleanup(head, R.fall + 1)
			local hatt = Instance.new("Attachment")
			hatt.Parent = head
			local tr = Common.emitter(
				hatt,
				FR.flame({
					Color = Common.seq(el.Secondary, el.Primary),
					Rate = 70 * math.max(db.lod, 0.5),
					Speed = NumberRange.new(0.5, 2),
					SpreadAngle = Vector2.new(180, 180),
					Size = Common.nseq({ { 0, 1.6 }, { 1, 0.4 } }),
					Lifetime = NumberRange.new(0.15, 0.25),
					LightEmission = 0.45,
				})
			)
			Kit.starFlash(from, el.Primary, 3, 2, { pop = false, streak = false })
			Kit.every(function(dt, t)
				local k = math.clamp(t / math.max(R.fall, 0.05), 0, 1)
				local pos = from:Lerp(to + Vector3.new(0, 1.8, 0), k * k)
				head.CFrame = CFrame.new(pos)
				whirl.place(CFrame.new(pos), 3.6, 1.6, dt)
				if k >= 1 then
					tr.Enabled = false
					whirl.off()
					Common.cleanup(whirl.part, 0.15)
					return false
				end
				return true
			end)
			Common.sound("RainDrop", from)
			if spots[i] then
				spots[i].Enabled = false
			end
		end,
		land = function(i: number, at: Vector3, g, _R)
			local db = SkyRain.dropBudget(R, at)
			local p, n = g.position, g.normal
			Kit.impact(p, {
				el = el,
				normal = n,
				size = 0.8,
				mine = R.mine,
				mark = "magma",
				markOpts = { coolTime = 1.6 },
				sound = "OrbImpact",
				shake = if i == 1 then 0.25 else 0.12,
				light = false,
				budget = db,
			})
			FK.blowOut(p, n, spell.DropRadius or 4, el, db, { time = 0.22, star = 4, crescents = 3, sound = false })
			Ground.scorch(p, n, 4, 3, 0.4)
		end,
		finish = function()
			-- the linger: the fire wind keeps spinning low over the circle
			local time = linger.Duration or 3
			local lr = math.min(linger.Radius or R.r, R.r)
			local whirls = {}
			local n = if R.lod >= 0.5 then 4 else 2
			for i = 1, n do
				local a0 = (i / n) * math.pi * 2
				table.insert(
					whirls,
					FK.whirl(el, {
						where = function()
							local a = a0 + (os.clock() * 1.4)
							return R.base + Vector3.new(math.cos(a) * lr * 0.55, 0, math.sin(a) * lr * 0.55)
						end,
						time = time,
						height = 6,
						width = 3,
						lod = R.lod * 0.7, -- (several at once: fewer emitters each)
						alpha = 0.66,
						grow = 0.25,
						flames = 0.7,
					})
				)
			end
			-- a low ring of flame and ash at its edge
			local ring = Common.part({
				Size = Vector3.new(lr * 2, 0.5, lr * 2),
				CFrame = CFrame.new(R.base + R.up * 0.5),
				Transparency = 1,
			})
			Common.cleanup(ring, time + 2)
			local licks = Common.emitter(
				ring,
				FR.flame({
					Color = Common.seq(el.Secondary, el.Primary),
					Shape = Enum.ParticleEmitterShape.Cylinder,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
					EmissionDirection = Enum.NormalId.Top,
					Rate = lr * 3 * math.max(R.lod, 0.4),
					Speed = NumberRange.new(2, 5),
					Acceleration = Vector3.new(0, 5, 0),
					Size = Common.nseq({ { 0, 1.6 }, { 1, 0.4 } }),
					Lifetime = NumberRange.new(0.3, 0.45),
					LightEmission = 0.45,
				})
			)
			local ash = Common.emitter(
				ring,
				FK.ash({
					Shape = Enum.ParticleEmitterShape.Cylinder,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
					Rate = lr * 1.2 * math.max(R.lod, 0.4),
					Speed = NumberRange.new(2, 4),
					SpreadAngle = Vector2.new(30, 30),
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
					Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
					RotSpeed = NumberRange.new(-200, 200),
				})
			)
			Kit.floorLight(R.base, el.Light, math.min(lr * 1.4, 18), 1.4, time, { lod = R.lod })
			FK.scorch(R.base, R.up, lr, el, time + 1)
			Common.sound("FlameCast", R.base)
			task.delay(time, function()
				licks.Enabled = false
				ash.Enabled = false
				for _, w in ipairs(whirls) do
					w.stop()
				end
				edge.stop()
				smoke.Enabled = false
				glow.Enabled = false
				-- it dies down to smoke and embers
				local _, a = Common.anchor(CFrame.new(R.base + R.up), 3)
				Common.burst(
					a,
					Kit.budget.count(10, R.lod),
					FR.embers(el, {
						Shape = Enum.ParticleEmitterShape.Sphere,
						Speed = NumberRange.new(3, 8),
						SpreadAngle = Vector2.new(60, 60),
						EmissionDirection = Enum.NormalId.Top,
						Lifetime = NumberRange.new(0.8, 1.4),
					})
				)
			end)
		end,
	})
	-- (the edge ring and the sky stay until the linger ends; stop the sky smoke when the rain is done)
	task.delay(R.total + 0.4, function()
		smoke.Enabled = false
		glow.Enabled = false
	end)
end

-- ===== a struck body =====

function FirestormRain.hit(point: Vector3, el, data)
	FK.hit(point, el, data, 0.9)
end

return FirestormRain
