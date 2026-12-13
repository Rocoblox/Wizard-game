-- Rock Pillar look (Earth alone, Form Pillar, Source Ground; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
-- Called through Fx/Earth.luau (PillarCast -> warn, PillarRise -> rise) and Fx/Charge.luau (charge).
--
--   charge   the caster stamps: molten cracks creep out from under the foot, stones lift off the floor and hang
--            trembling, dust curls round the legs, gold specks rise, a small warm floor glow (Earth.groundCharge).
--   warning  at the aimed spot the ground answers (the area is marked before it lands): glowing cracks race out
--            from the middle, a thin amber ring lies on the ground at the launch radius, a warm glow pools under
--            it, pebbles hop, dust puffs and the ground rumbles.
--   rise     frame one: a hard gold star, a white ground flash, and a pillar of stacked rock strata (Blender
--            "StrataPillar") punches up out of the ground in 3 frames with molten gold seams between its layers
--            (StrataCore) that cool white -> gold -> amber -> ember. Leaning spikes and spike clusters burst up round
--            its foot, a thin shock ring races out, streak sparks, real rocks fly, bounce and settle, dust rolls
--            out along the ground and kicks up in a column, a crater rim and broken slabs, a short floor light,
--            the launched bodies flash gold.
--   tail     embers drift off the seams, grit trickles off the pillar; after 2.2 s it all sinks back into the
--            ground with a last puff of dust.
-- Visual only: the server launches people (Forms/Pillar.luau).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local RockPillar = {}

local HOLD = 2.2 -- seconds the pillar stands before sinking back
local SINK = 0.5
local HEIGHT = 12 -- studs: a column that towers over the launched bodies
local SPIKES = { "StoneSpikeA", "StoneSpikeB", "StoneSpikeC" }
local SPIKE_BASE = { StoneSpikeA = 1.4348, StoneSpikeB = 1.1197, StoneSpikeC = 1.2692 } -- studs below the centre
local SPIKE_H = { StoneSpikeA = 2.8697, StoneSpikeB = 2.2393, StoneSpikeC = 2.5383 }

-- the warning's running bits, so the rise can switch them off
local warnings: { [any]: { emitters: { ParticleEmitter } } } = {}

local function key(data)
	return tostring(data.caster)
		.. ":"
		.. tostring(math.floor(data.point.X))
		.. ":"
		.. tostring(math.floor(data.point.Z))
end

-- ===== charge: the stamp =====

function RockPillar.charge(data, windUp: number)
	return Earth.groundCharge(data, windUp, { stones = 6, reach = 3.2 })
end

-- ===== warning =====

function RockPillar.warn(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.45
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)

	-- glowing cracks racing out from the middle, and the thin ring marking the launch area
	Earth.cracksOut(point, r * 1.5, if budget.lod >= 1 then 7 else 4, el, warning * 0.75, {
		cool = warning + 0.9,
		life = warning + 3,
		width = 0.2,
		start = 0.2,
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.08, normal),
		scale = Vector3.new(r * 1.15, 3, r * 1.15),
		grow = Vector3.new(0.88, 1, 0.88),
		time = warning + 0.1,
		hold = 0.85,
		color = el.Light,
		alpha = { 0.15, 1 },
		spin = Vector3.new(0, 0.8, 0),
	})
	-- a warm glow pooling on the floor, pebbles hopping, dust puffing up
	local holder, att = Common.anchor(CFrame.lookAt(point + normal * 0.15, point + normal * 2), warning + 2)
	holder.Size = Vector3.new(r * 1.6, 0.2, r * 1.6)
	local emitters: { ParticleEmitter } = {}
	if budget:take("emitters", 3) >= 3 then
		table.insert(
			emitters,
			Common.emitter(att, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(el.Light),
				LightEmission = 1,
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(0.01),
				Size = Common.nseq({ { 0, r * 1.2 }, { 1, r * 1.6 } }),
				Transparency = Common.nseq({ { 0, 0.75 }, { 1, 0.9 } }),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 30,
				LockedToPart = true,
			})
		)
		table.insert(
			emitters,
			Common.emitter(holder, {
				Texture = Common.Tex.Rocks,
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
				FlipbookMode = Enum.ParticleFlipbookMode.Random,
				Color = Common.seq(if look then look.color else Earth.ROCK),
				LightEmission = 0,
				LightInfluence = 1,
				Rate = 40 * budget.lod,
				Size = Common.nseq({ { 0, 0.4 }, { 1, 0.3 } }),
				Speed = NumberRange.new(6, 12),
				Acceleration = Vector3.new(0, -60, 0),
				Lifetime = NumberRange.new(0.3, 0.5),
				SpreadAngle = Vector2.new(25, 25),
				EmissionDirection = Enum.NormalId.Top,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-300, 300),
			})
		)
		table.insert(
			emitters,
			Common.emitter(
				holder,
				Earth.dustProps({
					Rate = 14 * budget.lod,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(50, 50),
					Speed = NumberRange.new(2, 5),
					Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
		)
	end
	local k = key(data)
	warnings[k] = { emitters = emitters }
	task.delay(warning + 0.3, function()
		local w = warnings[k]
		if w then
			warnings[k] = nil
			for _, e in ipairs(w.emitters) do
				e.Enabled = false
			end
		end
	end)
	Common.sound("PillarWarn", point)
	Common.shake(0.22, warning, point, 30)
end

-- ===== rise =====

-- a leaning stone spike (kit StoneSpikeA/B/C) that punches up next to the pillar and sinks with it
local function spike(look, at: Vector3, out: Vector3, scale: number, delay: number, life: number)
	local name = SPIKES[math.random(1, #SPIKES)]
	local mat, col = Earth.rockLook(look)
	local p = Mesh.clone(name, { Material = mat, Color = col:Lerp(Color3.new(0, 0, 0), math.random() * 0.15) })
	if not p then
		return
	end
	p.Size *= scale
	p.CastShadow = true
	local n: Vector3 = look.normal
	local upDir = (n + out * (0.45 + math.random() * 0.4)).Unit
	local h = SPIKE_H[name] * scale
	local standing = Mesh.along(at - n * 0.3 * scale + upDir * SPIKE_BASE[name] * scale, upDir, math.random() * 6.28)
	local sunk = standing - upDir * h * 1.05
	p.CFrame = sunk
	task.delay(delay, function()
		Common.tween(p, 0.07, { CFrame = standing }, Enum.EasingStyle.Back)
	end)
	task.delay(life, function()
		Common.tween(p, SINK, { CFrame = sunk }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	Common.cleanup(p, life + SINK + 0.1)
end

function RockPillar.rise(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)
		or { position = point, normal = normal, color = Earth.ROCK, material = Enum.Material.Slate }
	local n: Vector3 = look.normal

	-- the warning hands over
	local w = warnings[key(data)]
	if w then
		warnings[key(data)] = nil
		for _, e in ipairs(w.emitters) do
			e.Enabled = false
		end
	end

	-- 1. frame one: hard star, white ground flash, the pillar punching up in 3 frames
	Kit.starFlash(point + n * 2.2, el.Primary, 15, 3)
	Common.disc(point + n * 0.08, n, el.Core, r * 0.8, r * 2.6, 0.08, 0.1)
	Kit.floorLight(point, el.Light, 15, 2.4, 0.7, { budget = budget })
	local width = r * 1.3
	local size = Vector3.new(width, HEIGHT, width)
	local tilt = CFrame.Angles(math.rad(math.random(-5, 5)), math.random() * math.pi * 2, math.rad(math.random(-5, 5)))
	local standing = Mesh.up(point - n * 0.6, n) * tilt * CFrame.new(0, HEIGHT / 2, 0)
	local buried = standing * CFrame.new(0, -HEIGHT - 0.5, 0)
	-- (without the kit mesh: a plain block of rock, no core)
	local pillar, core = Earth.rockWithCore("StrataPillar", "StrataCore", buried, size, look, el, { cool = 1.9 })
	local t0 = os.clock()
	Kit.every(function()
		if not pillar.Parent then
			return false
		end
		local t = os.clock() - t0
		local y
		if t < 0.05 then -- shoots up past its height...
			y = -HEIGHT - 0.5 + (HEIGHT + 1.3) * (t / 0.05)
		elseif t < 0.14 then -- ...and drops back to sit
			y = 0.8 * (1 - (t - 0.05) / 0.09)
		else
			y = 0
		end
		pillar.CFrame = standing * CFrame.new(0, y, 0)
		if core then
			core.CFrame = pillar.CFrame
		end
		return t < 0.15
	end)
	Earth.sink(pillar, HOLD, SINK, HEIGHT + 1)

	-- 2. spikes and spike clusters burst up round its foot, leaning out
	local nSpikes = if budget.lod >= 1 then 7 else 4
	for i = 1, nSpikes do
		local a = (i / nSpikes) * math.pi * 2 + math.random() * 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = point + out * r * (0.6 + math.random() * 0.25)
		local g = Ground.find(at, n, 4) or look
		spike(
			g,
			g.position,
			out,
			0.9 + math.random() * 0.7,
			0.02 + math.random() * 0.06,
			HOLD - 0.1 + math.random() * 0.2
		)
	end
	if Mesh.has("SpikeCluster") and budget.lod >= 0.5 then
		for i = 1, 2 do
			local a = math.random() * math.pi * 2 + i * math.pi
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local g = Ground.find(point + out * r * 0.95, n, 4) or look
			local mat, col = Earth.rockLook(g)
			local c = Mesh.clone("SpikeCluster", { Material = mat, Color = col })
			if c then
				local s = 1.1 + math.random() * 0.4
				c.Size *= s
				c.CastShadow = true
				local up = (g.normal + out * 0.35).Unit
				local stand = Mesh.up(g.position - g.normal * 0.3, up, math.random() * 6.28)
					* CFrame.new(0, c.Size.Y / 2, 0)
				c.CFrame = stand * CFrame.new(0, -c.Size.Y, 0)
				task.delay(0.04 * i, function()
					Common.tween(c, 0.07, { CFrame = stand }, Enum.EasingStyle.Back)
				end)
				Earth.sink(c, HOLD, SINK, c.Size.Y * 1.1)
			end
		end
	end

	-- 3. shock: a thin ring racing out (fades by thinning) with a dark dust wall behind it
	Mesh.play("RingThin", {
		cf = Mesh.up(point + n * 0.12, n),
		scale = Vector3.new(r * 0.5, 4, r * 0.5),
		grow = Vector3.new(6, 0.15, 6),
		time = 0.32,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Mesh.play("ShockWall", {
		cf = Mesh.up(point + n * 0.3, n),
		scale = Vector3.new(r * 0.5, 1.3, r * 0.5),
		grow = Vector3.new(2.8, 1.3, 2.8),
		time = 0.6,
		hold = 0.1,
		material = Enum.Material.SmoothPlastic,
		color = Earth.DUST:Lerp(look.color, 0.4),
		alpha = { 0.4, 1 },
	})

	-- 4. hand-off: sparks (+35 ms), rocks (+60 ms), dust
	local _, att = Common.anchor(CFrame.lookAt(point + n * 0.8, point + n * 3), 3)
	task.delay(0.035, function()
		Kit.sparks(att, 38, {
			el = el,
			dir = n,
			spread = 45,
			speed = { 55, 110 },
			life = { 0.2, 0.45 },
			gravity = 80,
			drag = 4,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Earth.debris(point, n, 9, {
			look = look,
			size = { 0.6, 1.5 },
			speed = { 10, 22 },
			up = { 35, 60 },
			hot = 3,
			el = el,
			dust = true,
			rest = 1.3,
			budget = budget,
		})
	end)
	Earth.dustRoll(point, n, r * 2.6, { budget = budget })
	Earth.dustColumn(point, n, 2.4, { count = 10, spread = 35, budget = budget })

	-- 5. the ground: crater rim, broken slabs, cracks (the warning's cracks stay)
	Mesh.rock("Crater", {
		cf = Mesh.up(point + n * 0.05, n),
		scale = Vector3.new(r * 0.8, 1.6, r * 0.8),
		time = HOLD + SINK,
		hold = 0.85,
	}, look)
	Ground.rubble(point, n, r * 1.6, look, if budget.lod >= 1 then 10 else 5)
	Ground.pebbles(point, n, r * 1.6, look, 10)

	-- 6. the bodies it throws up flash gold
	Earth.struck(point, r, data.caster, el, 0.02)

	-- 7. tail: embers drifting off the seams, grit trickling off the pillar
	task.delay(0.2, function()
		if not pillar.Parent then
			return
		end
		local p = Kit.flip("EmberSpecks", {
			Color = Common.seq(el.Core, el.Secondary, el.Light),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 1,
			Lifetime = NumberRange.new(0.8, 1.6),
		})
		if not Kit.hasFlip("EmberSpecks") then
			p.FlipbookLayout = Enum.ParticleFlipbookLayout.None
			p.FlipbookMode = nil
		end
		local nE = budget:take("particles", 24)
		if nE > 0 and budget:take("emitters", 1) > 0 then
			Common.burst(pillar, nE, p)
		end
		local nG = budget:take("particles", 10)
		if nG > 0 then
			Common.burst(pillar, nG, {
				Texture = Common.Tex.Specs,
				Color = Common.seq(look.color:Lerp(Color3.new(0, 0, 0), 0.3)),
				LightEmission = 0,
				LightInfluence = 1,
				Size = Common.nseq({ { 0, 0.2 }, { 1, 0.15 } }),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -50, 0),
				Lifetime = NumberRange.new(0.6, 1),
			})
		end
	end)
	-- the last puff as it sinks back
	task.delay(HOLD, function()
		Earth.dustColumn(point, n, 1.8, { count = 6, spread = 60 })
		Earth.debris(point, n, 3, { look = look, size = { 0.4, 0.9 }, up = { 12, 22 }, speed = { 4, 10 }, rest = 0.6 })
		Common.sound("PillarWarn", point)
	end)

	Common.sound("PillarRise", point)
	Common.sound("SlamImpact", point)
	Common.shake(0.8, 0.3, point, 50)
end

return RockPillar
