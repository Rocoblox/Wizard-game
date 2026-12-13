-- Air Blast look (Wind + Bolt, Source "RightHand"; Phase C rebuild to the reel look). A fist of compressed air
-- you only see by how it bends things.
--
-- In plain words, phase by phase:
--   charge   (Charge.start -> AirBlast.charge) the air is squeezed into the open right palm: three short wind
--            ribbons whirl round it and tighten, needle streaks are sucked in, a small white glint at the end.
--   release  a 2-frame star at the palm, a shock cone and a thin ring snapping off the hand, streak sparks thrown
--            forward, a grey crescent left curling round the arm.
--   flight   a compressed-air shock cone pointing forward round a small white core, a thin white trail inside a
--            pale wider one, curved streaks peeling back off it, grey crescents shed behind it every few frames,
--            and the floor under it combed into pale streaks with dust lifting when it flies low.
--   impact   a hard 3-frame star, a flat white ring then a pale one racing over the surface, a ring of grey
--            crescents bursting out round the hit, layered blades of air, streak sparks, dust and grit, leaves, the
--            floor combed outward in every direction, a short floor light, the struck body flashing storm teal.
--   tail     0.5-1.2 s: dust settling, crescents thinning away, the combed streaks fading.
-- Interface: Bolt.luau's look (muzzle / make / step / stop / impact / late) and Charge.luau's charge().

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)

local AirBlast = {}

local WHITE = Color3.new(1, 1, 1)
local PLAIN = Enum.Material.SmoothPlastic

-- ===== charge: air squeezed into the palm =====

function AirBlast.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 2.4
	local pull = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 2 } }),
		Rate = 50 * lod,
		Color = Common.seq(WHITE, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.09 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local swirl = Common.emitter(att, { -- a tight knot of pale air spinning in the palm
		Texture = Common.Tex.Swoosh,
		Rate = 30,
		Color = Common.seq(WHITE, Wind.AIR),
		LightEmission = 0.4,
		LightInfluence = 0.4,
		Size = NumberSequence.new(0.9),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(600, 900),
		Speed = NumberRange.new(0),
		Lifetime = NumberRange.new(0.12, 0.16),
		LockedToPart = true,
	})
	local vortex = Wind.vortex({ n = 3, life = windUp + 2 })
	Kit.starFlash(p0, el.Primary, 1.2, 2, { pop = false, streak = false })
	Common.sound("GustCast", holder)
	local t0 = os.clock()
	local glinted, done = false, false
	local conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell) or p0
		holder.CFrame = CFrame.new(p)
		vortex.update(p, 1.1 - 0.6 * k, 12 + 14 * k, 0.6, 0)
		swirl.Size = NumberSequence.new(0.6 + 0.8 * k)
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(att, WHITE, 1.8, 2, { pop = false })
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
		swirl.Enabled = false
		pull:Clear()
		swirl:Clear()
		vortex.stop()
		if cancelled then
			Wind.dust(
				holder.Position,
				2,
				Wind.DUST,
				{ Speed = NumberRange.new(2, 4), Size = Common.nseq({ { 0, 0.8 }, { 1, 2.5 } }) }
			)
			Common.sound("CastFizzle", holder.Position)
		end
		Common.cleanup(holder, 0.5)
	end
	return handle
end

-- ===== release =====

function AirBlast.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	Wind.peak(origin, 3, 2, budget)
	Wind.cone(origin + dir * 0.4, dir, { size = 3, time = 0.15, alpha = 0.3, speed = 25, white = true })
	Wind.ring(Mesh.up(origin + dir * 0.8, dir, 0), 0.6, 2.6, 0.18, WHITE, 0.15)
	Kit.sparks(origin, 14, {
		color = el.Secondary,
		dir = dir,
		spread = 22,
		speed = { 40, 70 },
		life = { 0.08, 0.18 },
		size = 0.14,
		budget = budget,
	})
	-- a grey crescent curling back round the arm (the air rushing in behind the shot)
	Wind.crescent(cf * CFrame.new(0, 0, 1) * CFrame.Angles(0, 0, math.random() * math.pi), {
		size = 3.5,
		time = 0.28,
		sweep = 1.3,
		drift = -dir * 4,
		alpha = 0.4,
		budget = budget,
	})
	Common.sound("GustCast", origin)
end

-- ===== flight =====

local shells: { [BasePart]: { cone: MeshPart?, inner: MeshPart?, lod: number } } = setmetatable({}, { __mode = "k" }) :: any

function AirBlast.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the small white core at the nose (the peak of the compression)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.55,
		CFrame = cf,
		Color = WHITE,
		Transparency = 0.15,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 1.2)
	back.Parent = core
	-- the shock cone round the nose (tip forward), and a smaller white one inside it
	local cone = Mesh.clone(
		"PressureCone",
		{ Material = PLAIN, Color = Wind.AIR, Transparency = 0.45, Size = Vector3.new(2.2, 2.4, 2.2) }
	)
	local inner = Mesh.clone(
		"PressureCone",
		{ Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.7, Size = Vector3.new(1.1, 1.4, 1.1) }
	)
	shells[core] = { cone = cone, inner = inner, lod = lod }
	-- curved streaks peeling off and rushing back
	Common.emitter(back, {
		Texture = Common.Tex.Swoosh,
		Color = Common.seq(WHITE, Wind.AIR),
		LightEmission = 0.4,
		LightInfluence = 0.3,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = Common.nseq({ { 0, 1.4 }, { 1, 2.2 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
		Speed = NumberRange.new(4, 9),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(70, 70),
		Lifetime = NumberRange.new(0.14, 0.22),
		Rate = 60 * math.max(lod, 0.5),
	})
	-- the dark neighbour: a faint wake of grey dust air
	if lod > 0.3 then
		Common.emitter(
			back,
			Kit.flip("SmokeRoll", {
				Color = ColorSequence.new(el.Dark:Lerp(Wind.DUST, 0.4)),
				LightEmission = 0,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.75 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Lifetime = NumberRange.new(0.4, 0.55),
				Rate = 20,
			})
		)
	end
	-- a thin white trail inside a pale wider one (they thin toward the tail)
	local function trail(
		width: number,
		life: number,
		color: ColorSequence,
		transparency: NumberSequence,
		emission: number
	)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width / 2, 0)
		a1.Parent = core
		local t = Instance.new("Trail")
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = life
		t.FaceCamera = true
		t.LightEmission = emission
		t.LightInfluence = 1 - emission
		t.Color = color
		t.Transparency = transparency
		t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		t.Parent = core
	end
	trail(0.3, 0.12, Common.seq(WHITE, Wind.AIR), Common.nseq({ { 0, 0.1 }, { 1, 1 } }), 1)
	trail(1.6, 0.18, Common.seq(Wind.AIR, el.Primary), Common.nseq({ { 0, 0.55 }, { 1, 1 } }), 0.3)
	return core
end

function AirBlast.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local s = shells[core]
	local spin = os.clock() * 14
	if s then
		if s.cone then
			s.cone.CFrame = Mesh.up(pos - dir * 0.3, dir, spin)
		end
		if s.inner then
			s.inner.CFrame = Mesh.up(pos + dir * 0.1, dir, -spin)
		end
	end
	-- grey crescents shed behind it, and the floor combed under it when it flies low
	entry.shed = (entry.shed or 0) - dt
	if entry.shed <= 0 then
		entry.shed = if s and s.lod >= 1 then 0.07 else 0.14
		local cf = CFrame.lookAt(pos - dir * 1.5, pos - dir * 0.5) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
		Wind.crescent(
			cf,
			{ size = 3.2, time = 0.24, sweep = (math.random() - 0.5) * 3, drift = -dir * 6, alpha = 0.45 }
		)
	end
	entry.comb = (entry.comb or 0) - dt
	if entry.comb <= 0 then
		entry.comb = 0.08
		local g = Kit.findGround(pos, Vector3.yAxis, 6)
		if g then
			Wind.streaks(g.position, dir, 1, 4, { spread = 1.2, life = 0.9 })
			if math.random() < 0.5 then
				Wind.dust(g.position + Vector3.new(0, 0.4, 0), 1, Wind.dustColor(g.position), {
					Speed = NumberRange.new(2, 5),
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			end
		end
	end
end

function AirBlast.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	local s = shells[core]
	if s then
		shells[core] = nil
		if s.cone then
			s.cone:Destroy()
		end
		if s.inner then
			s.inner:Destroy()
		end
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("ParticleEmitter") then
			c.Enabled = false
		end
	end
	Common.cleanup(core, 0.8)
end

-- ===== impact =====

local function overlay(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Wind.hitBody(data.victim, entry and entry.dir, nil)
	end
end

function AirBlast.late(entry, data)
	overlay(entry, data)
end

function AirBlast.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local dir: Vector3 = (entry and entry.dir) or -normal
	if data.fizzle then -- spent: the air just lets go in a soft swirl
		Wind.crescentRing(point, dir, 3, 1.5, { size = 3, time = 0.3, alternate = true, alpha = 0.5, budget = budget })
		Wind.dust(
			point,
			2,
			Wind.DUST,
			{ Speed = NumberRange.new(2, 4), Size = Common.nseq({ { 0, 1 }, { 1, 3 } }) },
			{ budget = budget }
		)
		return
	end
	local p = point + normal * 0.3
	local _, att = Common.anchor(CFrame.lookAt(p, p + normal), 2.5)
	local onFloor = normal.Y > 0.6

	-- frame 1: the peak. A hard star, a flat white ring racing over the surface, floor light, hit overlay
	Kit.starFlash(p + normal * 0.4, el.Primary, 6, 3)
	Wind.ring(Mesh.up(p, normal, 0), 0.8, 6, 0.24, WHITE, 0.05)
	Kit.floorLight(point, el.Light, 10, 1.2, 0.35, { budget = budget })
	overlay(entry, data)
	-- +35 ms: layered blades of air bursting off the surface, streak sparks
	task.delay(0.035, function()
		local up = Mesh.up(p + normal * 0.3, normal, math.random() * 6.28)
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			Wind.blades(
				up * CFrame.Angles(0, a, 0),
				{ size = 4.5, time = 0.24, speed = 30, drag = 4, alpha = 0.15 + i * 0.1 }
			)
		end
		Kit.sparks(att, 24, {
			color = el.Secondary,
			dir = normal,
			spread = 70,
			speed = { 35, 70 },
			life = { 0.1, 0.24 },
			size = 0.16,
			budget = budget,
		})
	end)
	-- +60 ms: a pale ring, a ring of grey crescents bursting out, dust and grit
	task.delay(0.06, function()
		Wind.ring(Mesh.up(p, normal, 0), 1, 8.5, 0.4, Wind.AIR, 0.3, PLAIN)
		Wind.crescentRing(p + normal * 0.6, normal, if budget.lod >= 1 then 6 else 3, 2.6, {
			size = 4.5,
			time = 0.4,
			sweep = 1.3,
			alternate = true,
			alpha = 0.35,
			drift = normal * 4,
			budget = budget,
		})
		local dc = Wind.dustColor(point)
		Wind.dust(att, 8, dc, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(8, 16),
			Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
		}, { budget = budget })
		if budget:take("emitters", 1) > 0 then
			Wind.grit(att, math.floor(14 * budget.lod) + 2, dc)
		end
		Wind.leaves(p, normal * 14, if budget.lod >= 1 then 5 else 2, { spread = 1, up = 6, time = 1.1 })
	end)
	-- the floor combed outward in every direction
	if onFloor then
		for i = 1, (if budget.lod >= 1 then 6 else 3) do
			local a = i / 6 * math.pi * 2 + math.random() * 0.4
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			Wind.streaks(point + out * 1.5, out, 2, 4.5, { spread = 0.8, life = 1.2 })
		end
	end
	Common.sound("GustCast", point)
	Common.shake(0.2, 0.18, point, 30)
end

return AirBlast
