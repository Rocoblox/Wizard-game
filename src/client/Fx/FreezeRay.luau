-- Freeze Ray look (Frost + Beam, Source RightHand; VFX overhaul phase C, frost reel look:
-- Docs/VfxReference/frost_breakdown.md: thin white core, cyan rim, the ice wave's spikes, crystal clusters).
-- No wand: the ray fires from the open right palm (CastPose "FreezeRay": arm locked straight out, the other hand
-- gripping the wrist). Drawn from BeamCast (Fx/Beam.luau Own) with the shared beam timing (Fx/BeamRig.luau).
--
-- In plain words, phase by phase:
--   charge   cold motes and a breath of mist are pulled into the palm; then a "lens" of six small solid crystals
--            pops in round the palm like a snowflake (white flash cooling to cyan) and turns, faster and faster.
--   fire     a star flash at the palm and a razor ring; the ray shoots out (160 studs/s, a lavender-white head):
--            a thin white-hot core with a cyan rim and a soft halo (Kit.beam), frost streaks flowing along it,
--            thin rings sliding out along it, glitter round it.
--            On the ground under it a line of crystal spikes erupts behind the head, leaning forward (the reel's
--            ice wave); where it hits, a cluster of solid crystals grows out of the surface (a new one when the
--            end moves on), shards and mist spray off it, frost marks the ground, a small light sits on it.
--            Bodies in the ray flash frost blue on every tick.
--   end      the ray thins out in 0.15 s; the lens crystals pop; the end clusters glow white and pop one by one,
--            then the ground spikes pop in the order they appeared (the tail chasing the head).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local FreezeRay = {}

local WHITE, ICE, EDGE, LAVENDER = Frost.WHITE, Frost.ICE, Frost.EDGE, Frost.LAVENDER
local SHOOT = 160 -- studs/s the ray's head travels when it fires
local SPIKE_STEP = 3.2 -- studs between spikes on the ground under the ray
local MAX_SPIKES = 18
local MAX_CLUSTERS = 3
local OVERLAY_EVERY = 0.25

-- The ray draws its own charge (the lens, in cast below); this tells Fx/Charge.luau not to draw the generic one.
function FreezeRay.charge(_data, _windUp: number)
	return nil
end

function FreezeRay.cast(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local dir: Vector3 = data.dir
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local lod = budget.lod

	-- parts the ray hangs on
	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(root.Position) })
	local endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(root.Position) })
	local a0 = Instance.new("Attachment")
	a0.Parent = startPart
	local a1 = Instance.new("Attachment")
	a1.Parent = endPart
	local endAtt = Instance.new("Attachment")
	endAtt.Parent = endPart
	local palmAtt = Instance.new("Attachment")
	palmAtt.Parent = startPart

	-- charge pieces
	local lens: { Frost.Crystal } = {}
	local lensDirs: { number } = {}
	local spin = 0
	local formed = false
	local pull: ParticleEmitter? = nil
	local breath: ParticleEmitter? = nil

	-- firing pieces
	local beams: { Beam } = {}
	local emitters: { ParticleEmitter } = {}
	local light: PointLight? = nil
	local firedAt = 0
	local nextRing = 0
	local nextOverlay = 0
	local spikes: { Frost.Crystal } = {}
	local spikeDist = SPIKE_STEP
	local clusters: { Frost.Crystal } = {}
	local clusterSpots: { Vector3 } = {}
	local downParams = RaycastParams.new()
	downParams.FilterType = Enum.RaycastFilterType.Exclude
	downParams.FilterDescendantsInstances = { char, Common.Folder }

	local function lensFrame(s: Vector3): CFrame
		return Mesh.along(s + dir * 0.35, dir, spin)
	end

	local look = {}

	function look.charge(_t: number, k: number, s: Vector3)
		startPart.CFrame = CFrame.lookAt(s, s + dir)
		if not pull then
			pull = Common.emitter(palmAtt, {
				Texture = Common.Tex.Spark4,
				Color = Common.seq(WHITE, EDGE),
				LightEmission = 1,
				Size = Common.nseq({ { 0, 0 }, { 0.3, 0.25 }, { 1, 0.06 } }),
				Speed = NumberRange.new(-10, -7),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Lifetime = NumberRange.new(0.25, 0.3),
				Rate = math.max(math.floor(60 * lod + 0.5), 10),
				LockedToPart = true,
			})
			pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			breath = Common.emitter(
				palmAtt,
				Frost.mist({
					LightEmission = 0.15,
					LightInfluence = 0.6,
					Size = Common.nseq({ { 0, 1.4 }, { 1, 0.4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
					Speed = NumberRange.new(-4, -2.5),
					Shape = Enum.ParticleEmitterShape.Sphere,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
					Lifetime = NumberRange.new(0.4, 0.5),
					Rate = 9,
				})
			);
			(breath :: ParticleEmitter).ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			Common.sound("BeamCharge", root)
		end
		spin += 0.02 + 0.2 * k * k
		if not formed and k >= 0.3 then
			formed = true
			local cf = lensFrame(s)
			Kit.starFlash(cf.Position, el.Primary, 1.8, 2, { pop = false })
			Frost.puff(cf.Position, 2, 0.7, budget)
			for i = 1, 6 do
				local a = (i / 6) * math.pi * 2
				local c = Frost.crystal(
					"CrystalShardC",
					cf * CFrame.Angles(0, a, 0) * CFrame.new(0.25, 0, 0) * CFrame.Angles(0, 0, -math.rad(68)),
					0.9,
					1.4
				)
				if c then
					Frost.grow(c, { settle = 0.7 })
					table.insert(lens, c)
					table.insert(lensDirs, a)
				end
			end
			Common.sound("ShardCast", root)
		end
		if formed then
			local cf = lensFrame(s)
			for i, c in ipairs(lens) do
				local a = lensDirs[i]
				c.setBase(
					cf * CFrame.Angles(0, a, 0) * CFrame.new(0.25 + 0.15 * k, 0, 0) * CFrame.Angles(0, 0, -math.rad(68))
				)
			end
		end
	end

	function look.start(s: Vector3, _e: Vector3, _n: Vector3, _hit)
		firedAt = os.clock()
		if pull then
			pull.Enabled = false
		end
		if breath then
			breath.Enabled = false
		end
		Kit.starFlash(s, el.Primary, 5, 2)
		Mesh.play("RingThin", {
			cf = Mesh.up(s, dir),
			scale = Vector3.new(0.5, 3, 0.5),
			grow = Vector3.new(3, 0.2, 3),
			time = 0.16,
			hold = 0,
			color = EDGE,
			alpha = { 0, 1 },
		})
		Frost.streaks(s, 14, { dir = dir, spread = 14, speed = { 60, 100 }, budget = budget })
		-- the ray: white-hot core, cyan rim, soft halo; and frost streaks flowing along it
		beams = Kit.beam(a0, a1, { el = el, core = WHITE, color = el.Primary, width = 0.32, halo = 3.2, alpha = 0.05 })
		local flow = Instance.new("Beam")
		flow.Attachment0 = a0
		flow.Attachment1 = a1
		flow.FaceCamera = true
		flow.Width0 = 1.2
		flow.Width1 = 1.2
		flow.Segments = 1
		flow.LightEmission = 1
		flow.LightInfluence = 0
		flow.Color = ColorSequence.new(WHITE, EDGE)
		flow.Transparency = NumberSequence.new(0.45)
		flow.Texture = Common.Tex.Swoosh
		flow.TextureMode = Enum.TextureMode.Wrap
		flow.TextureLength = 5
		flow.TextureSpeed = 6
		flow.Parent = startPart
		table.insert(beams, flow)
		-- the head racing out (a lavender-white glint), then the end's spray
		local head = Common.emitter(endAtt, {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(WHITE, LAVENDER),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 2.2 }, { 1, 0.4 } }),
			Rotation = NumberRange.new(0, 20),
			Lifetime = NumberRange.new(0.06, 0.08),
			Rate = 60,
			LockedToPart = true,
		})
		table.insert(emitters, head)
		task.delay(0.4, function()
			head.Enabled = false
		end)
		table.insert(
			emitters,
			Common.emitter(endAtt, {
				Texture = Common.Tex.Shard,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Color = Common.seq(WHITE, ICE),
				LightEmission = 0.8,
				Size = Common.nseq({ { 0, 0.35 }, { 1, 0.05 } }),
				Speed = NumberRange.new(14, 26),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Front,
				Acceleration = Vector3.new(0, -35, 0),
				Lifetime = NumberRange.new(0.25, 0.45),
				Rate = math.floor(30 * lod + 0.5),
			})
		)
		table.insert(
			emitters,
			Common.emitter(
				endAtt,
				Frost.mist({
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Speed = NumberRange.new(3, 6),
					SpreadAngle = Vector2.new(80, 80),
					EmissionDirection = Enum.NormalId.Front,
					Drag = 2,
					Lifetime = NumberRange.new(0.7, 1),
					Rate = math.floor(12 * lod + 0.5),
				})
			)
		)
		table.insert(
			emitters,
			Common.emitter(
				palmAtt,
				Frost.glitterProps({
					Rate = math.floor(16 * lod + 0.5),
					Speed = NumberRange.new(4, 10),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(10, 10),
					Lifetime = NumberRange.new(0.5, 0.9),
				})
			)
		)
		if budget:take("lights", 1) > 0 then
			light = Common.light(endPart, el.Light, 12, 1.4)
		end
		Common.sound("BeamFire", root)
	end

	local function addSpike(p: Vector3, u: Vector3, dist: number, len: number)
		if #spikes >= MAX_SPIKES then
			return
		end
		local down = workspace:Raycast(p, Vector3.new(0, -7, 0), downParams)
		if not down or down.Normal.Y < 0.6 then
			return
		end
		local flat = Vector3.new(u.X, 0, u.Z)
		flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
		local side = flat:Cross(Vector3.yAxis) * (if #spikes % 2 == 0 then 1 else -1)
		local grow = math.clamp(dist / len, 0.3, 1) -- bigger toward the end
		local d = (flat * 0.75 + down.Normal + side * 0.25).Unit -- leaning forward ~45 degrees
		local c = Frost.crystal(
			if #spikes % 3 == 2 then "CrystalSpireB" else "CrystalShardC",
			Mesh.along(down.Position + side * 0.5 - down.Normal * 0.15, d, math.random() * 6),
			1 + 1.4 * grow,
			if #spikes % 3 == 2 then 0.6 else 1.8
		)
		if c then
			Frost.grow(c)
			table.insert(spikes, c)
			Frost.puff(down.Position + down.Normal * 0.4, 1, 0.8, budget)
		end
	end

	local function addCluster(e: Vector3, n: Vector3)
		table.insert(clusterSpots, e)
		Kit.starFlash(e + n * 0.5, el.Primary, 3.5, 2, { pop = false })
		for i = 1, 5 do
			local a = i * 1.26 + math.random() * 0.4
			local o = Frost.outDir(n, a)
			local elev = math.rad(if i == 1 then 80 else 35 + math.random() * 25)
			local d = (o * math.cos(elev) + n * math.sin(elev)).Unit
			Frost.afterFrames(1 + (i % 3), function()
				local c = Frost.crystal(
					if i <= 2 then "CrystalSpireB" else "CrystalShardC",
					Mesh.along(e + o * 0.3 - n * 0.2, d, math.random() * 6),
					if i <= 2 then 1.8 + math.random() * 0.8 else 1.1 + math.random() * 0.6,
					if i <= 2 then 0.7 else 1.8
				)
				if c then
					Frost.grow(c)
					table.insert(clusters, c)
				end
			end)
		end
		if n.Y > 0.6 then
			Kit.groundMark("frost", e, n, 5, { el = el, budget = budget, life = 3 })
		end
	end

	function look.step(dt: number, _t: number, s: Vector3, e: Vector3, n: Vector3, hit)
		local axis = e - s
		local len = math.max(axis.Magnitude, 0.5)
		local u = axis / len
		local reach = math.min(len, (os.clock() - firedAt) * SHOOT)
		local tip = s + u * reach
		startPart.CFrame = CFrame.lookAt(s, tip)
		endPart.CFrame = CFrame.lookAt(tip, tip + (if reach >= len then n else -u))
		-- the lens keeps turning round the palm
		spin += dt * 9
		local cf = lensFrame(s)
		for i, c in ipairs(lens) do
			if c.part.Parent then
				c.setBase(
					cf * CFrame.Angles(0, lensDirs[i], 0) * CFrame.new(0.4, 0, 0) * CFrame.Angles(0, 0, -math.rad(68))
				)
			end
		end
		-- thin rings sliding out along the ray
		nextRing -= dt
		if nextRing <= 0 then
			nextRing = 0.16
			Mesh.play("RingThin", {
				cf = Mesh.up(s + u * 1.2, u, math.random() * 6),
				scale = Vector3.new(0.55, 2, 0.55),
				grow = Vector3.new(1.5, 0.5, 1.5),
				vel = u * 70,
				time = math.clamp(reach / 70, 0.1, 0.5),
				hold = 0.6,
				color = EDGE,
				alpha = { 0.2, 1 },
			})
		end
		-- the ice wave: spikes erupting on the ground under the ray, behind its head
		while spikeDist <= reach and #spikes < MAX_SPIKES do
			addSpike(s + u * spikeDist, u, spikeDist, len)
			spikeDist += SPIKE_STEP
		end
		if reach >= len and hit then
			local near = false
			for _, p in ipairs(clusterSpots) do
				if (p - e).Magnitude < 3 then
					near = true
					break
				end
			end
			if not near and #clusterSpots < MAX_CLUSTERS and not Frost.bodyOf(hit.Instance) then
				addCluster(e, n)
			end
			local body = Frost.bodyOf(hit.Instance)
			nextOverlay -= dt
			if body and nextOverlay <= 0 then
				nextOverlay = OVERLAY_EVERY
				Kit.hitOverlay(body, el.Primary, 0.3)
			end
		end
		if light then
			light.Brightness = 1.2 + math.sin(os.clock() * 25) * 0.25
		end
	end

	function look.stop(_s: Vector3, e: Vector3, _n: Vector3, firing: boolean)
		if pull then
			pull.Enabled = false
		end
		if breath then
			breath.Enabled = false
		end
		for _, em in ipairs(emitters) do
			em.Enabled = false
		end
		if #beams > 0 then
			Kit.fade(beams, 0.15)
		end
		if light then
			Common.tween(light, 0.3, { Brightness = 0 })
		end
		local endBudget = Kit.budget.new(e, mine)
		-- the lens pops
		local lensParts = {}
		for _, c in ipairs(lens) do
			table.insert(lensParts, c.part)
		end
		Kit.removeInOrder(lensParts, 0.02, "ice", { el = el, color = ICE, core = EDGE, budget = endBudget })
		if not firing then
			Common.sound("CastFizzle", root)
		end
		-- the end clusters glow and pop, then the ground spikes pop in the order they appeared
		task.delay(0.3, function()
			local left = Frost.popInOrder(clusters, 0.03, el, endBudget)
			if #clusterSpots > 0 then
				Common.sound("ShardImpact", clusterSpots[1])
			end
			task.delay(left * 0.5, function()
				Frost.popInOrder(spikes, 0.045, el, Kit.budget.new(e, mine), 0.1)
			end)
		end)
		task.delay(4, function() -- safety
			for _, c in ipairs(clusters) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
			for _, c in ipairs(spikes) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
		end)
		for _, p in ipairs({ startPart, endPart }) do
			Common.cleanup(p, 1.5)
		end
	end

	BeamRig.run(data, look)
	Common.shake(0.1, 0.5, root.Position, 20)
end

return FreezeRay
