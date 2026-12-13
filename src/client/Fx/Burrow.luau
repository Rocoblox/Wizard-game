-- Burrow look (W-038, Earth + Dash, Source Feet; twist: "you go underground and pop up under the aimed spot,
-- launching anyone there"; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   a crouch: molten cracks creep out under the feet, stones lift and tremble, dust curls, a warm floor
--            glow (Earth.groundCharge).
--   down     the ground bursts open under the caster: a gold star in the hole, a crater rim, glowing crack lines
--            racing out, real rocks flung up that bounce and settle, a dust column; the caster vanishes into it.
--            A mound of churning earth (Blender "DirtMound") races along under the ground to the exit spot over
--            `time` s, tearing a glowing molten seam into the surface behind it (cooling gold -> ember), flinging
--            clods that bounce and settle, dust boiling off it, a rumble for anyone near.
--   up       the ground erupts at the exit. Frame one: a hard gold star, a white ground flash, a short floor light.
--            A ring of stone spikes and spike clusters (Blender "SpikeCluster") thrusts up round the radius leaning
--            out; the caster bursts out of a fountain of dirt and rocks; glowing cracks race out to the radius; a
--            thin shock ring; dust rolls out along the ground; chunks fly (some molten), bounce and settle; a
--            crater with a gouge of glowing cracks stays; the launched bodies flash gold. Strong short shake.
--   tail     the spikes sink back in a puff of dust, embers drift off the cracks.
-- The caster is hidden on every screen with LocalTransparencyModifier (client only), restored at BurrowUp or
-- after time + 1 s if that never arrives.
-- Interface: Fx/Dash.luau (cast, burrowDown, burrowUp) and Fx/Charge.luau (charge).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Burrow = {}

local ROCK = { color = Earth.ROCK, material = Enum.Material.Slate }
local MOUND = Vector3.new(4.4, 1.9, 6.2) -- studs (wide, high, long)
local SPIKES = { "StoneSpikeA", "StoneSpikeB", "StoneSpikeC", "RockSpike" }

local hidden: { [Instance]: number } = {} -- caster -> token, so an old safety timer doesn't unhide a new burrow

local function setHidden(char: Instance, on: boolean)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

local function groundUnder(pos: Vector3, caster: Instance?): RaycastResult?
	local ignore: { Instance } = { Common.Folder }
	if caster then
		table.insert(ignore, caster)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), params)
end

-- One stone spike (or a spike cluster) thrusting up out of the ground at `pos`, leaning `lean` (a unit vector,
-- mostly up), `h` studs tall: rises fast, stays, sinks back with a puff of dust.
local function spike(pos: Vector3, lean: Vector3, h: number, look, stay: number, cluster: boolean?)
	local name = if cluster and Mesh.has("SpikeCluster") then "SpikeCluster" else SPIKES[math.random(1, #SPIKES)]
	local mat, color = Earth.rockLook(look)
	local p = Mesh.clone(name, { Color = color, Material = mat })
	if not p then
		p = Common.part({ Size = Vector3.new(h * 0.35, h, h * 0.35), Color = color, Material = mat })
	end
	local base = p.Size
	local k = h / base.Y
	p.Size = base * k * Vector3.new(math.random(85, 115) / 100, 1, math.random(85, 115) / 100)
	p.CastShadow = true
	local frame = if name == "SpikeCluster"
		then Mesh.up(pos, lean, math.random() * 6.3)
		else Mesh.along(pos, lean, math.random() * 6.3)
	local up = frame * CFrame.new(0, p.Size.Y * 0.42, 0) -- a little sunk in, base buried
	local down = frame * CFrame.new(0, -p.Size.Y * 0.6, 0)
	p.CFrame = down
	Common.tween(p, 0.08, { CFrame = up }, Enum.EasingStyle.Back)
	task.delay(0.1 + stay, function()
		if p.Parent then
			Common.tween(p, 0.5, { CFrame = down }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Kit.flipBurst(
				pos + Vector3.new(0, 0.4, 0),
				"DustBurst",
				1,
				Earth.dustProps({
					Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
					Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					Lifetime = NumberRange.new(0.8, 1.2),
				})
			)
		end
	end)
	Common.cleanup(p, 0.1 + stay + 0.6)
end

function Burrow.charge(data, windUp: number)
	return Earth.groundCharge(data, windUp, { stones = 6, reach = 3 })
end

-- The caster's own predicted cast (DashCast): a scrape of dust at the feet while the server confirms.
function Burrow.cast(data)
	local char = data.caster :: Model
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local hit = groundUnder(root.Position, char)
	if not hit then
		return
	end
	Kit.flipBurst(
		hit.Position + hit.Normal * 0.3,
		"DustBurst",
		3,
		Earth.dustProps({
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(70, 70),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
end

function Burrow.burrowDown(data)
	local char = data.caster :: Model
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local to: Vector3 = data.to
	local time: number = data.time or 0.7
	local hit = groundUnder(from, char)
	local p0 = if hit then hit.Position else from - Vector3.new(0, 3, 0)
	local n0 = if hit then hit.Normal else Vector3.yAxis
	local look = Ground.find(p0 + n0, n0, 4) or ROCK
	local budget = Kit.budget.new(p0, Kit.isMine(char))

	-- the ground bursts open and swallows the caster
	Kit.starFlash(p0 + n0 * 0.6, el.Primary, 8, 2)
	Kit.floorLight(p0, el.Light, 10, 1.8, 0.45, { budget = budget })
	Mesh.rock("Crater", {
		cf = Mesh.up(p0 + n0 * 0.05, n0),
		scale = Vector3.new(1.6, 1.2, 1.6),
		time = time + 2.5,
		hold = 0.85,
	}, look)
	Earth.cracksOut(
		p0,
		4.5,
		if budget.lod >= 1 then 5 else 3,
		el,
		0.12,
		{ width = 0.2, cool = 1.2, life = 2.6, start = 1 }
	)
	Earth.debris(p0, n0, 6, {
		look = look,
		size = { 0.5, 1.1 },
		speed = { 6, 14 },
		up = { 24, 40 },
		hot = 1,
		el = el,
		dust = true,
		budget = budget,
	})
	Earth.dustColumn(p0, n0, 2.2, { count = 8, spread = 40, budget = budget })
	Common.sound("PillarRise", p0)
	Common.shake(0.4, 0.2, p0, 40)
	if char then
		local token = (hidden[char] or 0) + 1
		hidden[char] = token
		task.delay(0.08, function() -- gone under the dust
			if hidden[char] == token then
				setHidden(char, true)
			end
		end)
		task.delay(time + 1, function() -- safety if BurrowUp never comes
			if hidden[char] == token then
				hidden[char] = nil
				setHidden(char, false)
			end
		end)
	end

	-- the mound racing along under the ground
	local flatDir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local dist = flatDir.Magnitude
	flatDir = if dist > 0.1 then flatDir.Unit else Vector3.zAxis
	local mound =
		Mesh.clone("DirtMound", { Color = Earth.SOIL:Lerp(look.color, 0.35), Material = Enum.Material.Ground })
	if not mound then
		mound = Common.part({ Shape = Enum.PartType.Ball, Color = Earth.SOIL, Material = Enum.Material.Ground })
	end
	mound.Size = MOUND
	mound.CastShadow = true
	local foot = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, Parent = mound })
	local fa = Instance.new("Attachment")
	fa.Parent = foot
	Common.emitter(
		fa,
		Earth.dustProps({ -- dust boiling off it
			Size = Common.nseq({ { 0, 1.8 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(70, 70),
			EmissionDirection = Enum.NormalId.Top,
			Drag = 2,
			Acceleration = Vector3.new(0, 1.5, 0),
			Lifetime = NumberRange.new(0.8, 1.3),
			Rate = 26 * math.max(budget.lod, 0.5),
		})
	)
	Common.emitter(fa, { -- dirt and grit thrown up off its back
		Texture = Common.Tex.Specs,
		Color = Common.seq(Earth.SOIL, look.color),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.4 }, { 1, 0.25 } }),
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -70, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
		Rate = 45 * budget.lod,
	})
	Common.sound("PillarRise", mound)

	local t0 = os.clock()
	local nextMark, nextClod, nextShake = 0.8, 0.5, 0
	local lastAlong = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local k = math.clamp((os.clock() - t0) / time, 0, 1)
		local along = dist * (k * k * (3 - 2 * k)) -- eases in and out
		local moved = along - lastAlong
		lastAlong = along
		local flatPos = Vector3.new(from.X, 0, from.Z) + flatDir * along
		local g = groundUnder(Vector3.new(flatPos.X, from.Y + 2, flatPos.Z), char)
		local gp = if g then g.Position else Vector3.new(flatPos.X, p0.Y, flatPos.Z)
		local gn = if g then g.Normal else Vector3.yAxis
		-- pushes up out of the ground at the start, sinks back in at the end, churning as it goes
		local rise = math.min(k / 0.15, 1, (1 - k) / 0.15 + 0.25)
		local churn = math.sin(os.clock() * 31) * 0.12 + math.sin(os.clock() * 17 + 1) * 0.1
		local yUp = MOUND.Y * (-0.5 + 0.85 * rise) + churn
		local right = gn:Cross(flatDir)
		right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
		local fwd = right:Cross(gn).Unit
		mound.CFrame = CFrame.fromMatrix(gp + gn * yUp, right, gn, -fwd)
			* CFrame.Angles(churn * 0.25, 0, math.sin(os.clock() * 23) * 0.06)
		foot.CFrame = CFrame.lookAt(gp + gn * 0.4, gp + gn * 2)
		-- a molten seam torn open behind it, clods flung up that bounce and settle, a rumble you feel near it
		nextMark -= moved
		if nextMark <= 0 and g then
			nextMark = 2.8
			Earth.crackRun(
				gp - flatDir * 1.5,
				-flatDir,
				3,
				el,
				{ time = 0.06, width = 0.22, cool = 1, life = 2.4, twigs = 0.3 }
			)
		end
		nextClod -= moved
		if nextClod <= 0 and g then
			nextClod = 3 + math.random() * 1.5
			local glook = Ground.find(gp + gn, gn, 4) or look
			Earth.debris(gp + gn * 0.8, gn, 2, {
				look = glook,
				dir = -flatDir,
				size = { 0.4, 0.8 },
				speed = { 4, 9 },
				up = { 14, 22 },
				rest = 0.6,
			})
		end
		nextShake -= dt
		if nextShake <= 0 then
			nextShake = 0.15
			Common.shake(0.18, 0.15, gp, 26)
		end
		if k >= 1 then
			conn:Disconnect()
			mound:Destroy()
		end
	end)
	task.delay(time + 1.5, function() -- safety
		if conn.Connected then
			conn:Disconnect()
		end
		if mound.Parent then
			mound:Destroy()
		end
	end)
end

function Burrow.burrowUp(data)
	local char = data.caster :: Model
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local radius: number = data.radius or 6
	local hit = groundUnder(point, char)
	local p = if hit then hit.Position else point
	local n = if hit then hit.Normal else Vector3.yAxis
	local look = Ground.find(p + n, n, 4) or ROCK
	local budget = Kit.budget.new(p, Kit.isMine(char))

	if char then
		hidden[char] = nil
		setHidden(char, false)
	end

	-- 1. frame one: hard star, white ground flash, floor light
	Kit.starFlash(p + n * 1.5, el.Primary, 14, 3)
	Common.disc(p + n * 0.08, n, el.Core, 2, radius * 1.1, 0.08, 0.1)
	Kit.floorLight(p, el.Light, 14, 2.4, 0.6, { budget = budget })

	-- 2. a ring of stone spikes and clusters thrusting up round the exit, leaning outward
	local count = if budget.lod >= 1 then 9 else 6
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = p + out * radius * (0.55 + math.random() * 0.4)
		local g = groundUnder(at + Vector3.new(0, 2, 0), char)
		local gp = if g then g.Position else at
		spike(
			gp,
			(n + out * (0.45 + math.random() * 0.3)).Unit,
			3.2 + math.random() * 2.6,
			look,
			0.9 + math.random() * 0.5,
			i % 3 == 0
		)
	end

	-- 3. the fountain of dirt and rocks the caster bursts out of (+35 ms sparks, +60 ms rocks)
	local _, att = Common.anchor(CFrame.lookAt(p + n * 0.3, p + n * 2), 3)
	local nSoil = budget:take("particles", 50)
	if nSoil > 0 then
		Common.burst(att, nSoil, { -- a spray of soil
			Texture = Common.Tex.Specs,
			Color = Common.seq(Earth.SOIL, look.color),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 0.35 } }),
			Speed = NumberRange.new(22, 40),
			SpreadAngle = Vector2.new(22, 22),
			EmissionDirection = Enum.NormalId.Front,
			Acceleration = Vector3.new(0, -80, 0),
			Lifetime = NumberRange.new(0.7, 1.1),
		})
	end
	Earth.dustColumn(p, n, 2.8, { count = 10, spread = 22, budget = budget })
	task.delay(0.035, function()
		Kit.sparks(
			att,
			28,
			{ el = el, dir = n, spread = 40, speed = { 45, 95 }, life = { 0.2, 0.4 }, gravity = 80, budget = budget }
		)
	end)
	task.delay(0.06, function()
		Earth.debris(p, n, 9, {
			look = look,
			size = { 0.6, 1.4 },
			speed = { 8, 20 },
			up = { 30, 50 },
			hot = 2,
			el = el,
			dust = true,
			budget = budget,
		})
	end)

	-- 4. the ground: glowing cracks racing out, a thin shock ring, dust rolling out, a crater with a gouge
	Earth.cracksOut(
		p,
		radius * 1.3,
		if budget.lod >= 1 then 7 else 4,
		el,
		0.2,
		{ width = 0.24, cool = 1.6, life = 3, start = 1.5 }
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(p + n * 0.12, n),
		scale = Vector3.new(1.2, 4, 1.2),
		grow = Vector3.new(radius * 1.2, 0.15, radius * 1.2),
		time = 0.28,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Earth.dustRoll(p, n, radius * 1.6, { jets = 12, budget = budget })
	Kit.groundMark("gouge", p, n, radius, { el = el, dark = Earth.ASH, coolTime = 2, budget = budget })
	Mesh.rock("Crater", {
		cf = Mesh.up(p + n * 0.05, n),
		scale = Vector3.new(radius * 0.4, 1.6, radius * 0.4),
		time = 3.2,
		hold = 0.85,
	}, look)
	Ground.rubble(p, n, radius * 0.8, look, if budget.lod >= 1 then 10 else 5)

	-- 5. the launched bodies flash gold
	Earth.struck(p, radius, char, el, 0.05)

	-- 6. tail: embers off the cracks
	task.delay(0.25, function()
		local e = Kit.flip("EmberSpecks", {
			Color = Common.seq(el.Core, el.Secondary, el.Light),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(3, 8),
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.8, 1.4),
		})
		if not Kit.hasFlip("EmberSpecks") then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		end
		Kit.flipBurst(att, "EmberSpecks", 14, e, { budget = budget })
	end)

	Common.sound("SlamImpact", p)
	Common.sound("PillarRise", p)
	Common.shake(1, 0.35, p, 60)
end

return Burrow
