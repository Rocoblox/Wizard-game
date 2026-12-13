-- Freeze Slam look (Epic wave 3, Frost + Water + Slam: "ground pound around you, made of Freeze"; Freeze).
-- Server: Forms/Slam.luau with option RingSpeed (each body is frozen when the freezing front reaches it). Epic waves
-- brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's palette and recipe (Fx/FreezeKit.luau), its own shape: not
-- spikes (Glacier Slam), a flat sheet of water flooding out over the floor and flash-freezing behind its edge.
-- Nothing tall or bright stays on the caster.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeSlam": a hop, both palms raised, then the slam) water wells up out of the floor round the
--            feet, drops leaping at a few points, white frost creeping over it; a thin pale ring marks the reach.
--   impact   the palms hit: a small star and a low splash crown at the feet, a short cold world dim (0.15 s). A ring
--            of water races out over the floor (timed to the server's RingSpeed): a wave front of spray and drops,
--            and right behind it the floor turns to ice: irregular plates of clear ice, white frost lines, short
--            crystals snapping up in a ring, frost glints. Bodies freeze as the front reaches them (the Freeze crystals).
--   end      the front fades at the edge in a breath of cold mist; the ice cracks and thaws a moment later.
--   hit      freezing spray off the body; it flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--
-- Interface: FreezeSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same handle), FreezeSlam.impact(data) (Fx/Slam.luau Own), FreezeSlam.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FK = require(script.Parent.FreezeKit)

local FreezeSlam = {}

local RINGS = 4 -- beats of the freezing front racing out

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function FreezeSlam.charge(data, windUp: number?)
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
	local inner = FK.groundCharge(data, wu, {
		points = function()
			local pts = {}
			local a0 = math.random() * math.pi * 2
			for i = 1, 6 do
				local a = a0 + i / 6 * math.pi * 2
				table.insert(pts, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * (2.2 + math.random() * 1.2))
			end
			return pts
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		frost = 5,
	})
	-- a thin pale ring marking the reach, faintly pulsing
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

-- ===== impact: the freezing front =====

function FreezeSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local speed: number = spell.RingSpeed or 22
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local lod = budget.lod
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small star at the feet, a low splash crown, a short cold dim
	Kit.starFlash(center + n * 0.8, el.Core, 4.5, 2)
	Water.crown(center, n, 4, el, { time = 0.4, tall = 0.5 })
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 0.9, 1.5, 0.9, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("SplashCast", center)
	Common.shake(0.45, 0.3, center, 50)

	local runTime = r / speed
	-- the wave front: a foam ring running out over the floor
	Mesh.play("FoamRing", {
		cf = Mesh.up(center + n * 0.1, n, math.random() * 6),
		scale = Vector3.new(1.4, 0.6, 1.4),
		grow = Vector3.new(r * 0.62, 0.4, r * 0.62),
		growEase = "linear",
		time = runTime + 0.25,
		hold = 0.2,
		color = el.Secondary,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.4, 1 },
	})
	-- the ice left behind it: plates laid down beat by beat, frost lines, a ring of crystals snapping up
	local scale = if lod >= 1 then 1 elseif lod >= 0.5 then 0.6 else 0.35
	local phase = math.random() * math.pi * 2
	local allCrystals = {}
	local allPlates = {}
	local life = 2.6 -- PLACEHOLDER look: how long the frozen floor stays
	for k = 1, RINGS do
		local dist = 2.5 + (r - 2.5) * (k - 0.5) / RINGS
		task.delay(dist / speed, function()
			local rb = Kit.budget.new(center, mine)
			local count = math.max(4, math.floor((4 + dist * 0.5) * scale))
			local sprays = {}
			for i = 1, count do
				local a = phase + k * 0.45 + (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.3
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = center + out * dist
				local g = Ground.find(p + n * 3, n, 6)
				local gp = if g then g.position else p
				local gn = if g then g.normal else n
				table.insert(sprays, { at = CFrame.lookAt(gp + gn * 0.4, gp + gn * 0.4 + out + gn * 0.6), n = 4 })
				-- clear ice plates (irregular sizes and turns: no regular pattern)
				if i % 2 == k % 2 then
					local plate = Mesh.clone("Puddle", {
						Material = Enum.Material.Ice,
						Color = if i % 3 == 0 then FK.FROST else FK.ICE:Lerp(el.Secondary, 0.3),
						Transparency = if i % 3 == 0 then 0.35 else 0.25,
						Reflectance = 0.25,
					})
					if plate then
						local s = 2.4 + dist * 0.25 + math.random() * 1.5
						local target = Vector3.new(s, 0.12, s * (0.6 + math.random() * 0.5))
						plate.Size = target * Vector3.new(0.2, 1, 0.2)
						plate.CFrame = Mesh.up(gp + gn * (0.05 + k * 0.005), gn, math.random() * 6.3)
						Common.tween(plate, 0.18, { Size = target })
						table.insert(allPlates, plate)
					end
				end
				-- short crystals snapping up at the front (every few points)
				if i % 3 == 0 then
					local c = Frost.crystal(
						if (i + k) % 2 == 0 then "CrystalShardC" else "CrystalSpireB",
						Mesh.along(gp - gn * 0.2, (gn * 1.6 + out).Unit, a),
						1 + math.random() * 1.1 - k * 0.1,
						if (i + k) % 2 == 0 then 1.2 else 0.6
					)
					if c then
						Frost.grow(c)
						table.insert(allCrystals, c)
					end
				end
			end
			-- the front itself: spray and drops flung up and out
			Kit.emitMany(
				FK.iceStreak(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(25, 25),
					Speed = NumberRange.new(10, 18),
					Acceleration = Vector3.new(0, -FK.G * 0.5, 0),
					Lifetime = NumberRange.new(0.25, 0.4),
				}),
				sprays,
				{ budget = rb, lanes = 2 }
			)
			local a = phase + math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			Kit.groundMark("frost", center + out * dist, n, 4 + dist * 0.2, { el = el, life = life, budget = rb })
			Water.splash(center + out * dist + n * 0.6, 1, el, { Size = NumberSequence.new(2.6) }, rb)
			if k == 1 or k == RINGS then
				Common.sound("ShardCast", center + out * dist)
			end
		end)
	end
	-- frost glints over the frozen floor
	local holder = Common.part({
		Size = Vector3.new(r * 1.6, 0.2, r * 1.6),
		CFrame = Mesh.up(center + n * 0.4, n, 0),
		Transparency = 1,
	})
	Common.cleanup(holder, life + 3)
	local glints = Common.emitter(holder, {
		Shape = Enum.ParticleEmitterShape.Box,
		EmissionDirection = Enum.NormalId.Top,
		Texture = Common.Tex.Spark4 or Common.Tex.Sparkle,
		Color = Common.seq(FK.WHITE, FK.FROST),
		LightEmission = 1,
		Rate = 14 * lod,
		Size = Common.nseq({ { 0, 0 }, { 0.4, 0.4 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.4, 0.8),
	})
	-- the end: a breath of cold mist at the edge, then the ice cracks and thaws
	task.delay(runTime + 0.1, function()
		Kit.flipBurst(
			center + n * 1,
			"FrostMist",
			Kit.budget.count(6, lod),
			FK.coldMist(el, {
				Shape = Enum.ParticleEmitterShape.Sphere,
				Speed = NumberRange.new(r * 0.5, r * 0.7),
				SpreadAngle = Vector2.new(180, 8),
				Drag = 2.5,
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Lifetime = NumberRange.new(0.9, 1.2),
			}),
			{ budget = budget }
		)
	end)
	task.delay(runTime + life, function()
		glints.Enabled = false
		Frost.popInOrder(allCrystals, 0.02, el, Kit.budget.new(center, mine))
		Kit.fade(allPlates, 0.6, { thin = "XZ" })
	end)
end

-- ===== a struck body =====

function FreezeSlam.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeSlam
