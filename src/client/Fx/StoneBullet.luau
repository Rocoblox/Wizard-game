-- Stone Bullet look (Earth + Bolt, Source RightHand; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   crouched, the right hand scoops low: stones tear off the floor and fly up into the palm, packing
--            into a rock of cracked plates (kit "MagmaShell" in the ground's rock colour) with a molten gold heart
--            glowing through its cracks; grit and gold specks are pulled in, a small 2-frame star at its birth.
--   release  a gold star at the hand, a cone of dust and stone chips thrown forward, a thin ring snapping out.
--   flight   the rock tumbles, its cracks glowing gold round a white-hot heart; a thin hot streak behind it, a
--            dust trail and grit falling off (the dark neighbour).
--   impact   a hard 3-frame star, the rock bursting: its plates fly out, bounce and settle (two still molten,
--            cooling), streak sparks, a dust kick, a thin shock ring, a gouge with glowing cracks along the
--            flight (floor hits), a short floor light, the struck body flashing gold. Tail: dust settling, embers.
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and Fx/Charge.luau (charge).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local StoneBullet = {}

local WHITE = Color3.new(1, 1, 1)
local SIZE = 2.8 -- studs across the flying rock (reads at the showcase distance, ~25 studs)

-- a rock shell (MagmaShell plates, else a kit rock) of `size` studs, in rock colours
local function shell(size: number, cf: CFrame, look): BasePart
	local mat, col = Earth.rockLook(look)
	local p = Mesh.clone("MagmaShell", { Material = mat, Color = col, CFrame = cf })
		or Mesh.clone("Rock1", { Material = mat, Color = col, CFrame = cf })
		or Common.part({ Shape = Enum.PartType.Ball, Material = mat, Color = col, CFrame = cf })
	p.Size = p.Size * (size / math.max(p.Size.X, p.Size.Y, p.Size.Z))
	p.CastShadow = true
	return p
end

-- ===== charge: the rock packing together in the palm =====

function StoneBullet.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local palm = Common.castPoint(char, data.spell)
	if not root or not palm then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local look = Earth.ground(root.Position, 8)
	local done = false

	local heart =
		Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.2, CFrame = CFrame.new(palm), Color = WHITE })
	local rock = shell(0.4, CFrame.new(palm), look)
	local att = Instance.new("Attachment")
	att.Parent = heart
	-- grit and gold specks pulled into the palm
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Rate = 30 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-10, -7),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local grit = Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(if look then look.color:Lerp(Color3.new(), 0.3) else Earth.SOIL),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.1 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 18 * lod,
	})
	Kit.starFlash(palm, el.Secondary, 1.6, 2, { pop = false, streak = false })

	-- stones flying up off the floor into the palm, one after another
	local nextStone = 0
	Kit.every(function(dt: number, t: number)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell) or palm
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local s = 0.4 + (SIZE * 0.7 - 0.4) * e
		local cf = CFrame.new(p) * CFrame.Angles(t * 3, t * 5, 0)
		rock.CFrame = cf
		rock.Size = rock.Size * (s / math.max(rock.Size.X, rock.Size.Y, rock.Size.Z))
		heart.CFrame = cf
		heart.Size = Vector3.one * s * 0.72
		heart.Color = WHITE:Lerp(el.Secondary, 0.3 + 0.2 * math.sin(t * 30))
		pull.Rate = (20 + 60 * k) * lod
		nextStone -= dt
		if nextStone <= 0 and t < windUp * 0.85 then
			nextStone = 0.05
			local a = math.random() * math.pi * 2
			local from = Vector3.new(
				p.X + math.cos(a) * 2.5,
				(look and look.position.Y or p.Y - 2.5) + 0.2,
				p.Z + math.sin(a) * 2.5
			)
			Mesh.rock("Rock" .. math.random(1, 4), {
				cf = CFrame.new(from) * Mesh.randomTurn(),
				scale = 0.12 + math.random() * 0.1,
				vel = (p - from) / 0.16,
				spin = Vector3.new(6, 8, 3),
				time = 0.16,
				hold = 0.85,
			}, look)
		end
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		pull.Enabled = false
		grit.Enabled = false
		heart.Transparency = 1
		Common.cleanup(heart, 0.6)
		if cancelled then
			-- the rock falls apart out of the hand
			Earth.drop(rock, Vector3.new(0, 2, 0), { rest = 0.4, sink = 0.3 })
			Kit.flipBurst(
				rock.Position,
				"DustBurst",
				3,
				Earth.dustProps({
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
					Speed = NumberRange.new(1, 3),
					Lifetime = NumberRange.new(0.6, 0.9),
				}),
				{ lod = lod }
			)
			Common.sound("CastFizzle", palm)
		else
			rock:Destroy() -- the flying rock takes over on the same frame (make)
		end
	end
	return handle
end

-- ===== release =====

function StoneBullet.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 2)
	Kit.starFlash(origin, el.Primary, 4.5, 2)
	Kit.flipBurst(
		att,
		"DustBurst",
		Kit.budget.count(5, lod),
		Earth.dustProps({
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(10, 20),
			Drag = 5,
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		{ lod = lod }
	)
	Kit.sparks(att, 12, { el = el, dir = dir, spread = 25, speed = { 35, 65 }, life = { 0.1, 0.2 }, lod = lod })
	Common.rocks(att, Kit.budget.count(6, lod), Earth.ROCK, {
		Speed = NumberRange.new(10, 18),
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Front,
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.15,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

function StoneBullet.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	-- the molten heart (the projectile part); the rock shell rides on it
	local core =
		Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * SIZE * 0.74, CFrame = cf, Color = el.Secondary })
	local rock = shell(SIZE, cf, nil)
	rock.Name = "Shell"
	rock.Parent = core
	Common.part({
		Name = "Inner",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 0.4,
		CFrame = cf,
		Color = WHITE,
		Parent = core,
	})
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, SIZE * 0.4)
	back.Parent = core
	-- a thin hot streak behind it
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.45, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.45, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.18
	-- a small warm glow it carries (modest, no shadows), so it reads at a distance and lights the floor it passes
	local glow = Instance.new("PointLight")
	glow.Color = el.Light
	glow.Range = 10
	glow.Brightness = 1.2
	glow.Shadows = false
	glow.Parent = core
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.Color = Common.seq(el.Core, el.Secondary, el.Light)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	trail.Parent = core
	-- the dust trail (the dark neighbour) and grit falling off it
	Common.emitter(
		back,
		Earth.dustProps({
			Color = ColorSequence.new(Earth.DUST:Lerp(Earth.SOIL, 0.35)),
			Rate = 26 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(1, 3),
			Drag = 2,
			Size = Common.nseq({ { 0, 0.9 }, { 1, 2.8 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 0.5, 0.75 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.7),
		})
	)
	Common.emitter(back, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(Earth.SOIL),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.12 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.4, 0.6),
		Rate = 22 * lod,
	})
	-- hot sparks spitting out of the cracks
	Common.emitter(back, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Rate = 25 * lod,
		Color = Common.seq(el.Core, el.Secondary, el.Light),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2,
		Acceleration = Vector3.new(0, -26, 0),
		Lifetime = NumberRange.new(0.25, 0.45),
	})
	return core
end

function StoneBullet.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local t = os.clock()
	local cf = CFrame.lookAt(pos, pos + dir)
	entry.core.CFrame = cf
	local rock = entry.core:FindFirstChild("Shell") :: BasePart?
	if rock then
		rock.CFrame = cf * CFrame.Angles(t * 9, t * 5, t * 3) -- it tumbles
	end
	local inner = entry.core:FindFirstChild("Inner") :: BasePart?
	if inner then
		inner.CFrame = cf
	end
	entry.core.Color = entry.el.Secondary:Lerp(entry.el.Light, 0.5 + 0.5 * math.sin(t * 25))
end

function StoneBullet.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("Trail") or c:IsA("PointLight") then
			c.Enabled = false
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Secondary)
	end
end

function StoneBullet.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function StoneBullet.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local dir: Vector3 = (entry and entry.dir) or -normal
	local look = Earth.ground(point + Vector3.new(0, 1, 0), 5)

	if data.fizzle then -- dropped at the end of its range: it crumbles in the air
		Kit.starFlash(point, el.Secondary, 2, 2, { pop = false, streak = false })
		Earth.debris(point, Vector3.yAxis, 4, {
			look = look,
			size = { 0.4, 0.8 },
			up = { 2, 8 },
			speed = { 3, 8 },
			hot = 1,
			el = el,
			rest = 0.6,
			budget = budget,
		})
		Kit.flipBurst(
			point,
			"DustBurst",
			3,
			Earth.dustProps({
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Speed = NumberRange.new(1, 3),
				Lifetime = NumberRange.new(0.7, 1),
			}),
			{ budget = budget }
		)
		return
	end

	local center = point + normal * 0.6
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	-- frame one: the hard star, the floor light, the overlay
	Kit.starFlash(center, el.Primary, 8, 3)
	Kit.floorLight(point, el.Light, 11, 2, 0.45, { budget = budget })
	overlay(entry, data, el)
	-- the rock bursts: plates fly out (two still molten), dust kicks up
	Earth.debris(point, normal, 7, {
		look = look,
		size = { 0.45, 1 },
		dir = -dir,
		speed = { 8, 18 },
		up = { 14, 28 },
		hot = 2,
		el = el,
		dust = true,
		budget = budget,
	})
	Earth.dustColumn(point, normal, 1.6, { count = 7, spread = 55, budget = budget })
	-- +35 ms: streak sparks; +60 ms: a thin shock ring
	task.delay(0.035, function()
		Kit.sparks(att, 26, {
			el = el,
			dir = normal,
			spread = 60,
			speed = { 40, 80 },
			life = { 0.15, 0.35 },
			gravity = 60,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.12, normal),
			scale = Vector3.new(0.8, 4, 0.8),
			grow = Vector3.new(4.5, 0.15, 4.5),
			time = 0.26,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
	end)
	-- the ground: a gouge along the flight with cracks cooling white -> gold -> ember (floor hits)
	if normal.Y > 0.6 and not data.victim then
		Kit.groundMark(
			"gouge",
			point,
			normal,
			6,
			{ el = el, dark = Earth.ASH, dir = dir, coolTime = 2, budget = budget }
		)
	elseif data.victim and look then
		Earth.cracksOut(look.position, 3, 3, el, 0.15, { cool = 1, life = 2, width = 0.12 })
	end
	Common.sound("BodyLand", point)
	Common.sound("WallBreak", point)
	Common.shake(0.35, 0.18, point, 35)
end

return StoneBullet
