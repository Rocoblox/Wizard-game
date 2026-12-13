-- Flame Ring look (Fire + Slam, Source "Ground"; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: the caster whirls fire overhead during the hop and
-- punches it into the ground (CastPose "FlameRing"); the ground erupts in a ring of fire that rolls outward.
-- No shockwave of rock, crystals or lightning (Arcane Force Slam, Frost Nova, Thunder Slam).
--
-- In plain words, phase by phase:
--   charge   the area is marked on the ground first: a fire-coloured rune circle the size of the blast. Under
--            the feet the ground cracks and glows white-hot to orange, three flames chase each other round the
--            feet, embers and a soot haze rise, and a low warm light grows.
--   release  f0: a hard star at the punch, a spiky fire crown (SpikeBurst) and a crown of thin flame blades
--            (Blender "FlameCrown") bursting up round the caster, the floor light, the rune goes.
--            Then the ring of fire rolls outward over the ground to the edge of the hit area: a white-hot thin ring
--            leading, a wall of thin flame blades riding it and thinning out, real flames (FireBurstHD) thrown along
--            with the front, streak sparks spraying off it. Molten chunks fly out of the centre.
--   tail     a scorched ring with small flames left burning on it, a magma burn with glowing cracks in the
--            middle cooling to dark, a dark smoke column rising, embers drifting for ~2 s.
--   hit      every body in the ring flashes fire orange (found here: the impact message has no list).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local FlameRing = {}

local ROLL = 0.42 -- seconds for the fire to reach the edge
local BLADES = 18 -- flame blades riding the front

type ChargeState = { t0: number, rune: any?, stop: (cancelled: boolean) -> () }
local active: { [Instance]: ChargeState } = {}

local function groundUnder(pos: Vector3, ignore: Instance?): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder, ignore :: any }
	local hit = workspace:Raycast(pos, Vector3.new(0, -14, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- The charge. Called twice for one cast (Fx/Slam.luau "SlamCharge" and Fx/Charge.luau "CastCharge", which
-- passes windUp): the second call just returns the same charge.
function FlameRing.charge(data, windUp: number?)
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
	if old then
		old.stop(false)
	end
	local mine = Kit.isMine(char)
	local lod = Kit.budget.lod(root.Position, mine)
	local feet, normal = groundUnder(root.Position, char)
	local t0 = os.clock()
	local done = false

	-- 1. the telegraph: a rune circle the size of the blast, in fire colours (stopped by the slam)
	local rune = Kit.groundMark("rune", feet, normal, (spell.Radius or 17) * 2, { el = el, life = wu + 0.4 })
	-- 2. the ground under the feet cracks and glows (white-hot cooling to orange), a scorch spreads
	Ground.crack(feet, normal, 6, { glow = el.Primary, glowCore = el.Core, glowTime = wu + 0.6, life = wu + 1.5 })
	Ground.scorch(feet, normal, 7, wu + 1.5, 0.3)
	-- 3. three flames chasing each other round the feet, embers and a soot haze rising
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(feet) })
	Common.cleanup(holder, wu + 1.2)
	local flames = {}
	for i = 0, 2 do
		local a = Instance.new("Attachment")
		local ang = i * math.pi * 2 / 3
		a.Position = Vector3.new(math.cos(ang) * 2.4, 0.2, math.sin(ang) * 2.4)
		a.Parent = holder
		table.insert(
			flames,
			Common.emitter(
				a,
				Flame.fire({
					Size = Common.nseq({ { 0, 1.2 }, { 1, 2.2 } }),
					Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }),
					Speed = NumberRange.new(2, 4),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(10, 10),
					Acceleration = Vector3.new(0, 5, 0),
					Lifetime = NumberRange.new(0.35, 0.45),
					Rate = 26 * math.max(lod, 0.5),
				})
			)
		)
	end
	local base = Instance.new("Attachment")
	base.Parent = holder
	local embers = Common.emitter(
		base,
		Flame.embers(el, {
			Rate = 30 * lod,
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(3, 7),
			Acceleration = Vector3.new(0, 4, 0),
			Lifetime = NumberRange.new(0.5, 0.9),
		})
	)
	local haze = Common.emitter(
		base,
		Flame.smoke(el.Dark, {
			Rate = if lod > 0.3 then 8 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(40, 40),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
			ZOffset = -1,
		})
	)
	local light = if lod > 0.3 then Common.light(holder, el.Light, 6, 0) else nil
	Kit.starFlash(feet + normal * 0.5, el.Secondary, 2, 2, { pop = false, streak = false })
	Common.sound("FlameCast", root)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if done or not root.Parent then
			return
		end
		local k = math.clamp(t / math.max(wu, 0.05), 0, 1)
		holder.CFrame = CFrame.new(root.Position.X, feet.Y, root.Position.Z) * CFrame.Angles(0, t * 9, 0)
		if light then
			light.Range = 6 + 8 * k
			light.Brightness = (0.3 + 1.2 * k) * (1 + (math.random() - 0.5) * 0.2)
		end
	end)

	local state: ChargeState
	state = {
		t0 = t0,
		rune = rune,
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			conn:Disconnect()
			if active[char] == state then
				active[char] = nil
			end
			for _, e in ipairs(flames) do
				e.Enabled = false
			end
			embers.Enabled = false
			haze.Enabled = false
			if light then
				Common.tween(light, 0.15, { Brightness = 0 })
			end
			if cancelled then
				if rune then
					rune:stop()
				end
				Kit.sparks(holder.Position + Vector3.new(0, 0.5, 0), 12, {
					el = el,
					speed = { 6, 14 },
					gravity = 50,
					life = { 0.25, 0.45 },
					lod = lod,
				})
				Common.burst(
					base,
					4,
					Flame.smoke(el.Dark, {
						Speed = NumberRange.new(1, 3),
						Acceleration = Vector3.new(0, 4, 0),
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.6, 0.8),
					})
				)
				Common.sound("CastFizzle", holder.Position)
			end
		end,
	}
	active[char] = state
	-- a cancelled cast (Fx/Charge.luau calls stop(true) through the handle; the Slam path listens here)
	local cancelConn
	cancelConn = Common.Cancelled.Event:Connect(function(caster)
		if caster == char then
			cancelConn:Disconnect()
			state.stop(true)
		end
	end)
	task.delay(wu + 0.5, function()
		if cancelConn.Connected then
			cancelConn:Disconnect()
		end
	end)
	-- released (no impact message would mean the cast died): the flames stop by themselves after the charge
	task.delay(wu, function()
		if not done then
			done = true
			conn:Disconnect()
			for _, e in ipairs(flames) do
				e.Enabled = false
			end
			embers.Enabled = false
			haze.Enabled = false
			if light then
				Common.tween(light, 0.15, { Brightness = 0 })
			end
			if active[char] == state then
				-- keep the rune until the impact stops it (or its own life ends)
				task.delay(0.6, function()
					if active[char] == state then
						active[char] = nil
					end
				end)
			end
		end
	end)
	return state
end

function FlameRing.impact(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local caster = data.caster
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(center, mine)
	local lift = center + normal * 0.15

	local st = caster and active[caster]
	if st then
		if st.rune then
			st.rune:stop()
		end
		active[caster] = nil
	end

	-- f0: the peak. A hard star, a spiky fire crown (3 frames), a crown of flame blades bursting up round the caster
	Kit.starFlash(center + normal * 1.2, el.Primary, 12, 3)
	Mesh.energy(
		"SpikeBurst",
		{ cf = Mesh.up(center + normal * 0.8, normal), scale = 3.4, time = 0.05, cut = true, dark = false },
		el
	)
	if Mesh.has("FlameCrown") then
		Mesh.play("FlameCrown", {
			cf = Mesh.up(lift + normal * 1.4, normal),
			scale = Vector3.new(1.6, 2.6, 1.6),
			grow = Vector3.new(3.2, 0.35, 3.2),
			time = 0.34,
			hold = 0.12,
			color = el.Secondary,
			colorTo = el.Primary,
			alpha = { 0.1, 1 },
		})
		Mesh.play("FlameCrown", {
			cf = Mesh.up(lift + normal * 1.0, normal, 0.5),
			scale = Vector3.new(1.2, 1.8, 1.2),
			grow = Vector3.new(2.6, 0.3, 2.6),
			time = 0.18,
			hold = 0.08,
			color = el.Core,
			colorTo = el.Secondary,
			alpha = { 0, 1 },
		})
	end
	Kit.floorLight(center, el.Light, 20, 2.4, 0.7, { budget = budget })
	Common.sound("FlameCast", center)
	Common.sound("BodyLand", center)
	Common.shake(0.4, 0.3, center, 40)
	Flame.overlayAround(center, r + 2, caster, el, 0.2)

	-- the front: a white-hot thin ring leading, with an orange copy just behind it
	Mesh.play("RingThin", {
		cf = Mesh.up(lift, normal),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(r / 1.5, 0.25, r / 1.5),
		growEase = "out",
		time = ROLL + 0.08,
		hold = 0.6,
		color = el.Core,
		colorTo = el.Secondary,
		alpha = { 0, 1 },
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(lift + normal * 0.05, normal),
		scale = Vector3.new(1.4, 6, 1.4),
		grow = Vector3.new(r / 1.5, 0.3, r / 1.5),
		growEase = "out",
		time = ROLL + 0.2,
		hold = 0.3,
		color = el.Primary,
		alpha = { 0.25, 1 },
	})
	-- a wall of thin flame blades riding the front, leaning outward, thinning away as they go
	-- (drag d: they travel v / d studs, so v = r * d brings them to the edge)
	local drag = 5
	local nb = if budget.lod >= 1 then BLADES elseif budget.lod >= 0.5 then 12 else 6
	for i = 1, nb do
		local a = (i / nb) * math.pi * 2 + math.random() * 0.2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local d = (normal + out * 0.35).Unit
		Flame.blade(lift + out * 1.5, d, el, {
			len = 3.6 + math.random() * 1.8,
			width = 1.5,
			vel = out * r * drag * 0.95,
			drag = drag,
			time = ROLL + 0.15,
			roll = a + math.pi / 2,
			alpha = 0.2,
		})
	end

	-- real flames thrown along with the front (one moving emitter per direction; a thin ring of fire)
	local N = if budget.lod >= 1 then 20 elseif budget.lod >= 0.5 then 12 else 6
	local heads = {}
	local perHead = math.max(1, math.floor(budget:take("particles", N * 8) / N))
	for i = 1, N do
		local a = (i / N) * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local hd, att = Common.anchor(CFrame.new(lift + normal * 0.5), ROLL + 1.5)
		local e = Common.emitter(
			att,
			Flame.fire({
				Size = Common.nseq({ { 0, 1.6 }, { 0.5, 2.8 }, { 1, 2 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
				Speed = NumberRange.new(r / ROLL * 0.3, r / ROLL * 0.45),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(8, 8),
				Drag = 3,
				Acceleration = Vector3.new(0, 10, 0),
				Lifetime = NumberRange.new(0.4, 0.55),
				Rate = perHead / ROLL,
			})
		)
		table.insert(heads, { part = hd, out = out, e = e })
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / ROLL, 0, 1)
		local d = r * (1 - (1 - k) ^ 2)
		for _, h in ipairs(heads) do
			local p = lift + normal * 0.5 + h.out * d
			h.part.CFrame = CFrame.lookAt(p, p + h.out)
		end
		if k >= 1 then
			conn:Disconnect()
			for _, h in ipairs(heads) do
				h.e.Enabled = false
			end
		end
	end)

	-- +35 ms: streak sparks spraying off the centre and along the ground
	task.delay(0.035, function()
		Kit.sparks(center + normal * 0.8, 36, {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 40, 90 },
			life = { 0.2, 0.4 },
			gravity = 50,
			budget = budget,
		})
	end)
	-- +60 ms: molten chunks thrown out of the centre, cooling to dark as they fly
	task.delay(0.06, function()
		if not Mesh.has("EmberChunk") then
			return
		end
		for _ = 1, (if budget.lod >= 1 then 7 elseif budget.lod >= 0.5 then 4 else 2) do
			local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.3, math.random() - 0.5) * 2.2).Unit
			Mesh.play("EmberChunk", {
				cf = CFrame.new(center + normal * 0.6) * Mesh.randomTurn(),
				scale = 0.4 + math.random() * 0.45,
				vel = out * (24 + math.random() * 20),
				gravity = 90,
				drag = 0.6,
				spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
				time = 0.8 + math.random() * 0.5,
				hold = 0.75,
				color = el.Secondary,
				colorTo = el.Primary:Lerp(el.Dark, 0.65),
				alpha = { 0, 1 },
			})
		end
	end)

	-- the tail: a scorched ring with small flames left burning on it, a magma burn in the middle
	Kit.groundMark("magma", center, normal, 9, { el = el, budget = budget, coolTime = 2.2 })
	task.delay(ROLL * 0.8, function()
		local fires = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 3
		local np = budget:take("particles", fires * 6)
		for i = 1, 14 do
			local a = (i / 14) * math.pi * 2
			local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.92
			local g = Ground.find(p + normal, normal, 4)
			if g then
				Ground.scorch(g.position, g.normal, r * 0.32, 3)
			end
			if i % math.max(1, math.floor(14 / fires)) == 0 and np > 0 then
				local _, att = Common.anchor(CFrame.lookAt(p + normal * 0.3, p + normal * 2), 2.8)
				local e = Common.emitter(
					att,
					Flame.fire({
						Size = Common.nseq({ { 0, 1 }, { 0.5, 1.8 }, { 1, 0.4 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 3),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(10, 10),
						Acceleration = Vector3.new(0, 4, 0),
						Lifetime = NumberRange.new(0.6, 0.9),
						Rate = 6,
					})
				)
				task.delay(1.1 + math.random() * 0.5, function()
					e.Enabled = false
				end)
			end
		end
	end)
	for _ = 1, 3 do -- the ground inside is blackened too
		local p = center + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * r * 0.8
		local g = Ground.find(p + normal, normal, 4)
		if g then
			Ground.scorch(g.position, g.normal, r * 0.35, 3, 0.6)
		end
	end

	-- +200 ms: the dark smoke column rising out of the middle, drawn behind the fire; embers drifting
	task.delay(0.2, function()
		Kit.flipBurst(
			center + normal * 2,
			"SmokeRoll",
			8,
			Flame.smoke(el.Dark, {
				Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(40, 40),
				Speed = NumberRange.new(4, 9),
				Drag = 1,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 8.5 } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.35 }, { 0.6, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.3, 1.8),
				ZOffset = -1.5,
			}),
			{ budget = budget }
		)
		local n = budget:take("particles", 30)
		if n > 0 then
			local _, att = Common.anchor(CFrame.lookAt(center + normal * 0.5, center + normal * 3), 2.6)
			Common.burst(
				att,
				n,
				Flame.embers(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(70, 70),
					Speed = NumberRange.new(6, 18),
					Drag = 1,
					Acceleration = Vector3.new(0, 2, 0),
					Lifetime = NumberRange.new(1, 2),
				})
			)
		end
	end)
end

return FlameRing
