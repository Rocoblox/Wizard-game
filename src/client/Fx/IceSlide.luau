-- Ice Slide look (Frost + Dash, Source Feet; VFX overhaul phase C, frost reel look:
-- Docs/VfxReference/frost_breakdown.md, the "ice wave": spikes erupting behind a fast head, leaning the way it
-- travels, bigger toward the end, retracting in the order they appeared). No wand: the caster drops low and skates
-- forward on ice that freezes under the feet (CastPose "IceSlide").
--
-- In plain words, phase by phase:
--   kick-off  a flat white flash and a star at the feet, a razor ring on the ground, a short floor light; solid
--             crystals burst up behind the heels (white, cooling to cyan) with lavender streaks thrown back and a
--             puff of frost mist.
--   slide     a thin white-to-lavender streak low at the feet, ice spray and chips off the heel; behind the feet
--             crystal spikes erupt on both sides every few studs, leaning forward, bigger toward the end, each
--             popping in under a puff of mist. Bodies it passes flash frost blue.
--   stop      a skid of lavender streaks and chips thrown forward, a cloud of frost, a ring of crystals round the
--             feet. ~1 s after each spike appeared, the spikes glow white and pop in the order they appeared
--             (the tail chasing the head), then the ring.
--   trail     (DashTrail, the slippery strip the server makes) the ice sheet freezes piece by piece from the start
--             forward, each piece white for 2 frames, then frosted ice with a frost glow, small crystals cracking
--             up along both rims; cold mist hangs low over it and glints catch the light. At the end cracks run
--             across it, the rim crystals glow and pop in order, and the sheet pieces flash and vanish one by one
--             under mist.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local IceSlide = {}

local WHITE, ICE, EDGE, LAVENDER = Frost.WHITE, Frost.ICE, Frost.EDGE, Frost.LAVENDER
local SPIKE_EVERY = 0.035 -- seconds between spike pairs during the slide
local SPIKE_LIFE = 1.0 -- seconds each spike stands before it pops (same for all: they die in spawn order)

local function feetOf(root: BasePart, char: Model): (Vector3, Vector3)
	local p, n = Frost.groundUnder(root.Position, char, 7)
	return p, n
end

-- The charge at the feet (Fx/Charge.luau OWN): frost veins spreading under the feet, cold motes rising off the
-- ground round them, a low breath of mist. Returns { stop(cancelled) }.
function IceSlide.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local feet, n = feetOf(root, char)
	local plate =
		Common.part({ Size = Vector3.new(1.5, 0.05, 1.5), CFrame = Mesh.up(feet + n * 0.05, n), Transparency = 1 })
	local veins = Instance.new("Decal")
	veins.Face = Enum.NormalId.Top
	veins.Texture = Common.Tex.CrackAGlow or Common.Tex.CrackA or ""
	veins.Color3 = EDGE
	veins.Transparency = 0.35
	veins.Parent = plate
	Common.tween(plate, windUp, { Size = Vector3.new(5, 0.05, 5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Common.cleanup(plate, windUp + 2)
	local motes = Common.emitter(
		plate,
		Frost.glitterProps({
			Shape = Enum.ParticleEmitterShape.Box,
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.zero,
			EmissionDirection = Enum.NormalId.Top,
			Rate = 24,
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	local done = false
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		motes.Enabled = false
		Common.tween(veins, if cancelled then 0.3 else 1.2, { Transparency = 1 }, Enum.EasingStyle.Sine)
		if cancelled then
			Frost.puff(feet + n * 0.5, 2, 0.8, nil)
		end
	end
	return handle
end

function IceSlide.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
	local dashTime: number = spell.DashTime
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)

	-- 1. kick-off at the feet
	local feet, normal = feetOf(root, char)
	Frost.groundFlash(feet, normal, 4.5)
	Kit.starFlash(feet + normal * 1.2, el.Primary, 5, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + normal * 0.1, normal),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(3.2, 0.3, 3.2),
		time = 0.25,
		hold = 0,
		color = WHITE,
		colorTo = ICE,
		alpha = { 0, 1 },
	})
	Kit.floorLight(feet, el.Light, 10, 1.8, 0.4, { budget = budget })
	local burst: { Frost.Crystal } = {}
	for i = 1, 3 do
		local side = flat:Cross(normal) * ((i - 2) * 0.8)
		local d = (-flat * 0.7 + normal + side * 0.4).Unit
		local c = Frost.crystal(
			if i == 2 then "CrystalArm" else "CrystalShardC",
			Mesh.along(feet - flat * 0.8 + side - normal * 0.2, d, math.random() * 6),
			if i == 2 then 2.4 else 1.6,
			if i == 2 then 1 else 1.8
		)
		if c then
			Frost.afterFrames(1, function()
				Frost.grow(c)
			end)
			table.insert(burst, c)
		end
	end
	Frost.streaks(
		feet + normal * 0.5,
		14,
		{ dir = (-flat + normal * 0.4).Unit, spread = 30, speed = { 30, 60 }, budget = budget }
	)
	Frost.puff(feet + normal * 0.6, 3, 1.2, budget, { Speed = NumberRange.new(3, 7) })
	Common.sound("DashCast", root)
	Common.sound("ShardCast", root)

	-- 2. the slide: a streak at the feet, spray off the heel
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -2.4, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -2.9, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.25
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.4, EDGE),
		ColorSequenceKeypoint.new(1, LAVENDER),
	})
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Parent = root
	local heel = Instance.new("Attachment")
	heel.CFrame = CFrame.new(0, -2.6, 0.8) * CFrame.Angles(math.rad(25), 0, 0) -- low behind, angled up and back
	heel.Parent = root
	local spray = Common.emitter(heel, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Color = Common.seq(WHITE, LAVENDER),
		LightEmission = 1,
		Rate = math.floor(110 * budget.lod + 0.5),
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.02 } }),
		Speed = NumberRange.new(10, 20),
		Drag = 3,
		Acceleration = Vector3.new(0, -28, 0),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(35, 25),
		Lifetime = NumberRange.new(0.2, 0.4),
	})
	local chips = Common.emitter(heel, {
		Texture = Common.Tex.Shard,
		Color = Common.seq(EDGE, ICE),
		LightEmission = 0.6,
		Rate = math.floor(40 * budget.lod + 0.5),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0.1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Speed = NumberRange.new(8, 16),
		Drag = 2,
		Acceleration = Vector3.new(0, -30, 0),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(40, 30),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	local mist = Common.emitter(
		heel,
		Frost.mist({
			Rate = math.floor(26 * budget.lod + 0.5),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Back,
			Lifetime = NumberRange.new(0.8, 1.2),
		})
	)

	-- spikes erupting behind the feet, both sides, leaning forward, bigger toward the end
	local spikes: { Frost.Crystal } = {}
	local hitBodies: { [Model]: boolean } = {}
	local reach = (spell.HitRadius or 4) + 0.5
	local nextSpike = 0.02
	local t0 = os.clock()
	Frost.everyFrame(function(dt, t)
		if not root.Parent then
			return false
		end
		nextSpike -= dt
		if nextSpike <= 0 and t < dashTime then
			nextSpike = SPIKE_EVERY
			local p, n = feetOf(root, char)
			local k = math.clamp(t / dashTime, 0, 1)
			for _, s in ipairs({ -1, 1 }) do
				local side = flat:Cross(n).Unit * s
				local d = (flat * 0.8 + n + side * 0.35).Unit
				local c = Frost.crystal(
					if math.random() < 0.3 then "CrystalSpireB" else "CrystalShardC",
					Mesh.along(p - flat * 1.2 + side * (1 + math.random() * 0.5) - n * 0.15, d, math.random() * 6),
					0.9 + 1.3 * k + math.random() * 0.3,
					if math.random() < 0.3 then 0.6 else 1.8
				)
				if c then
					Frost.grow(c)
					table.insert(spikes, c)
				end
			end
			Frost.puff(p + n * 0.3 - flat, 1, 0.8, budget)
		end
		-- bodies it passes flash frost blue (the server decides the real hits)
		for _, body in ipairs(Targets.all()) do
			if body ~= char and not hitBodies[body] then
				local br = Targets.root(body)
				if br and (br.Position - root.Position).Magnitude <= reach then
					hitBodies[body] = true
					Kit.hitOverlay(body, el.Primary)
				end
			end
		end
		if t >= dashTime then
			spray.Enabled = false
			chips.Enabled = false
			mist.Enabled = false
			trail.Enabled = false
			task.delay(1.5, function()
				for _, o in ipairs({ a0, a1, trail, heel }) do
					o:Destroy()
				end
			end)
			-- 3. the stop: a skid thrown forward, a cloud of frost, a ring of crystals round the feet
			local sp, sn = feetOf(root, char)
			Frost.streaks(
				sp + sn * 0.5,
				18,
				{ dir = (flat + sn * 0.3).Unit, spread = 40, speed = { 30, 60 }, budget = budget }
			)
			local _, att = Common.anchor(CFrame.lookAt(sp + sn * 0.5, sp + sn * 0.8 + flat), 2)
			Frost.chips(
				att,
				budget:take("particles", 14),
				{ SpreadAngle = Vector2.new(60, 30), Speed = NumberRange.new(10, 20) }
			)
			Frost.puff(sp + sn * 0.8, 4, 1.6, budget, { Speed = NumberRange.new(3, 7) })
			local ring: { Frost.Crystal } = {}
			for i = 1, 5 do
				local a = (i / 5) * math.pi * 2 + math.random() * 0.4
				local o = Frost.outDir(sn, a)
				local c = Frost.crystal(
					"CrystalShardC",
					Mesh.along(sp + o * (1.4 + math.random() * 0.5) - sn * 0.15, (o * 0.7 + sn).Unit, math.random() * 6),
					1.2 + math.random() * 0.6,
					1.8
				)
				if c then
					Frost.grow(c)
					table.insert(ring, c)
				end
			end
			-- the spikes pop in the order they appeared, ~SPIKE_LIFE after each one; then the ring
			local spentAt = os.clock() - t0
			task.delay(math.max(SPIKE_LIFE - spentAt, 0.1), function()
				local left = Frost.popInOrder(spikes, SPIKE_EVERY / 2, el, Kit.budget.new(sp, mine), 0.1)
				task.delay(left * 0.6, function()
					local all = table.clone(burst)
					for _, c in ipairs(ring) do
						table.insert(all, c)
					end
					Frost.popInOrder(all, 0.04, el, Kit.budget.new(sp, mine))
				end)
			end)
			return false
		end
		return true
	end)
end

-- The ice strip: data = {caster, spell, seq, from, to, time, width, grip}.
function IceSlide.trail(data)
	local el = Common.element(data.spell)
	local from: Vector3, to: Vector3 = data.from, data.to
	local life: number = data.time or 4
	local width: number = data.width or 5
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local len = flat.Magnitude
	if len < 1 then
		return
	end
	local dir = flat.Unit
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new((from + to) / 2, mine)

	-- the sheet: IceSheet meshes laid end to end, frosted ice (no Glass: it hides particles behind it); each
	-- piece freezes a moment after the one before (white for 2 frames, then ice), crystals cracking up on its rims
	local segLen = 5.5
	local segs = math.max(1, math.ceil(len / segLen))
	local sheets: { BasePart } = {}
	local rims: { Frost.Crystal } = {}
	local spots = {}
	for i = 1, segs do
		local at = from:Lerp(to, (i - 0.5) / segs)
		local g = Ground.find(at, Vector3.yAxis, 6)
		local pos = if g then g.position else at
		local up = if g then g.normal else Vector3.yAxis
		local fwd = (dir - up * dir:Dot(up)).Unit
		local cf = CFrame.fromMatrix(pos + up * 0.1, fwd:Cross(up), up)
			* CFrame.Angles(0, if i % 2 == 0 then math.pi else 0, 0)
		local size = Vector3.new(width * 1.05, 0.45, len / segs + 0.8)
		table.insert(spots, { pos = pos, up = up })
		task.delay((i - 1) * 0.03, function()
			local p = Mesh.clone("IceSheet", {
				Material = Enum.Material.Neon,
				Color = WHITE,
				Size = size,
				CFrame = cf,
			}) or Common.part({
				Size = Vector3.new(size.X, 0.1, size.Z),
				CFrame = cf,
				Color = WHITE,
				Material = Enum.Material.Neon,
			})
			table.insert(sheets, p)
			Frost.afterFrames(2, function()
				p.Material = Enum.Material.Ice
				p.Color = ICE:Lerp(EDGE, 0.4)
				p.Transparency = 0.2
			end)
			local glow = Instance.new("Decal")
			glow.Face = Enum.NormalId.Top
			glow.Texture = Common.Tex.CrackAGlow or Common.Tex.CrackA or ""
			glow.Color3 = EDGE
			glow.Transparency = 0.45
			glow.Parent = p
			-- small crystals along both rims
			for _, s in ipairs({ -1, 1 }) do
				for j = 1, 2 do
					if math.random() < 0.75 then
						local side = fwd:Cross(up).Unit * s
						local along = fwd * ((j - 1.5) * size.Z * 0.5 + (math.random() - 0.5))
						local base = pos + side * width * (0.45 + math.random() * 0.08) + along - up * 0.1
						local c = Frost.crystal(
							"CrystalShardC",
							Mesh.along(base, (up + side * 0.6 + fwd * 0.3).Unit, math.random() * 6),
							0.6 + math.random() * 0.6,
							1.8
						)
						if c then
							Frost.grow(c)
							table.insert(rims, c)
						end
					end
				end
			end
			Frost.puff(pos + up * 0.4, 1, 1.2, budget, { Lifetime = NumberRange.new(0.8, 1.2) })
		end)
	end

	-- cold mist lying on the ice, glints catching the light
	local mid = (from + to) / 2
	local bed = Common.part({
		Size = Vector3.new(width * 0.9, 0.3, len),
		CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.4, 0), mid + Vector3.new(0, 0.4, 0) + dir),
		Transparency = 1,
	})
	Common.cleanup(bed, life + 2.5)
	local mist = Common.emitter(
		bed,
		Frost.mist({
			Shape = Enum.ParticleEmitterShape.Box,
			LightEmission = 0.25,
			LightInfluence = 0.4,
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, 0.15, 0),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(1.4, 2.2),
			Rate = len * 0.5 * budget.lod,
		})
	)
	local glints = Common.emitter(
		bed,
		Frost.glitterProps({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = len * 0.7 * budget.lod,
			Speed = NumberRange.new(0),
			Size = Common.nseq({ { 0, 0 }, { 0.4, 0.55 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.35, 0.6),
		})
	)
	Common.sound("ShardCast", mid)

	-- the end: cracks run across it, the rim crystals glow and pop in order, the sheet pieces flash and vanish
	task.delay(life - 0.6, function()
		for _, s in ipairs(spots) do
			Ground.crack(
				s.pos,
				s.up,
				width * 0.9,
				{ tint = EDGE, glow = el.Primary, glowCore = WHITE, glowTime = 0.5, life = 1 }
			)
		end
		Common.sound("ShardImpact", mid)
	end)
	task.delay(life, function()
		mist.Enabled = false
		glints.Enabled = false
		local endBudget = Kit.budget.new(mid, mine)
		local left = Frost.popInOrder(rims, 0.03, el, endBudget, 0.12)
		task.delay(left * 0.4, function()
			Kit.removeInOrder(sheets, 0.05, "mist", { el = el, core = EDGE, budget = endBudget })
		end)
	end)
	task.delay(life + 4, function() -- safety
		for _, p in ipairs(sheets) do
			if p.Parent then
				p:Destroy()
			end
		end
		for _, c in ipairs(rims) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end)
end

return IceSlide
