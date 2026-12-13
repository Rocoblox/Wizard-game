-- Gale Dash look (Wind + Dash, Source "Feet"; Phase C rebuild to the reel look): the caster is hurled forward
-- on a blast of wind.
--   charge   (Charge.start -> GaleDash.charge, a quick crouch) air gathers at the feet: low wind ribbons whirl
--            round the legs, dust and grit are dragged in off the floor; a white glint at the end.
--   kick-off a 2-frame star at the feet, a shock cone blasting out behind, vortex rings of air (GustRing) bursting
--            off the body, a white ring then a pale one racing over the floor, dust exploding back, cracks.
--   flight   a compressed-air shock cone riding ahead of the body (white core inside a pale shell), spiralling
--            wind ribbons (WindCoil) wrapped round it, rings of air rippling ahead like a tunnel, grey crescents
--            shed behind it, streaks, grit and real leaves dragged in its wake, the floor combed and dust ripped
--            up along the path. A body it passes flashes storm teal.
--   stop     a star, layered blades of air flung out flat, a ring of crescents, a gust of dust out to both
--            sides, leaves and grit; a short floor light.
-- Air doesn't glow: pale, lit by the scene; only the cores are white.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local Wind = require(script.Parent.Wind)

local GaleDash = {}

local PLAIN = Enum.Material.SmoothPlastic
local LEAF = Color3.fromRGB(104, 112, 62) -- dry leaves and twigs dragged along

local function dustColor(look, el): Color3
	return if look then look.color:Lerp(Color3.fromRGB(160, 150, 135), 0.5) else el.Dark
end

-- A puff of dust from the ground under a point, blown along `dir`.
local function groundDust(pos: Vector3, dir: Vector3, el, count: number, size: number)
	local look = Ground.find(pos, Vector3.yAxis, 7)
	if not look then
		return
	end
	local p = look.position + Vector3.new(0, 0.4, 0)
	local _, att = Common.anchor(CFrame.lookAt(p, p + dir + Vector3.new(0, 0.25, 0)), 2.5)
	Common.flipSmoke(att, count, dustColor(look, el), {
		Size = Common.nseq({ { 0, size * 0.5 }, { 1, size } }),
		Speed = NumberRange.new(6, 14),
		SpreadAngle = Vector2.new(40, 20),
		EmissionDirection = Enum.NormalId.Front,
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.6, 1),
	})
	Common.specks(att, 5, dustColor(look, el), el.Dark, {
		Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(35, 25),
		EmissionDirection = Enum.NormalId.Front,
		LightEmission = 0,
	})
end

-- ===== charge: air gathering at the feet =====

function GaleDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char, nil))
	local g = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local dc = Wind.dustColor(feet)
	local vortex = Wind.vortex({ n = if lod >= 1 then 4 else 2, life = windUp + 2 })
	local holder = Common.anchor(CFrame.new(feet + Vector3.new(0, 0.3, 0)), windUp + 2)
	holder.Size = Vector3.new(6, 0.2, 6)
	local pull = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Rate = 40 * lod,
		Color = ColorSequence.new(dc:Lerp(Wind.EL.Dark, 0.4)),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.06 } }),
		Speed = NumberRange.new(-9, -6),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Common.sound("GustCast", root)
	local t0 = os.clock()
	local glinted, done = false, false
	local conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		if not root.Parent then
			return
		end
		local p = Vector3.new(root.Position.X, feet.Y, root.Position.Z)
		holder.CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0))
		vortex.update(p + Vector3.new(0, 1, 0), 2.4 - 0.8 * k, 12 + 10 * k, 1.2, 0)
		if not glinted and k >= 0.7 then
			glinted = true
			Kit.starFlash(p + Vector3.new(0, 0.6, 0), Color3.new(1, 1, 1), 2, 2, { pop = false })
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		pull.Enabled = false
		vortex.stop()
		Common.cleanup(holder, 0.5)
		if cancelled then
			Common.sound("CastFizzle", feet)
		end
	end
	return handle
end

-- ===== the dash =====

function GaleDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local air = el.Secondary
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local caught: { [Model]: boolean } = {}

	-- frame 1: a star at the feet, a shock cone blasting out behind, a white ring racing over the floor
	Wind.peak(feet + Vector3.new(0, 0.8, 0), 4, 2, budget)
	Wind.cone(root.Position - dir * 1, -dir, { size = 5, time = 0.2, alpha = 0.35, speed = 20, white = true })
	Wind.ring(Mesh.up(feet + Vector3.new(0, 0.08, 0), Vector3.yAxis, 0), 1, 6, 0.24, Color3.new(1, 1, 1), 0.1)

	-- 1. the kick-off: a vortex ring bursts off the body, dust explodes out behind, a ring runs along the ground
	Mesh.play("GustRing", {
		cf = Mesh.up(root.Position - dir * 0.5, dir),
		scale = 1.3,
		grow = 2.8,
		spin = Vector3.new(0, 9, 0),
		vel = -dir * 6,
		time = 0.45,
		hold = 0.1,
		color = air,
		material = PLAIN,
		alpha = { 0.3, 1 },
	})
	Mesh.play("GustRing", {
		cf = Mesh.up(root.Position - dir * 1.5, dir),
		scale = 0.9,
		grow = 3.6,
		spin = Vector3.new(0, -7, 0),
		vel = -dir * 10,
		time = 0.55,
		hold = 0,
		color = Color3.new(1, 1, 1),
		material = PLAIN,
		alpha = { 0.5, 1 },
	})
	task.delay(0.05, function()
		Wind.ring(Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis, 0), 1.5, 8, 0.4, air, 0.3, PLAIN)
	end)
	Mesh.play("ShockFront", {
		cf = Mesh.up(feet, Vector3.yAxis),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(4.5, 0.6, 4.5),
		time = 0.3,
		hold = 0,
		color = air,
		material = PLAIN,
		alpha = { 0.55, 1 },
	})
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.6, 0), feet + Vector3.new(0, 0.9, 0) - dir), 3)
	Common.flipSmoke(backAtt, 9, dustColor(look, el), {
		Size = Common.nseq({ { 0, 2 }, { 1, 7 } }),
		Speed = NumberRange.new(12, 24),
		SpreadAngle = Vector2.new(55, 20),
		EmissionDirection = Enum.NormalId.Front,
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.7, 1.2),
	})
	Common.rocks(backAtt, 6, dustColor(look, el), {
		Speed = NumberRange.new(14, 26),
		SpreadAngle = Vector2.new(40, 30),
		EmissionDirection = Enum.NormalId.Front,
	})
	if look then
		Ground.crack(look.position, look.normal, 4)
	end
	Common.sound("GustCast", root)
	Common.sound("DashCast", root)

	-- 2. the flight: a shock cone riding ahead of the body (white core inside a pale shell)
	local nose = Mesh.clone(
		"PressureCone",
		{ Material = PLAIN, Color = air, Transparency = 0.5, Size = Vector3.new(4.2, 2.6, 4.2) }
	)
	local noseCore = Mesh.clone("PressureCone", {
		Material = Enum.Material.Neon,
		Color = Color3.new(1, 1, 1),
		Transparency = 0.72,
		Size = Vector3.new(2.4, 1.6, 2.4),
	})
	-- wind ribbons wrapped round the body, spinning
	local spinA, spinB = 0, 0
	for i = 0, 1 do
		local outer = i == 1
		Mesh.play("WindCoil", {
			follow = function(): CFrame?
				if not root.Parent then
					return nil
				end
				return Mesh.up(root.Position + dir * (if outer then -0.6 else 0.3), dir, if outer then spinB else spinA)
			end,
			scale = if outer then Vector3.new(2.6, 3.4, 2.6) else Vector3.new(1.9, 2.8, 1.9),
			time = spell.DashTime + 0.18,
			hold = 0.6,
			color = if outer then air:Lerp(el.Primary, 0.2) else Color3.new(1, 1, 1),
			material = PLAIN,
			alpha = { if outer then 0.6 else 0.45, 1 },
		})
	end
	-- streaks running back off the body and the grit / leaves in its wake
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.3, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.8, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.3
	trail.LightEmission = 0.15
	trail.LightInfluence = 0.7
	trail.Texture = Common.Tex.Swoosh
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Color = Common.seq(Color3.new(1, 1, 1), air)
	trail.Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } })
	trail.Parent = root
	local center = Instance.new("Attachment")
	center.Parent = root
	local streaks = Common.emitter(center, {
		Texture = Common.Tex.Swoosh,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rate = 70,
		Color = Common.seq(Color3.new(1, 1, 1), air),
		LightEmission = 0.2,
		LightInfluence = 0.7,
		Size = Common.nseq({ { 0, 1.6 }, { 1, 0.4 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Speed = NumberRange.new(18, 30),
		Lifetime = NumberRange.new(0.15, 0.25),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Back,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	})
	local grit = Common.emitter(center, {
		Texture = Common.Tex.Specs,
		Rate = 55,
		Color = Common.seq(dustColor(look, el)),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.08 } }),
		Speed = NumberRange.new(6, 14),
		Lifetime = NumberRange.new(0.35, 0.6),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Back,
		Drag = 2,
		Acceleration = Vector3.new(0, -12, 0),
	})
	local leaves = Common.emitter(center, {
		Texture = Common.Tex.Shard,
		Rate = 16,
		Color = Common.seq(LEAF, LEAF:Lerp(Color3.fromRGB(150, 120, 70), 0.6)),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.4 } }),
		Speed = NumberRange.new(6, 12),
		Lifetime = NumberRange.new(0.6, 1),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-500, 500),
		Drag = 3,
		Acceleration = Vector3.new(0, -6, 0),
	})

	local t0 = os.clock()
	local nextRing, nextDust = 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		spinA += dt * 16
		spinB -= dt * 11
		nextRing -= dt
		nextDust -= dt
		if t < spell.DashTime and root.Parent then
			local spin = os.clock() * 14
			if nose then
				nose.CFrame = Mesh.up(root.Position + dir * 2.2, dir, spin)
			end
			if noseCore then
				noseCore.CFrame = Mesh.up(root.Position + dir * 2.6, dir, -spin)
			end
			-- grey crescents shed behind, real leaves in the wake, bodies it passes flash
			if math.random() < 0.45 then
				local cf = CFrame.lookAt(root.Position - dir * 1.5, root.Position - dir * 0.5)
					* CFrame.Angles(0, 0, math.random() * 6.28)
				Wind.crescent(cf, {
					size = 4,
					time = 0.26,
					sweep = (math.random() - 0.5) * 3,
					drift = -dir * 6,
					alpha = 0.4,
					budget = budget,
					minor = true,
				})
			end
			if math.random() < 0.25 then
				Wind.leaves(root.Position - dir, -dir * 8, 1, { spread = 0.6, up = 5, time = 0.9 })
			end
			for _, v in ipairs(Wind.victims(root.Position, (spell.HitRadius or 4) + 1, char)) do
				if not caught[v] then
					caught[v] = true
					local vr = Targets.root(v)
					Wind.hitBody(v, if vr then vr.Position - root.Position else dir, budget)
				end
			end
			if nextRing <= 0 then -- the tunnel: rings of compressed air rippling ahead of the body
				nextRing = 0.06
				Mesh.play("GustRing", {
					cf = Mesh.up(root.Position + dir * 3.5, dir),
					scale = 0.9,
					grow = 1.9,
					spin = Vector3.new(0, 10, 0),
					vel = dir * 20,
					drag = 6,
					time = 0.28,
					hold = 0,
					color = Color3.new(1, 1, 1),
					material = PLAIN,
					alpha = { 0.55, 1 },
				})
			end
			if nextDust <= 0 then -- dust ripped up off the ground under the path
				nextDust = 0.05
				groundDust(root.Position, -dir, el, 2, 4)
				Wind.streaks(root.Position, dir, 1, 4, { spread = 1.5, life = 1 })
			end
		end
		if t >= spell.DashTime then
			conn:Disconnect()
			for _, part in ipairs({ nose, noseCore }) do
				if part then
					Common.tween(part, 0.12, { Transparency = 1, Size = part.Size * 1.5 })
					Common.cleanup(part, 0.15)
				end
			end
			streaks.Enabled = false
			grit.Enabled = false
			leaves.Enabled = false
			trail.Enabled = false
			task.delay(1.1, function()
				for _, o in ipairs({ a0, a1, trail, center }) do
					o:Destroy()
				end
			end)
			if not root.Parent then
				return
			end
			-- 3. the stop: a gust bursts out flat along the ground, dust thrown outward in a ring
			local stopLook = Ground.find(root.Position, Vector3.yAxis, 6)
			local p = if stopLook then stopLook.position else root.Position - Vector3.new(0, 3, 0)
			Kit.starFlash(p + Vector3.new(0, 1, 0), el.Primary, 5, 2)
			Kit.floorLight(p, el.Light, 10, 1.1, 0.35, { budget = budget })
			local flatUp = Mesh.up(p + Vector3.new(0, 0.9, 0), Vector3.yAxis, math.random() * 6.28)
			for i = 1, 4 do
				Wind.blades(
					flatUp * CFrame.Angles(0, i / 4 * math.pi * 2, 0),
					{ size = 5, time = 0.28, speed = 35, drag = 3, alpha = 0.2 }
				)
			end
			Wind.crescentRing(
				p + Vector3.new(0, 1.2, 0),
				Vector3.yAxis,
				4,
				2.5,
				{ size = 4.5, time = 0.4, sweep = 1.2, alternate = true, alpha = 0.35, budget = budget }
			)
			Mesh.play("GustRing", {
				cf = Mesh.up(p + Vector3.new(0, 0.6, 0), Vector3.yAxis),
				scale = Vector3.new(1.6, 2, 1.6),
				grow = Vector3.new(4.5, 0.6, 4.5),
				spin = Vector3.new(0, 6, 0),
				time = 0.5,
				hold = 0,
				color = air,
				material = PLAIN,
				alpha = { 0.4, 1 },
			})
			Wind.ring(Mesh.up(p + Vector3.new(0, 0.1, 0), Vector3.yAxis, 0), 1, 7, 0.4, Color3.new(1, 1, 1), 0.2, PLAIN)
			local _, att = Common.anchor(CFrame.lookAt(p + Vector3.new(0, 0.5, 0), p + Vector3.new(0, 2, 0)), 2.5)
			Common.flipSmoke(att, 10, dustColor(stopLook, el), {
				Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
				Speed = NumberRange.new(12, 20),
				SpreadAngle = Vector2.new(90, 10),
				EmissionDirection = Enum.NormalId.Right,
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 1),
			})
			Common.flipSmoke(att, 4, dustColor(stopLook, el), {
				Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
				Speed = NumberRange.new(12, 20),
				SpreadAngle = Vector2.new(90, 10),
				EmissionDirection = Enum.NormalId.Left,
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 1),
			})
			Common.specks(
				att,
				12,
				dustColor(stopLook, el),
				el.Dark,
				{ Speed = NumberRange.new(10, 22), LightEmission = 0 }
			)
			Common.burst(att, 6, {
				Texture = Common.Tex.Shard,
				Color = Common.seq(LEAF),
				LightEmission = 0,
				LightInfluence = 1,
				Size = Common.nseq({ { 0, 0.5 }, { 1, 0.4 } }),
				Speed = NumberRange.new(10, 18),
				Lifetime = NumberRange.new(0.8, 1.3),
				SpreadAngle = Vector2.new(180, 60),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-400, 400),
				Drag = 3,
				Acceleration = Vector3.new(0, -8, 0),
			})
			Common.shake(0.25, 0.2, p, 30)
		end
	end)
end

return GaleDash
