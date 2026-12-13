-- Boulder Roll look (W-038, Earth + Orb, Source BothHands, Roll; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   both hands drawn back low: molten gold gathers in both palms, molten cracks creep out under the
--            feet and run forward to where the boulder will come up, stones lift and hang trembling, dust curls.
--   release  the ground splits in front of the caster: a gold star in the split, a glowing crack line, rocks and
--            a dust burst thrown up as a huge granite boulder (Blender "Boulder") heaves up out of the earth.
--   roll     it rolls along the ground at the right speed for its size, bumping, throwing clods that bounce and
--            settle, a rolling dust trail and grit; under it a glowing scrape (molten cracks cooling to ember)
--            is torn into the ground behind it, with hot sparks spitting from the contact; a rumble you feel.
--   impact   it smashes apart. Frame one: the world dims a moment (Kit.stage), a hard gold star, a molten flash
--            bursting out of its heart, a short floor light. Then big chunks (Blender "BoulderChunk1-3", two still
--            molten) fly out tumbling, bounce and settle; a ring of rock spikes and spike clusters bursts up
--            round it (the Launch); glowing crack lines race out to the blast Radius; a gouge with glowing cracks
--            along its roll; dust rolls out low; streak sparks; bodies in the blast flash gold. Tail: embers,
--            the spikes sink back.
-- The server's point travels flat at wand height (Roll = true); here the boulder is drawn resting on the ground.
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact) and Fx/Charge.luau (charge).

local Players = game:GetService("Players")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local BoulderRoll = {}

local WHITE = Color3.new(1, 1, 1)
local SIZE = 4.6 -- studs across
local R = SIZE / 2
local GRANITE = Color3.fromRGB(116, 110, 104)
local ROCK_LOOK = { color = GRANITE, material = Enum.Material.Granite }
local RISE = 0.22 -- seconds it takes to heave up out of the ground

-- ground under a point, ignoring effects and bodies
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
	return workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -16, 0), params)
end

-- ===== charge =====

function BoulderRoll.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local ground = Earth.groundCharge(data, windUp, { stones = 5, reach = 2.5 })
	-- a crack running forward to where the boulder will heave up
	local g = Earth.ground(root.Position, 8)
	if g then
		Earth.crackRun(g.position, root.CFrame.LookVector, 3.5, el, {
			time = windUp * 0.8,
			width = 0.2,
			cool = windUp + 0.8,
			life = windUp + 2,
		})
	end
	-- molten gold gathering in both palms
	local glows = {}
	for _, name in ipairs({ "RightHand", "LeftHand" }) do
		local hand = char:FindFirstChild(name)
		if hand and hand:IsA("BasePart") then
			local glow = Common.part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.3,
				CFrame = hand.CFrame,
				Color = el.Secondary,
				Transparency = 0.15,
			})
			local att = Instance.new("Attachment")
			att.Parent = glow
			local pull = Common.emitter(att, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
				Rate = 22 * lod,
				Color = Common.seq(el.Core, el.Secondary),
				Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
				Speed = NumberRange.new(-10, -7),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Lifetime = NumberRange.new(0.16),
				LockedToPart = true,
			})
			pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			table.insert(glows, { part = glow, hand = hand, pull = pull })
		end
	end
	local done = false
	Kit.every(function(_dt: number, t: number)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		for _, gl in ipairs(glows) do
			if gl.hand.Parent then
				gl.part.CFrame = gl.hand.CFrame * CFrame.new(0, -0.3, 0)
				gl.part.Size = Vector3.one * (0.3 + 0.5 * k)
				gl.part.Color = el.Secondary:Lerp(WHITE, k * 0.5)
			end
		end
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if ground then
			ground.stop(cancelled)
		end
		for _, gl in ipairs(glows) do
			gl.pull.Enabled = false
			gl.part:Destroy()
		end
	end
	return handle
end

-- ===== release: the ground splits and the boulder heaves up =====

function BoulderRoll.muzzle(origin: Vector3, dir: Vector3, el, data)
	local at = origin + Earth.flat(dir, Vector3.zAxis) * 2.5
	local hit = groundUnder(at, data and data.caster)
	local p = if hit then hit.Position else at - Vector3.new(0, 3, 0)
	local n = if hit then hit.Normal else Vector3.yAxis
	local budget = Kit.budget.new(p, Kit.isMine(data and data.caster, nil))
	local look = Ground.find(p + n, n, 4) or ROCK_LOOK
	Kit.starFlash(p + n * 0.8, el.Primary, 7, 2)
	Kit.floorLight(p, el.Light, 10, 1.6, 0.4, { budget = budget })
	local side = Earth.flat(dir, Vector3.zAxis):Cross(Vector3.yAxis)
	Earth.crackRun(p - side * SIZE * 0.7, side, SIZE * 1.4, el, { time = 0.08, width = 0.24, cool = 1.2, life = 3 })
	Earth.debris(p, n, 5, {
		look = look,
		size = { 0.5, 1.1 },
		speed = { 6, 14 },
		up = { 22, 36 },
		hot = 1,
		el = el,
		dust = true,
		budget = budget,
	})
	Earth.dustColumn(p, n, 2.2, { count = 6, spread = 50, budget = budget })
	Common.sound("PillarRise", p)
	Common.shake(0.35, 0.22, p, 40)
end

-- ===== the roll =====

function BoulderRoll.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Mesh.clone("Boulder", {
		Size = Vector3.one * SIZE,
		Color = GRANITE,
		Material = Enum.Material.Granite,
		CFrame = cf,
	}) or Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE,
		CFrame = cf,
		Color = GRANITE,
		Material = Enum.Material.Slate,
	})
	core.CastShadow = true
	-- the foot: an invisible part at the ground contact point (does not turn with the boulder)
	local foot = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = cf, Parent = core })
	foot.Name = "Foot"
	local back = Instance.new("Attachment")
	back.Parent = foot
	Common.emitter(
		back,
		Earth.dustProps({ -- the dust trail rolling up behind it
			Color = ColorSequence.new(Earth.DUST),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(50, 50),
			EmissionDirection = Enum.NormalId.Back,
			Drag = 2,
			Acceleration = Vector3.new(0, 1.5, 0),
			Lifetime = NumberRange.new(1, 1.5),
			Rate = 22 * math.max(lod, 0.5),
		})
	)
	Common.emitter(back, { -- grit and dirt kicked up behind
		Texture = Common.Tex.Specs,
		Color = Common.seq(Earth.SOIL, GRANITE),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -70, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
		Rate = 36 * lod,
	})
	Common.emitter(back, { -- hot sparks spitting from where it grinds the ground
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Rate = 20 * lod,
		Color = Common.seq(el.Core, el.Secondary, el.Light),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
		Speed = NumberRange.new(8, 16),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(40, 30),
		Drag = 2,
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.2, 0.4),
	})
	return core
end

-- Every frame: rest the boulder on the ground under the server's point, rolling it.
function BoulderRoll.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	entry.t = (entry.t or 0) + dt
	local flatDir = Earth.flat(dir, Vector3.zAxis)
	local last = entry.lastPos or pos
	local moved = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(last.X, 0, last.Z)).Magnitude
	entry.lastPos = pos
	entry.dist = (entry.dist or 0) + moved

	local hit = groundUnder(pos, entry.caster)
	local up = if hit then hit.Normal else Vector3.yAxis
	local contact = if hit then hit.Position else pos - Vector3.new(0, R, 0)
	-- small bumps as it rolls over the ground, and it heaves up out of the earth at the start
	local bump = math.abs(math.sin(entry.dist * 0.75)) * 0.18 + math.abs(math.sin(entry.dist * 1.9 + 1)) * 0.08
	local rise = math.clamp(entry.t / RISE, 0, 1)
	local sunk = (1 - rise) ^ 2 * SIZE * 0.95
	local targetY = contact.Y + R * 0.93 + bump - sunk
	entry.y = if entry.y and rise >= 1 then entry.y + (targetY - entry.y) * math.min(dt * 18, 1) else targetY
	local center = Vector3.new(pos.X, entry.y, pos.Z) + (up - Vector3.yAxis) * R
	entry.center = center

	-- rolling: turn about the axis across the travel direction, by distance / radius
	local axis = up:Cross(flatDir)
	entry.rot = entry.rot or CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
	if axis.Magnitude > 1e-3 and moved > 0 then
		entry.rot = CFrame.fromAxisAngle(axis.Unit, moved / R) * entry.rot
	end
	core.CFrame = CFrame.new(center) * entry.rot
	local foot = core:FindFirstChild("Foot") :: BasePart?
	if foot then
		foot.CFrame = CFrame.lookAt(contact + up * 0.3, contact + up * 0.3 + flatDir)
	end

	-- a glowing scrape torn into the ground behind it, clods that bounce and settle, a rumble you feel
	if hit and rise >= 1 then
		entry.nextMark = (entry.nextMark or 0) - moved
		if entry.nextMark <= 0 then
			entry.nextMark = 2.6
			Earth.crackRun(contact - flatDir * 1.3, -flatDir, 2.8, entry.el, {
				time = 0.05,
				width = 0.22,
				cool = 0.9,
				life = 2.2,
				twigs = 0.2,
			})
		end
		entry.nextStones = (entry.nextStones or 1.5) - moved
		if entry.nextStones <= 0 then
			entry.nextStones = 3.5 + math.random() * 2
			local look = Ground.find(contact + up, up, 4) or ROCK_LOOK
			Earth.debris(contact + up * 0.4, up, 1, {
				look = look,
				dir = -flatDir,
				size = { 0.4, 0.8 },
				speed = { 6, 12 },
				up = { 14, 22 },
				rest = 0.7,
			})
		end
	end
	entry.nextShake = (entry.nextShake or 0) - dt
	if entry.nextShake <= 0 then
		entry.nextShake = 0.2
		Common.shake(0.18, 0.22, center, 30)
	end
	entry.nextRumble = (entry.nextRumble or 0) - dt
	if entry.nextRumble <= 0 then
		entry.nextRumble = 1.4
		Common.sound("PillarRise", core)
	end
end

function BoulderRoll.stop(entry, _data)
	local core = entry.core
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("ParticleEmitter") then
			c.Enabled = false
		elseif c:IsA("Sound") then
			Common.tween(c, 0.3, { Volume = 0 })
		end
	end
	core.Transparency = 1
	Common.cleanup(core, 2)
end

-- ===== impact: it smashes apart =====

-- a rock spike (or the Blender spike cluster) bursting out of the ground, leaning out, and sinking back
local function spike(look, out: Vector3, scale: number, delay: number, life: number, cluster: boolean)
	local name = if cluster and Mesh.has("SpikeCluster") then "SpikeCluster" else "RockSpike"
	local mat, col = Earth.rockLook(look)
	local p = Mesh.clone(name, { Material = mat, Color = col:Lerp(Color3.new(), math.random() * 0.15) })
	if not p then
		return
	end
	if name == "RockSpike" then
		p.Size = Vector3.new(0.9 + math.random() * 0.7, 3.5 + math.random() * 3, 1.1 + math.random() * 0.6) * scale
	else
		p.Size *= scale
	end
	p.CastShadow = true
	local n: Vector3 = look.normal
	local upDir = (n + out * (0.25 + math.random() * 0.35)).Unit
	local standing = Mesh.up(look.position - n * 0.3 + upDir * p.Size.Y * 0.42, upDir, math.random() * 6.28)
	local sunk = standing - upDir * p.Size.Y
	p.CFrame = sunk
	task.delay(delay, function()
		Common.tween(p, 0.08, { CFrame = standing }, Enum.EasingStyle.Back)
	end)
	task.delay(delay + life, function()
		if p.Parent then
			Common.tween(p, 0.55, { CFrame = sunk }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Common.cleanup(p, delay + life + 0.6)
end

function BoulderRoll.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local r: number = spell.Explode.Radius
	local center: Vector3 = if entry and entry.center then entry.center else data.point
	local hit = groundUnder(center, entry and entry.caster)
	local gp = if hit then hit.Position else center - Vector3.new(0, R, 0)
	local gn = if hit then hit.Normal else Vector3.yAxis
	local look = Ground.find(gp + gn, gn, 4) or ROCK_LOOK
	local travel = if entry and entry.dir then Earth.flat(entry.dir, Vector3.zAxis) else Vector3.zAxis
	local budget = Kit.budget.new(gp, Kit.isMine(data.caster, data.victim))

	-- 1. frame one: the world dims, a hard star, the molten heart bursting out, a floor light
	Kit.stage({ from = center, hold = 0.15 })
	Kit.starFlash(center, el.Primary, 16, 3)
	Mesh.energy("Blob", {
		cf = CFrame.new(center) * Mesh.randomTurn(),
		scale = R * 0.7,
		grow = 2.4,
		time = 0.22,
		hold = 0.15,
	}, el)
	Common.disc(gp + gn * 0.08, gn, el.Core, 3, r * 0.8, 0.08, 0.12)
	Kit.floorLight(gp, el.Light, 15, 2.4, 0.6, { budget = budget })

	-- 2. the boulder smashes apart: big chunks fly out tumbling (two still molten), bounce and settle
	Earth.debris(center, gn, 8, {
		look = ROCK_LOOK,
		chunks = true,
		size = { SIZE * 0.3, SIZE * 0.48 },
		dir = travel,
		speed = { 12, 24 },
		up = { 20, 36 },
		hot = 2,
		el = el,
		dust = true,
		rest = 1.4,
		budget = budget,
	})
	task.delay(0.06, function()
		Earth.debris(gp, gn, 6, {
			look = look,
			size = { 0.5, 1.1 },
			speed = { 10, 22 },
			up = { 24, 40 },
			hot = 1,
			el = el,
			budget = budget,
		})
	end)
	local _, mid = Common.anchor(CFrame.lookAt(center, center + gn), 4)
	task.delay(0.035, function()
		Kit.sparks(mid, 40, {
			el = el,
			dir = gn,
			spread = 75,
			speed = { 50, 100 },
			life = { 0.2, 0.45 },
			gravity = 70,
			drag = 3,
			budget = budget,
		})
	end)

	-- 3. rock spikes and clusters burst up in a ring round it (it launches whoever is there)
	local nSpikes = if budget.lod >= 1 then 8 else 5
	for i = 1, nSpikes do
		local a = (i / nSpikes) * math.pi * 2 + math.random() * 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local g = Ground.find(gp + out * r * (0.35 + math.random() * 0.3) + gn, gn, 5) or look
		spike(g, out, 1, 0.03 + (i % 3) * 0.03, 1.6 + math.random() * 0.4, i % 4 == 0)
	end

	-- 4. glowing cracks racing out to the blast radius, a gouge along its roll, a thin shock ring, dust rolling out
	Earth.cracksOut(
		gp,
		r,
		if budget.lod >= 1 then 8 else 5,
		el,
		0.22,
		{ width = 0.24, cool = 1.6, life = 3.2, start = R }
	)
	Kit.groundMark("gouge", gp + travel * 1.5, gn, 8, {
		el = el,
		dark = Earth.ASH,
		dir = travel,
		coolTime = 2,
		budget = budget,
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(gp + gn * 0.12, gn),
		scale = Vector3.new(1.4, 4, 1.4),
		grow = Vector3.new(r / 1.4, 0.15, r / 1.4),
		time = 0.28,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Earth.dustRoll(gp, gn, r * 1.3, { jets = 12, budget = budget, life = 1.6 })
	Earth.dustColumn(gp, gn, 2.6, { count = 8, spread = 45, budget = budget })

	-- 5. bodies in the blast flash gold
	Earth.struck(gp, r, data.caster, el, 0.15)

	-- 6. tail: embers drifting up
	task.delay(0.2, function()
		local e = Kit.flip("EmberSpecks", {
			Color = Common.seq(el.Core, el.Secondary, el.Light),
			Size = Common.nseq({ { 0, 0.24 }, { 1, 0 } }),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(4, 10),
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.8, 1.6),
		})
		if not Kit.hasFlip("EmberSpecks") then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		end
		Kit.flipBurst(mid, "EmberSpecks", 16, e, { budget = budget })
	end)

	Common.sound("OrbImpact", center)
	Common.sound("SlamImpact", center)
	Common.shake(1, 0.4, center, 70)
end

return BoulderRoll
