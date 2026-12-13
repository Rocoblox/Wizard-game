-- Jet Stream look (Wind + Beam, Source "BothHands"; Phase C rebuild to the reel look): a howling tunnel of
-- compressed air pushed out of both palms.
--   charge   (BeamRig charge; Charge.luau's generic orb is switched off by JetStream.charge) air and grit are
--            sucked in round the hands, wind ribbons whirl round them and a small coil of wind winds up between
--            the palms; a white glint at the end.
--   release  a 2-frame star at the hands, a compressed-air shock cone, layered blades of air and a vortex of
--            thin rings bursting off the palms, a slap of dust off the floor round the feet, a short floor light.
--   stream   twisting spiral ribbons of air (WindCoil) wound round a shimmering heat-haze core, a thin white core
--            line inside pale wider bands, white streaks racing along it, grey crescents peeling off its sides,
--            grit, real leaves and chips dragged through it, the floor under it combed into pale streaks and dust
--            ripped up. Where it hits, air and dust blast outward in thin rings; a body in it flashes storm teal.
--   stop     the tunnel unwinds: the bands thin to nothing, the coils fan out, a last gust of dust and crescents.
-- Air does not glow much: pale, lit by the scene (low LightEmission), only the core line is white-hot.

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local ElementFx = require(script.Parent.ElementFx)
local BeamRig = require(script.Parent.BeamRig)
local Kit = require(script.Parent.Kit)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local Wind = require(script.Parent.Wind)

local JetStream = {}

local flip = ElementFx.flip
local SEG = 6 -- studs of beam per wind-coil piece

-- Charge.luau draws a generic orb at the Source unless the spell has its own charge: the stream's charge is
-- drawn by BeamRig below, so this just switches the generic one off.
function JetStream.charge(_data, _windUp)
	return nil
end

local function beam(a0: Attachment, a1: Attachment, width: number, color: Color3, alpha: number, parent: Instance)
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = width * 0.6
	b.Width1 = width
	b.FaceCamera = true
	b.LightEmission = 0.25
	b.LightInfluence = 0.7
	b.Segments = 1
	b.Color = ColorSequence.new(color)
	b.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.06, alpha),
		NumberSequenceKeypoint.new(0.9, alpha),
		NumberSequenceKeypoint.new(1, 1),
	})
	b.Texture = Common.Tex.Swoosh
	b.TextureMode = Enum.TextureMode.Wrap
	b.Parent = parent
	return b
end

function JetStream.cast(data)
	local el = Common.element(data.spell)
	local dir: Vector3 = data.dir
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local air = el.Secondary
	local dust = el.Dark:Lerp(Color3.fromRGB(150, 140, 125), 0.45)

	-- the charge: air pulled in round the hands, a little coil winding up between the palms
	local chargeHolder, chargeAtt = Common.anchor(CFrame.new(root.Position), 4)
	local pull = Common.emitter(chargeAtt, {
		Texture = Common.Tex.Swoosh,
		Rate = 60,
		Color = Common.seq(air),
		LightEmission = 0.2,
		LightInfluence = 0.7,
		Size = Common.nseq({ { 0, 1.6 }, { 1, 0.4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
		Speed = NumberRange.new(-14, -9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-400, 400),
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local grit = Common.emitter(chargeAtt, {
		Texture = Common.Tex.Specs,
		Rate = 40,
		Color = Common.seq(dust),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.08 } }),
		Speed = NumberRange.new(-16, -10),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3),
	})
	grit.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local tipCoil = Mesh.clone("WindCoil", {
		Color = air,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.55,
		Size = Vector3.new(0.3, 0.6, 0.3),
	})
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local vortex = Wind.vortex({ n = if budget.lod >= 1 then 4 else 2, life = (data.windUp or 0.5) + 3 })
	local glinted = false
	local lastHit: { [Model]: number } = {}
	Common.sound("BeamCharge", root)
	Common.sound("GustCast", root)

	-- parts of the stream (made when it fires)
	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	local endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	local a0 = Instance.new("Attachment")
	a0.Parent = startPart
	local a1 = Instance.new("Attachment")
	a1.Parent = endPart
	local endAtt = Instance.new("Attachment")
	endAtt.Parent = endPart
	local tunnel = Common.part({ Size = Vector3.one, Transparency = 1 }) -- a box along the beam, emits debris
	local haze: BasePart? = nil
	local beams: { Beam } = {}
	local coils: { { part: MeshPart, r: number, spin: number, phase: number } } = {}
	local emitters: { ParticleEmitter } = {}
	local nextDust, nextRing, nextStreak = 0, 0, 0
	local hitGround = false

	local function coilSet(count: number)
		while #coils < count * 2 do
			local i = #coils
			local outer = i % 2 == 1
			local p = Mesh.clone("WindCoil", {
				Color = if outer then air:Lerp(el.Primary, 0.25) else Color3.new(1, 1, 1),
				Material = Enum.Material.SmoothPlastic,
				Transparency = if outer then 0.72 else 0.6,
			})
			if not p then
				return
			end
			table.insert(coils, {
				part = p,
				r = if outer then 3.4 else 2.2,
				spin = if outer then -9 else 13,
				phase = math.random() * 6.28,
			})
		end
	end

	BeamRig.run(data, {
		charge = function(t, k, s)
			chargeHolder.CFrame = CFrame.new(s)
			vortex.update(s, 1.8 - 0.8 * k, 10 + 12 * k, 1, 0)
			if not glinted and k >= 0.75 then
				glinted = true
				Kit.starFlash(s, Color3.new(1, 1, 1), 2, 2, { pop = false })
			end
			if tipCoil then
				local d = 0.4 + k * 1.6
				tipCoil.Size = Vector3.new(d, d * 1.1, d)
				tipCoil.CFrame = Mesh.along(s + dir * 0.4, dir, t * 22)
			end
		end,

		start = function(s, e, _n, _hit)
			pull.Enabled = false
			grit.Enabled = false
			vortex.stop()
			if tipCoil then
				tipCoil.Transparency = 0.7
			end
			-- frame 1: star, shock cone and layered blades off the palms, floor light
			Wind.peak(s, 4, 2, budget)
			Wind.cone(s + dir * 0.6, dir, { size = 5, time = 0.18, alpha = 0.3, speed = 30, white = true })
			for i = 0, 1 do
				task.delay(i * 0.035, function()
					Wind.blades(CFrame.lookAt(s, s + dir) * CFrame.Angles(0, 0, i * 1.2 - 0.3), {
						size = 5 + i,
						time = 0.24,
						speed = 70,
						drag = 3,
						alpha = 0.1 + i * 0.15,
					})
				end)
			end
			-- the vortex ring blasting off the palms, and a slap of air round the caster
			for i = 0, 2 do
				Mesh.play("ThinRing", {
					cf = Mesh.up(s + dir * (1 + i * 1.6), dir),
					scale = Vector3.new(0.8, 2.2, 0.8),
					grow = Vector3.new(4 + i, 1, 4 + i),
					time = 0.3 + i * 0.06,
					color = air,
					material = Enum.Material.SmoothPlastic,
					alpha = { 0.35, 1 },
					hold = 0,
				})
			end
			Mesh.play("Swirl", {
				cf = Mesh.up(s + dir * 1.5, dir),
				scale = 1.2,
				grow = 2.8,
				time = 0.35,
				spin = Vector3.new(0, 22, 0),
				color = air,
				material = Enum.Material.SmoothPlastic,
				alpha = { 0.4, 1 },
				hold = 0,
			})
			Wind.ring(Mesh.up(s, dir, 0), 1, 4.5, 0.25, Color3.new(1, 1, 1), 0.1)
			local feet = Ground.find(root.Position, Vector3.yAxis, 6)
			if feet then
				local _, fa = Common.anchor(CFrame.lookAt(feet.position, feet.position - dir), 1.5)
				Common.flipSmoke(fa, 6, feet.color:Lerp(dust, 0.4), {
					Speed = NumberRange.new(10, 18),
					SpreadAngle = Vector2.new(70, 10),
					EmissionDirection = Enum.NormalId.Front,
					LightInfluence = 1,
				})
			end
			Common.sound("BeamFire", root)
			Common.sound("GustCast", s)
			Common.shake(0.35, 0.25, s, 30)

			-- the stream itself
			table.insert(beams, beam(a0, a1, 5.5, air:Lerp(el.Primary, 0.3), 0.72, startPart))
			table.insert(beams, beam(a0, a1, 3.2, air, 0.55, startPart))
			table.insert(beams, beam(a0, a1, 1.4, Color3.new(1, 1, 1), 0.45, startPart))
			for i, b in ipairs(beams) do
				b.TextureLength = 4 + i * 2
				b.TextureSpeed = 7 + i * 3
			end
			haze = Common.part({ -- a clear, refracting core: the air itself shimmers like heat haze
				Shape = Enum.PartType.Cylinder,
				Material = Enum.Material.Glass,
				Color = Color3.fromRGB(235, 245, 250),
				Transparency = 0.82,
				Reflectance = 0.05,
				Size = Vector3.new(1, 2.2, 2.2),
			})
			table.insert(
				emitters,
				Common.emitter(tunnel, { -- white streaks racing through
					Texture = Common.Tex.Swoosh,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Rate = 70,
					Color = Common.seq(Color3.new(1, 1, 1), air),
					LightEmission = 0.25,
					LightInfluence = 0.6,
					Size = Common.nseq({ { 0, 1.4 }, { 1, 0.6 } }),
					Squash = Common.nseq({ { 0, -0.6 }, { 1, -0.4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(80, 110),
					Lifetime = NumberRange.new(0.18, 0.3),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(3, 3),
				})
			)
			table.insert(
				emitters,
				Common.emitter(tunnel, { -- grit and dust dragged along
					Texture = Common.Tex.Specs,
					Rate = 90,
					Color = Common.seq(dust),
					LightEmission = 0,
					LightInfluence = 1,
					Size = Common.nseq({ { 0, 0.16 }, { 1, 0.08 } }),
					Speed = NumberRange.new(60, 90),
					Lifetime = NumberRange.new(0.25, 0.45),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(6, 6),
					RotSpeed = NumberRange.new(-200, 200),
				})
			)
			table.insert(
				emitters,
				Common.emitter(tunnel, { -- torn leaves and chips tumbling through it
					Texture = Common.Tex.Rocks,
					FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
					FlipbookMode = Enum.ParticleFlipbookMode.Random,
					Rate = 18,
					Color = Common.seq(Color3.fromRGB(96, 104, 66), Color3.fromRGB(120, 98, 70)),
					LightEmission = 0,
					LightInfluence = 1,
					Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
					Speed = NumberRange.new(45, 75),
					Lifetime = NumberRange.new(0.35, 0.6),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(8, 8),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-600, 600),
				})
			)
			table.insert(
				emitters,
				Common.emitter(endAtt, { -- air bursting off whatever it hits
					Texture = Common.Tex.Swoosh,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Rate = 45,
					Color = Common.seq(air),
					LightEmission = 0.2,
					LightInfluence = 0.7,
					Size = Common.nseq({ { 0, 1.8 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Speed = NumberRange.new(30, 50),
					Drag = 4,
					Lifetime = NumberRange.new(0.25, 0.4),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(85, 85),
				})
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					flip(Common.Tex.SmokeSim, { -- a churning cloud of dust where it hits
						Rate = 14,
						Color = Common.seq(dust:Lerp(Color3.new(1, 1, 1), 0.25)),
						LightEmission = 0,
						LightInfluence = 1,
						Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
						Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
						Speed = NumberRange.new(10, 18),
						Drag = 3,
						Lifetime = NumberRange.new(0.55, 0.7),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(80, 80),
					})
				)
			)
			coilSet(math.clamp(math.ceil((e - s).Magnitude / SEG), 1, 11))
		end,

		step = function(dt, t, s, e, n, hit)
			local len = (e - s).Magnitude
			local d = (e - s).Unit
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			chargeHolder.CFrame = CFrame.new(s)
			tunnel.CFrame = CFrame.lookAt(s + d * len * 0.5, e)
			tunnel.Size = Vector3.new(2.4, 2.4, math.max(len - 1, 0.5))
			if tipCoil then
				tipCoil.CFrame = Mesh.along(s + d * 0.6, d, t * 30)
				tipCoil.Size = Vector3.new(2.6, 1.6, 2.6)
			end
			local roar = 1 + math.sin(t * 34) * 0.08 + math.sin(t * 13) * 0.05
			for i, b in ipairs(beams) do
				local w = ({ 5.5, 3.2, 1.4 })[i] * roar
				b.Width0, b.Width1 = w * 0.55, w
			end
			if haze then
				haze.Size = Vector3.new(math.max(len - 1, 0.5), 2.2 * roar, 2.2 * roar)
				haze.CFrame = CFrame.lookAt(s + d * (len * 0.5 + 0.5), e) * CFrame.Angles(0, math.pi / 2, 0)
			end
			-- the spiral ribbons: pieces laid end to end, each turning, inner and outer turning opposite ways
			local pieces = math.clamp(math.ceil(len / SEG), 1, 11)
			coilSet(pieces)
			for i, c in ipairs(coils) do
				local idx = (i - 1) // 2
				if idx < pieces then
					local segLen = len / pieces
					local mid = s + d * (segLen * (idx + 0.5))
					local grow = math.clamp(t * 6 - idx * 0.35, 0, 1) -- the tunnel winds out from the wand
					local r = c.r * (0.6 + 0.4 * grow) * (1 + 0.07 * math.sin(t * 20 + idx))
					c.part.Size = Vector3.new(r, segLen * 1.08, r)
					c.part.CFrame = Mesh.along(mid, d, c.phase + idx * 0.9 + t * c.spin)
					c.part.LocalTransparencyModifier = 1 - grow
				else
					c.part.LocalTransparencyModifier = 1
				end
			end
			-- dust whipped up off the ground under it
			nextDust -= dt
			if nextDust <= 0 then
				nextDust = 0.05
				local p = s + d * (len * (0.15 + math.random() * 0.85))
				local g = Ground.find(p, Vector3.yAxis, 9)
				if g then
					local _, ga = Common.anchor(CFrame.lookAt(g.position, g.position + d), 1.4)
					Common.flipSmoke(ga, 1, g.color:Lerp(dust, 0.35), {
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
						Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
						Speed = NumberRange.new(10, 18),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(25, 25),
						Acceleration = Vector3.new(0, 4, 0),
						LightInfluence = 1,
					})
					Common.burst(ga, 4, {
						Texture = Common.Tex.Specs,
						Color = Common.seq(g.color:Lerp(dust, 0.3)),
						LightEmission = 0,
						LightInfluence = 1,
						Size = Common.nseq({ { 0, 0.15 }, { 1, 0.06 } }),
						Speed = NumberRange.new(20, 34),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(30, 30),
						Acceleration = Vector3.new(0, -30, 0),
						Lifetime = NumberRange.new(0.3, 0.5),
					})
				end
			end
			nextStreak -= dt
			if nextStreak <= 0 then -- curls of air peeling off the side of the tunnel
				nextStreak = 0.07
				local p = s + d * (len * math.random())
				local side = d:Cross(Vector3.yAxis)
				side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
				local off = (side * (math.random() * 2 - 1) + Vector3.yAxis * (math.random() * 2 - 1)).Unit
				local cf = CFrame.lookAt(p + off * 2.4, p + off * 2.4 + d) * CFrame.Angles(0, 0, math.random() * 6.28)
				Wind.crescent(cf, {
					size = 3 + math.random() * 2,
					time = 0.28,
					sweep = (math.random() - 0.5) * 2.4,
					drift = d * 40 + off * 6,
					drag = 2,
					alpha = 0.4,
					core = math.random() < 0.2,
					dark = math.random() < 0.5,
					budget = budget,
					minor = true,
				})
				if math.random() < 0.35 then -- a real leaf dragged through it
					Wind.leaves(p, d * 60, 1, { spread = 0.1, up = 0, time = 0.5, scatter = 1, gravity = 0 })
				end
			end
			-- a body in the stream flashes storm teal (once per tick of the stream)
			if hit and hit.Instance then
				local victim = Targets.fromPart(hit.Instance)
				if victim and victim ~= char and t - (lastHit[victim] or -9) > 0.25 then
					lastHit[victim] = t
					Wind.hitBody(victim, d, budget)
				end
			end
			-- rings of air pushed out of the surface it hits
			nextRing -= dt
			if nextRing <= 0 and hit then
				nextRing = 0.12
				Mesh.play("ThinRing", {
					cf = Mesh.up(e + n * 0.2, n),
					scale = Vector3.new(1, 2, 1),
					grow = Vector3.new(5, 1, 5),
					time = 0.3,
					color = air,
					material = Enum.Material.SmoothPlastic,
					alpha = { 0.4, 1 },
					hold = 0,
				})
				if not hitGround and n.Y > 0.6 then
					hitGround = true
					local g = Ground.find(e, n, 3)
					if g then
						Common.burst(endAtt, 10, {
							Texture = Common.Tex.Rocks,
							FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
							FlipbookMode = Enum.ParticleFlipbookMode.Random,
							Color = Common.seq(g.color),
							LightEmission = 0,
							LightInfluence = 1,
							Size = Common.nseq({ { 0, 0.4 }, { 1, 0.3 } }),
							Speed = NumberRange.new(20, 36),
							Acceleration = Vector3.new(0, -70, 0),
							EmissionDirection = Enum.NormalId.Front,
							SpreadAngle = Vector2.new(70, 70),
							Lifetime = NumberRange.new(0.5, 0.8),
							Rotation = NumberRange.new(0, 360),
							RotSpeed = NumberRange.new(-300, 300),
						})
					end
				end
			end
		end,

		stop = function(_s, e, n, fired)
			pull.Enabled = false
			grit.Enabled = false
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			vortex.stop()
			if fired then -- the last gust rolls off the end and the tunnel unwinds
				Wind.crescentRing(e, n, 3, 2, { size = 4, time = 0.35, sweep = 1.2, alternate = true, alpha = 0.4 })
				local _, fa = Common.anchor(CFrame.lookAt(e, e + n), 2)
				Common.flipSmoke(fa, 5, dust:Lerp(Color3.new(1, 1, 1), 0.3), {
					Speed = NumberRange.new(8, 14),
					SpreadAngle = Vector2.new(90, 90),
					EmissionDirection = Enum.NormalId.Front,
					LightInfluence = 1,
				})
			end
			for _, b in ipairs(beams) do
				Common.tween(b, 0.2, { Width0 = 0, Width1 = 0 })
			end
			for _, c in ipairs(coils) do
				Common.tween(c.part, 0.25, { Transparency = 1, Size = c.part.Size * Vector3.new(1.6, 1, 1.6) })
				Common.cleanup(c.part, 0.3)
			end
			if haze then
				Common.tween(haze, 0.2, { Transparency = 1 })
				Common.cleanup(haze, 0.3)
			end
			if tipCoil then
				Common.tween(tipCoil, 0.2, { Transparency = 1, Size = tipCoil.Size * 1.6 })
				Common.cleanup(tipCoil, 0.3)
			end
			for _, p in ipairs({ startPart, endPart, tunnel }) do
				Common.cleanup(p, 0.8)
			end
			Common.cleanup(chargeHolder, 0.8)
		end,
	})
end

return JetStream
