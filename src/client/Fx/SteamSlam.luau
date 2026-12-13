-- Steam Slam look (Epic wave 1, Fire + Frost + Slam: "ground pound around you, made of Steam"; Burn, Blind).
-- Server: Forms/Slam.luau with option RingSpeed (each body is hit when the steam reaches it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe (Fx/SteamKit.luau), its own shape: not a
-- cloud thrown somewhere, but the ground under the caster bursting like a boiler, a rolling wall of scalding steam
-- racing OUT from the caster over the floor. Nothing big or bright stays on the caster: the steam rolls away.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamSlam": a hop with the right fist raised high, the left palm down over the ground) vents
--            hiss open in a ring round the feet: thin cracks glowing orange, steam seeping and coughing up out of
--            them faster and faster, droplets spat; a thin pale ring marks the edge of the slam.
--   impact   the fist hits: a small white star at the feet, a thin white disc on the floor, a short warm world dim
--            (0.15 s). Then the wave: a rolling wall of white steam with the heat glowing orange at its foot races
--            out over the ground ring by ring (timed to the server's RingSpeed, so a body is hit just as the steam
--            reaches it), a thin steam ring and a wet foam ring running with it, droplets flung off its top; behind
--            it, geysers of steam vent straight up out of the cracks.
--   end      the rolled-out steam lifts and thins away at the edge; the ground stays dark and wet for a moment.
--   hit      steam bursting off the body, which flashes the heat orange (once a second at most).
--
-- Interface: SteamSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same handle), SteamSlam.impact(data) (Fx/Slam.luau Own), SteamSlam.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SK = require(script.Parent.SteamKit)

local SteamSlam = {}

local RINGS = 5 -- steps of the rolling wall (each a ring of puffs)

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function SteamSlam.charge(data, windUp: number?)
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
	local inner = SK.groundCharge(data, wu, {
		points = function()
			local pts = {}
			local a0 = math.random() * math.pi * 2
			for i = 1, 6 do
				local a = a0 + i / 6 * math.pi * 2
				table.insert(pts, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * (2.2 + math.random() * 0.8))
			end
			return pts
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		crack = 2.4,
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

-- ===== impact: the rolling wall of steam =====

function SteamSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local speed: number = spell.RingSpeed or 30
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small star at the feet, a thin white disc, a short warm dim
	Kit.starFlash(center + n * 0.8, el.Light, 5, 2, { core = el.Core })
	Common.disc(center + n * 0.08, n, el.Core, 1.5, r * 0.5, 0.08, 0.15)
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 0.9, 1.6, 0.7, { budget = budget })
	Ground.crack(center, n, 6, { glow = el.Primary, glowCore = el.Light, glowTime = 1, life = 3 })
	Ground.scorch(center, n, r * 1.2, 2.5, 0.6) -- the floor goes dark and wet
	Common.sound("SlamImpact", center)
	Common.sound("CloudCast", center)
	Common.shake(0.5, 0.3, center, 50)

	-- a thin steam ring and a wet foam ring running out with the wall
	local runTime = r / speed
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.15, n),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(r * 0.72, 0.15, r * 0.72),
		growEase = "linear",
		time = runTime + 0.1,
		hold = 0.6,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Mesh.play("FoamRing", {
		cf = Mesh.up(center + n * 0.1, n, math.random() * 6),
		scale = Vector3.new(1.2, 0.8, 1.2),
		grow = Vector3.new(r * 0.62, 0.5, r * 0.62),
		growEase = "linear",
		time = runTime + 0.3,
		hold = 0.4,
		color = el.Secondary,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.4, 1 },
	})

	-- the wall: RINGS rings of rolling steam, each laid down when the hit reaches that distance
	local puff = SK.vapour(el, {
		Rate = 0,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(25, 15),
		Speed = NumberRange.new(speed * 0.25, speed * 0.4),
		Drag = 2.5,
		Acceleration = Vector3.new(0, 3, 0),
		Size = Common.nseq({ { 0, 2.5 }, { 0.5, 4.5 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.3 }, { 0.6, 0.5 }, { 1, 1 } }),
		RotSpeed = NumberRange.new(-40, 40),
		Lifetime = NumberRange.new(0.9, 1.3),
	})
	local glowPuff = {
		Rate = 0,
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(speed * 0.2, speed * 0.3),
		Drag = 3,
		Size = Common.nseq({ { 0, 3 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
		ZOffset = -1,
	}
	local scale = if lod >= 1 then 1 elseif lod >= 0.5 then 0.65 else 0.4
	local phase = math.random() * math.pi * 2
	for k = 1, RINGS do
		local dist = r * (k - 0.4) / RINGS
		task.delay(dist / speed, function()
			local count = math.max(4, math.floor((5 + dist * 0.9) * scale))
			local jobs, glows = {}, {}
			for i = 1, count do
				local a = phase + k * 0.4 + (i / count) * math.pi * 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = center + out * dist + n * 1.2
				local cf = CFrame.lookAt(p, p + out + n * 0.35)
				table.insert(jobs, { at = cf, n = 2 })
				if i % 2 == 0 then
					table.insert(glows, { at = CFrame.lookAt(p - n * 0.8, p - n * 0.8 + out), n = 1 })
				end
			end
			Kit.emitMany(puff, jobs, { budget = budget, lanes = 3 })
			Kit.emitMany(glowPuff, glows, { budget = budget, lanes = 2 })
			-- droplets flung off the top of the wall
			local a = phase + math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			Kit.sparks(center + out * dist + n * 2.5, 6, {
				el = el,
				dir = (out + n).Unit,
				spread = 60,
				speed = { 15, 30 },
				gravity = 55,
				life = { 0.25, 0.45 },
				size = 0.14,
				budget = budget,
			})
		end)
	end
	-- behind it: geysers of steam venting straight up out of the cracks
	task.delay(0.15, function()
		local vents = if lod >= 1 then 5 elseif lod >= 0.5 then 3 else 1
		for i = 1, vents do
			task.delay(i * 0.07, function()
				local a = phase + i / vents * math.pi * 2 + math.random() * 0.5
				local d = 2.5 + math.random() * r * 0.35
				local g = Ground.find(center + Vector3.new(math.cos(a) * d, 2, math.sin(a) * d), Vector3.yAxis, 6)
				local p = if g then g.position else center + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
				Kit.flipBurst(
					p + Vector3.new(0, 0.3, 0),
					"SmokeRoll",
					4,
					SK.vapour(el, {
						EmissionDirection = Enum.NormalId.Top,
						SpreadAngle = Vector2.new(6, 6),
						Speed = NumberRange.new(16, 24),
						Drag = 2.5,
						Size = Common.nseq({ { 0, 0.8 }, { 1, 4 } }),
						Lifetime = NumberRange.new(0.7, 1),
					}),
					{ budget = budget }
				)
			end)
		end
	end)
	-- the end: what rolled out lifts and thins away at the edge
	task.delay(runTime + 0.2, function()
		Kit.flipBurst(
			center + n * 3,
			"SmokeRoll",
			6,
			SK.vapour(el, {
				Shape = Enum.ParticleEmitterShape.Sphere,
				Speed = NumberRange.new(r * 0.5, r * 0.7),
				SpreadAngle = Vector2.new(180, 10),
				Drag = 2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 4 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.65 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.2, 1.6),
			}),
			{ budget = budget }
		)
	end)
end

-- ===== a struck body =====

function SteamSlam.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamSlam
