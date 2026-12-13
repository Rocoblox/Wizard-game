-- Geyser Slam look (Epic wave 2, Fire + Water + Slam: "ground pound around you, made of Geyser"; Launch, Burn).
-- Server: Forms/Slam.luau with option RingSpeed (each body is hit when the eruptions reach it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe (Fx/GeyserKit.luau), its own shape: not one
-- column, a RING of geysers bursting up out of the floor one ring after another, racing outward from the caster.
-- Nothing tall or bright stays on the caster: the first ring starts a few studs out.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserSlam": a hop, both palms raised high, then the slam) the ground round the feet starts to
--            boil: wet sheen, thin orange-glowing cracks, bubbles, water spitting up higher and faster; a thin pale
--            ring marks the edge of the slam.
--   impact   the palms hit: a small star and a white foam disc at the feet, a low splash crown, a short warm world
--            dim (0.15 s). Then the eruptions: rings of geysers burst up one after another, each ring further out
--            (timed to the server's RingSpeed, so a body is launched just as the geysers reach it), each a spout of
--            real water particles flying up and raining back down, foam glowing in it, a foam ring running with
--            them; the ground left dark and wet with orange cracks cooling.
--   end      the last ring rains back down at the edge, thin steam lifts off the wet floor.
--   hit      scalding water and steam off the body; it flashes hot-water blue (once a second at most).
--
-- Interface: GeyserSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same handle), GeyserSlam.impact(data) (Fx/Slam.luau Own), GeyserSlam.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local GK = require(script.Parent.GeyserKit)

local GeyserSlam = {}

local RINGS = 4 -- rings of geysers racing out

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function GeyserSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local inner = GK.groundCharge(data, wu, {
		points = function()
			local pts = {}
			local a0 = math.random() * math.pi * 2
			for i = 1, 6 do
				local a = a0 + i / 6 * math.pi * 2
				table.insert(pts, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * (2.4 + math.random() * 1.2))
			end
			return pts
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		crack = 2.2,
	})
	-- a thin pale ring marking the edge of the slam, faintly pulsing
	local ring = g
		and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.65 })
	if ring and g then
		local s = ring.Size
		local r = spell.Radius
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(g.position + g.normal * 0.08, g.normal)
		Common.cleanup(ring, wu + 1)
		local t0 = os.clock()
		Kit.every(function()
			if not ring.Parent then
				return false
			end
			ring.Transparency = 0.65 + 0.12 * math.sin((os.clock() - t0) * 14)
			return true
		end)
	end
	local handle = { t0 = os.clock() }
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		if inner then
			inner.stop(cancelled)
		end
		if ring then
			Kit.fade(ring, if cancelled then 0.3 else 0.08, { thin = "XZ" })
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact: the rings of geysers =====

function GeyserSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local speed: number = spell.RingSpeed or 26
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local lod = budget.lod
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small star at the feet, a white foam disc, a low splash crown, a short warm dim
	Kit.starFlash(center + n * 0.8, el.Core, 5, 2)
	Common.disc(center + n * 0.08, n, el.Core, 1.5, r * 0.4, 0.08, 0.15)
	Water.crown(center, n, 4.5, el, { time = 0.45, tall = 0.6 })
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 0.9, 1.6, 0.8, { budget = budget })
	Ground.crack(center, n, 6, { glow = GK.HEAT.Primary, glowCore = GK.HEAT.Core, glowTime = 1.2, life = 3 })
	Water.wetGround(center, n, r * 2, 3, el)
	Common.sound("SlamImpact", center)
	Common.sound("PillarRise", center)
	Common.shake(0.5, 0.3, center, 50)

	-- a foam ring running out with the eruptions
	local runTime = r / speed
	Mesh.play("FoamRing", {
		cf = Mesh.up(center + n * 0.1, n, math.random() * 6),
		scale = Vector3.new(1.5, 0.8, 1.5),
		grow = Vector3.new(r * 0.62, 0.5, r * 0.62),
		growEase = "linear",
		time = runTime + 0.3,
		hold = 0.4,
		color = el.Secondary,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.35, 1 },
	})

	-- the rings: each a circle of spouts bursting up when the hit reaches that distance
	local scale = if lod >= 1 then 1 elseif lod >= 0.5 then 0.6 else 0.35
	local phase = math.random() * math.pi * 2
	for k = 1, RINGS do
		local dist = 3 + (r - 3) * (k - 0.5) / RINGS
		local height = 10 - k * 1.2 -- PLACEHOLDER look: the inner geysers are the tallest
		local speedUp = GK.v0(height)
		local rise = speedUp / GK.G
		task.delay(dist / speed, function()
			local rb = Kit.budget.new(center, mine) -- each ring is its own beat (its own emitter budget)
			local count = math.max(4, math.floor((4 + dist * 0.6) * scale))
			local streaks, foams, splashes = {}, {}, {}
			for i = 1, count do
				local a = phase + k * 0.5 + (i / count) * math.pi * 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = center + out * dist
				local g = Ground.find(p + n * 3, n, 6)
				local gp = if g then g.position else p
				local cf = GK.upFrame(gp + n * 0.3, n)
				table.insert(streaks, { at = cf, n = 10 })
				table.insert(foams, { at = cf, n = 2 })
				if i % 2 == 0 then
					table.insert(splashes, { at = CFrame.new(gp + n * 0.9), n = 1 })
				end
			end
			Kit.emitMany(
				GK.waterStreak(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(6, 6),
					Speed = NumberRange.new(speedUp * 0.75, speedUp),
					Thick = 0.18,
					Lifetime = NumberRange.new(rise * 1.2, rise * 1.7),
				}),
				streaks,
				{ budget = rb, lanes = 2 }
			)
			Kit.emitMany(
				GK.foamGlow(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(3, 3),
					Speed = NumberRange.new(speedUp * 0.8, speedUp),
					Size = Common.nseq({ { 0, 1.6 }, { 1, 2.4 } }),
					Lifetime = NumberRange.new(rise * 0.9, rise * 1.05),
				}),
				foams,
				{ budget = rb, lanes = 2 }
			)
			Kit.emitMany(
				Kit.flip("WaterSplash", {
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.2,
					LightInfluence = 0.55,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(0, 1),
					SpreadAngle = Vector2.new(8, 8),
					Size = Common.nseq({ { 0, 3 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 0 }, { 0.75, 0.2 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.45, 0.55),
					Rotation = NumberRange.new(-10, 10),
					RotSpeed = NumberRange.new(0),
				}),
				splashes,
				{ budget = rb, lanes = 1 }
			)
			-- droplets raining back down off the ring, the heat flashing at a few vents
			local a = phase + math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local _, att = Common.anchor(GK.upFrame(center + out * dist + n * 0.5, n), 3)
			Water.drops(att, Kit.budget.count(10, lod), el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(speedUp * 0.6, speedUp * 0.9),
				Acceleration = Vector3.new(0, -GK.G, 0),
				Lifetime = NumberRange.new(rise * 1.6, rise * 2),
			}, rb)
			Kit.starFlash(center + out * dist + n * 1.2, el.Core, 3.5, 2, { streak = false, pop = false })
			Common.burst(att, 1, GK.heatGlow({ Size = NumberSequence.new(3), Lifetime = NumberRange.new(0.18) }))
			if k == 1 or k == RINGS then
				Common.sound("SplashCast", center + out * dist)
			end
		end)
	end
	-- the end: thin steam lifting off the wet floor
	task.delay(runTime + 0.6, function()
		Kit.flipBurst(
			center + n * 1.5,
			"SmokeRoll",
			Kit.budget.count(5, lod),
			GK.steam(el, {
				Shape = Enum.ParticleEmitterShape.Sphere,
				Speed = NumberRange.new(r * 0.4, r * 0.6),
				SpreadAngle = Vector2.new(180, 10),
				Drag = 2,
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}),
			{ budget = budget }
		)
	end)
end

-- ===== a struck body =====

function GeyserSlam.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserSlam
