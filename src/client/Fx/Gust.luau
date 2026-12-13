-- Wind Gust look (Push, Source "BothHands"; Phase C rebuild to the reel look, VFX_OVERHAUL_PLAN.md section 1).
-- Wind is invisible: it reads through thin pale crescents, compressed-air fronts and what it carries.
--
-- In plain words, phase by phase:
--   charge   (WindUp 0.3 s, Charge.start -> Gust.charge) the air is gathered between the two palms: wind ribbons
--            (white core, pale rim) circle the hands and tighten, pale streaks and grit are sucked in from all
--            round, a few leaves lift off the floor and spiral in, and a small white glint warns of the release.
--   release  full size on frame one: a 2-frame star at the hands, a compressed-air shock cone snapping off the
--            palms, three layered razor crescents of air racing out (35 ms apart), grey wind crescents sweeping
--            through the cone and thinning out, thin rings rushing ahead, white-to-teal streak sparks, a short
--            floor light, and the spiral wind ribbons.
--   carried  dust torn off the floor (DustBurst, the dark neighbour), grit, leaves swept along the cone, and the
--            ground combed: thin pale streaks drawn along the floor in the gust's direction.
--   hit      (BodyHit) the body flashes storm teal, two crescents wrap round it, streak sparks blow past.
--   tail     0.5-1.2 s: the crescents thin away, dust settles, leaves tumble down, the combed streaks fade.
--
-- Gust.streak(...) (the spiral ribbon) is also used by Block.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)

local Gust = {}

local WHITE = Color3.new(1, 1, 1)

-- One spiralling streak with a ribbon trail, flying from the caster to the end of the cone.
local function streak(origin: Vector3, dir: Vector3, el, range: number, delay: number, phase: number, spread: number)
	task.delay(delay, function()
		local right = dir:Cross(Vector3.yAxis)
		right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
		local up = right:Cross(dir).Unit
		local mover = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin) })
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.06, 0)
		a0.Parent = mover
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.06, 0)
		a1.Parent = mover
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.26
		trail.FaceCamera = true
		trail.LightEmission = 0.7
		trail.Color = Common.seq(WHITE, el.Secondary, el.Primary)
		trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
		trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } }) -- thins toward the tail
		trail.Parent = mover
		local duration = 0.36
		local t = 0
		local conn
		conn = RunService.RenderStepped:Connect(function(dt)
			t += dt
			local k = math.min(t / duration, 1)
			local eased = 1 - (1 - k) ^ 2
			local radius = 0.6 + eased * spread
			local angle = phase + eased * math.pi * 3
			local p = origin + dir * (eased * range) + (right * math.cos(angle) + up * math.sin(angle) * 0.6) * radius
			mover.CFrame = CFrame.new(p)
			if k >= 1 then
				conn:Disconnect()
				Common.cleanup(mover, 0.25)
			end
		end)
	end)
end
Gust.streak = streak -- also used by Block's wind push (W-031)

-- ===== charge: the air gathered between the palms =====

function Gust.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p0 = Common.castPoint(char, data.spell)
	if not root or not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false

	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 4
	-- pale streaks sucked in from all round (curved air streaks, then thin hard streaks near the end)
	local pull = Common.emitter(holder, {
		Texture = Common.Tex.Swoosh,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rate = 40 * lod,
		Color = Common.seq(WHITE, Wind.AIR),
		LightEmission = 0.35,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, 1.4 }, { 1, 0.4 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.4 }, { 1, 0.9 } }),
		Speed = NumberRange.new(-14, -9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2, 0.26),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local needles = Common.emitter(holder, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 2 } }),
		Rate = 0,
		Color = Common.seq(WHITE, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-16, -12),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	needles.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	-- grit lifted off the floor round the feet and drawn up toward the hands
	local look = Kit.findGround(root.Position, Vector3.yAxis, 6)
	local floorY = if look and look.position then look.position.Y else root.Position.Y - 3
	local _, feet = Common.anchor(
		CFrame.lookAt(Vector3.new(p0.X, floorY + 0.2, p0.Z), Vector3.new(p0.X, floorY + 3, p0.Z)),
		windUp + 2
	)
	local dustColor = Wind.dustColor(root.Position)
	local grit = Common.emitter(feet, {
		Texture = Common.Tex.Specs,
		Rate = 30 * lod,
		Color = ColorSequence.new(dustColor:Lerp(el.Dark, 0.5)),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.08 } }),
		Speed = NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(35, 35),
		Lifetime = NumberRange.new(0.3, 0.45),
	})
	local vortex = Wind.vortex({ n = if lod >= 1 then 4 else 2, life = windUp + 2 })
	Wind.leaves(
		p0 + Vector3.new(0, -2, 0),
		Vector3.new(0, 6, 0),
		3,
		{ spread = 0.8, up = 3, time = windUp + 0.2, scatter = 2.5, lod = lod }
	)
	Kit.starFlash(p0, el.Primary, 1.4, 2, { pop = false, streak = false })
	Common.sound("GustCast", holder)

	local glinted = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not char.Parent then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell) or p0
		holder.CFrame = CFrame.new(p)
		vortex.update(p, 1.8 - 0.9 * k, 9 + 12 * k, 1.2, 0)
		needles.Rate = (if k > 0.5 then 60 else 0) * lod
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(att, WHITE, 2, 2, { pop = false })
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
		needles.Enabled = false
		grit.Enabled = false
		pull:Clear()
		vortex.stop()
		if cancelled then -- the air just lets go: a soft puff and the grit drops
			Wind.dust(
				holder.Position,
				3,
				dustColor,
				{ Speed = NumberRange.new(2, 5), Size = Common.nseq({ { 0, 1 }, { 1, 3 } }) }
			)
			Common.sound("CastFizzle", holder.Position)
		end
		Common.cleanup(holder, 0.5)
	end
	return handle
end

-- ===== release =====

function Gust.cast(data)
	local char = data.caster
	local el, spell = Common.element(data.spell)
	Common.afterCharge(char, spell.WindUp, function()
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local p = Common.castPoint(char, data.spell) or (root and root.Position + data.dir * 2)
		if not p then
			return
		end
		Gust.blast(p, data.dir, el, spell, char)
	end)
end

function Gust.blast(origin: Vector3, dir: Vector3, el, spell, caster: Instance?)
	local range = spell.Range
	local half = math.rad(spell.ConeAngle / 2)
	local spread = math.tan(half) * range * 0.55
	local budget = Kit.budget.new(origin, Kit.isMine(caster, nil))
	local lod = budget.lod
	local look = CFrame.lookAt(origin, origin + dir)
	local _, att = Common.anchor(look, 2.5)
	local flat = Wind.flat(dir)

	-- frame 1: the peak. A small white star, the shock cone snapping off the palms, a floor light
	Wind.peak(origin, 4, 2, budget)
	Wind.cone(origin + dir * 0.6, dir, { size = 5, time = 0.18, alpha = 0.35, speed = 30, white = true })
	-- the layered blades of compressed air racing out (hand-off every 35 ms)
	for i = 0, 2 do
		task.delay(i * 0.035, function()
			local roll = (i - 1) * 0.35 -- level, then tilted one way and the other
			Wind.blades(look * CFrame.new(0, 0, -1 - i) * CFrame.Angles(0, 0, roll), {
				size = 5 + i * 1.6,
				time = 0.26 + i * 0.03,
				speed = range * 2.6,
				drag = 2.8,
				alpha = 0.1 + i * 0.12,
			})
		end)
	end
	-- +35 ms: streak sparks through the cone
	task.delay(0.035, function()
		Kit.sparks(att, 26, {
			color = Wind.AIR,
			dir = dir,
			spread = spell.ConeAngle * 0.45,
			speed = { range * 2.4, range * 3.6 },
			life = { 0.12, 0.26 },
			size = 0.16,
			stretch = 3.4,
			drag = 4,
			budget = budget,
		})
	end)
	-- +60 ms on: grey wind crescents sweeping through the cone, thinning out as they go
	local n = if lod >= 1 then 7 elseif lod >= 0.5 then 4 else 2
	for i = 1, n do
		task.delay(0.05 + (i - 1) * 0.03, function()
			local yaw = (math.random() - 0.5) * half * 1.4
			local roll = (math.random() - 0.5) * 1.6 + (if i % 2 == 0 then math.pi else 0)
			local d = (look * CFrame.Angles(0, yaw, 0)).LookVector
			local cf = CFrame.lookAt(origin + d * (2 + i * 0.8), origin + d * (3 + i * 0.8)) * CFrame.Angles(0, 0, roll)
			Wind.crescent(cf, {
				size = 6 + i * 1.1,
				time = 0.4 + math.random() * 0.2,
				sweep = (if i % 2 == 0 then 1 else -1) * (0.8 + math.random() * 0.5),
				drift = d * range * 1.6,
				drag = 2.4,
				alpha = 0.3 + 0.05 * i,
				core = i <= 2,
				budget = budget,
				minor = i > 3,
			})
		end)
	end
	-- thin rings rushing ahead, facing the way they travel
	for i = 0, 2 do
		task.delay(0.02 + i * 0.05, function()
			local c = origin + dir * (2.5 + i * 3)
			Wind.ring(
				Mesh.up(c, dir, 0),
				1 + i,
				4 + i * 2.2,
				0.28 + i * 0.05,
				if i == 0 then WHITE else Wind.AIR,
				0.2 + i * 0.15
			)
		end)
	end
	-- the spiral wind ribbons
	for i = 1, (if lod >= 1 then 8 elseif lod >= 0.5 then 4 else 2) do
		streak(
			origin,
			dir,
			el,
			range * (0.8 + math.random() * 0.25),
			(i - 1) * 0.02,
			i * 0.78,
			spread * (0.4 + math.random() * 0.6)
		)
	end

	-- what it carries: dust torn off the floor, grit, leaves, and the floor combed in its direction
	local ground = Kit.findGround(origin, Vector3.yAxis, 8)
	local gpos: Vector3? = ground and ground.position
	if gpos then
		local dc = Wind.dustColor(gpos)
		local _, gatt =
			Common.anchor(CFrame.lookAt(gpos + Vector3.new(0, 0.6, 0), gpos + Vector3.new(0, 0.7, 0) + flat), 2.5)
		Wind.dust(gatt, 12, dc, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(spell.ConeAngle / 2, 8),
			Speed = NumberRange.new(range * 1.1, range * 1.9),
			Drag = 3.2,
			Size = Common.nseq({ { 0, 2 }, { 1, 7 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		}, { budget = budget })
		if budget:take("emitters", 1) > 0 then
			Wind.grit(gatt, math.floor(16 * lod) + 2, dc, {
				SpreadAngle = Vector2.new(spell.ConeAngle / 2, 18),
				Speed = NumberRange.new(range * 1.2, range * 2),
				Acceleration = Vector3.new(0, -25, 0),
			})
		end
		Wind.streaks(
			gpos + flat * 2,
			flat,
			if lod >= 1 then 10 else 5,
			range * 0.55,
			{ spread = spread * 0.6, life = 1.3 }
		)
	end
	Wind.leaves(
		origin + dir * 2,
		dir * range * 1.4,
		if lod >= 1 then 7 else 3,
		{ spread = 0.35, up = 5, time = 1.1, drag = 2.2 }
	)
	Common.sound("GustCast", origin)
	Common.shake(0.25, 0.2, origin, 30)
end

-- A body the gust hit (BodyHit): storm-teal overlay, crescents wrapping round it, sparks blowing past.
-- data (optional, if Fx/init passes it): { victim, dir, caster }; without it the body is found at the point.
function Gust.hit(point: Vector3, _el, data: any?)
	local victim = (data and data.victim) or Wind.bodyAt(point, 4)
	local dir = data and data.dir
	if not dir and victim then
		local r = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		dir = r and r.CFrame.LookVector * -1
	end
	Wind.hitBody(victim, dir, Kit.budget.new(point, Kit.isMine(nil, victim)))
end

return Gust
