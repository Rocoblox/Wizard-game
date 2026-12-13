-- Arcane Bolt look (the starter bolt, Source "RightHand"; Phase C 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, fighter reel: blue-white energy, thin rings, crescents).
--
-- In plain words, phase by phase:
--   charge   a white-hot spark is born on the open right palm: it swells into a small star of arcane light in a
--            cyan skin, two thin rings (white and cyan, one gold) spin round it and tighten, streak sparks are
--            pulled in, tiny arcs snap off it, a navy wisp curls up, a small light on the floor; a star glint
--            just before the throw (Arcane.palmCharge).
--   release  a star flash at the palm, a thin ring snapping out along the throw, two thin crescents flaring
--            either side of the hand, streak sparks thrown forward and a navy puff left behind.
--   flight   a small white-hot core with a needle-thin white streak behind it inside a cyan glow, a white and a
--            blue trail, two thin rings spinning round it (a little gyroscope), sparks peeling off, navy smoke.
--   impact   a 3-frame star and a spike crown, an electric splash, two thin crescents crossing in an X, streak
--            sparks, a thin ring racing over the surface with a dark twin, the struck body flashing cyan, a small
--            gouge with glowing cracks on the floor, navy smoke and a short tail of cyan embers.
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local ArcaneBolt = {}

local WHITE = Arcane.WHITE

-- ===== charge =====

function ArcaneBolt.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, { size = 0.32, rings = 2, cage = 1.3 })
end

-- ===== release =====

function ArcaneBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local _, att = Common.anchor(cf, 1.2)
	Kit.starFlash(origin, el.Secondary, 4, 2)
	-- a thin ring snapping out round the hand along the throw (fades by thinning)
	Arcane.ring(Mesh.up(origin, dir), 0.4, 2.2, 0.16, WHITE, { thick = 2 })
	-- two thin crescents flaring either side of the palm
	for i = -1, 1, 2 do
		Kit.slash(cf * CFrame.new(i * 0.5, 0, -0.6) * CFrame.Angles(0, 0, i * 0.4) * CFrame.Angles(math.pi / 2, 0, 0), {
			el = el,
			color = el.Secondary,
			size = 2.2,
			time = 0.14,
			hold = 0.1,
			sweep = i * 0.6,
			darkCopy = false,
		})
	end
	Kit.sparks(
		att,
		14,
		{ el = el, color = el.Secondary, dir = dir, spread = 22, speed = { 40, 70 }, life = { 0.1, 0.2 }, lod = lod }
	)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		Arcane.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.7 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Common.sound("BoltCast", origin)
end

-- ===== flight =====

function ArcaneBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the white-hot core
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.7,
		CFrame = cf,
		Color = el.Core,
	})
	Common.part({ -- a tight cyan skin (found by name in step)
		Name = "Skin",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.15,
		CFrame = cf,
		Color = el.Secondary,
		Transparency = 0.55,
		Parent = core,
	})
	-- the needle-thin white streak just behind the core (white inside a cyan copy): the bolt reads as a dart
	local needle = Arcane.neon("Needle", WHITE, 0)
	local needleRim = Arcane.neon("Needle", el.Secondary, 0.55)
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 0.5)
	back.Parent = core

	-- glow halo (painted glow, Roblox bloom is weak)
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 26,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(3.2),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	-- streak sparks peeling off behind
	Common.emitter(back, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.8 } }),
		Rate = 55 * lod,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
		Speed = NumberRange.new(5, 14),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 4,
		Lifetime = NumberRange.new(0.15, 0.3),
	})
	-- the dark neighbour: a thin navy smoke tail
	if lod > 0.3 then
		Common.emitter(
			back,
			Arcane.smoke(el.Dark, {
				Rate = 30,
				Speed = NumberRange.new(0.3, 1),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
	end
	-- a thin white trail and a wider blue one (both thin to nothing)
	local function trail(width: number, life: number, color: ColorSequence, transparency: NumberSequence)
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
		t.LightEmission = 1
		t.Brightness = 2
		t.Color = color
		t.Transparency = transparency
		t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		t.Parent = core
	end
	trail(0.4, 0.12, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(1.3, 0.2, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
	-- two thin rings spinning round it (a small gyroscope)
	if lod >= 0.5 then
		Arcane.gyro({
			count = 2,
			colors = { WHITE, el.Secondary },
			radius = 0.85,
			alpha = 0.15,
			spin = 14,
			centre = function()
				return if core.Parent and core.Transparency < 1 then core.Position else nil
			end,
		})
	end
	if lod > 0.3 then
		Common.light(core, el.Light, 9, 1.1)
	end
	-- keep the needle parts with the core (Bolt keeps only `core`): placed by step, destroyed with it
	for _, p in ipairs({ needle, needleRim }) do
		if p then
			p.Transparency = 1 -- shown by step once there is room behind the core
			p:SetAttribute("Alpha", if p == needle then 0 else 0.55)
			p.Parent = core
		end
	end
	return core
end

function ArcaneBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, os.clock() * 10)
	local core = entry.core
	core.CFrame = cf
	local skin = core:FindFirstChild("Skin") :: BasePart?
	if skin then
		skin.CFrame = cf
	end
	-- the needle: from the core back 3 studs (shorter right after the throw so it never pokes into the hand)
	local len = math.min(3, ((entry.origin or pos) - pos).Magnitude)
	if len > 0.1 then
		local mid = pos - dir * (len / 2 + 0.2)
		for _, c in ipairs(core:GetChildren()) do
			if c:IsA("MeshPart") then
				local alpha = c:GetAttribute("Alpha") or 0
				local w = if alpha > 0.3 then 0.5 else 0.18
				c.Size = Vector3.new(w, len, w)
				c.CFrame = Mesh.along(mid, dir)
				c.Transparency = alpha
			end
		end
	end
end

function ArcaneBolt.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 0.8)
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

function ArcaneBolt.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function ArcaneBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local dir: Vector3 = (entry and entry.dir) or -normal

	if data.fizzle then -- spent at the end of its range: a small star and a few sparks
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false })
		Kit.sparks(
			point,
			10,
			{ el = el, color = el.Secondary, speed = { 10, 24 }, life = { 0.15, 0.3 }, budget = budget }
		)
		Kit.flipBurst(
			point,
			"SmokeRoll",
			2,
			Arcane.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 2),
				Lifetime = NumberRange.new(0.6, 0.8),
			}),
			{ budget = budget }
		)
		return
	end

	local center = point + normal * 0.6
	local onFloor = normal.Y > 0.6 and not data.victim
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 2.5)

	-- frame 1: the peak. A hard star and a spike crown cut after 3 frames, a white shell bursting
	Kit.starFlash(center, el.Secondary, 8, 3)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 1.6, time = 0.05, cut = true, dark = false }, el)
	Mesh.energy("Blob", {
		cf = Mesh.up(center, normal),
		scale = 0.5,
		grow = 2.4,
		time = 0.14,
		hold = 0,
		alpha = { 0.1, 1 },
		dark = false,
	}, el)
	Kit.floorLight(point, el.Light, 12, 2.2, 0.4, { budget = budget })
	overlay(entry, data, el)
	Common.sound("BoltImpact", point)
	Common.shake(0.25, 0.18, point, 30)

	-- +35 ms: the electric splash and the crossed crescents
	task.delay(0.035, function()
		Kit.flipBurst(att, "ElectricSplash", 2, {
			Color = Common.seq(WHITE, el.Secondary),
			Size = Common.nseq({ { 0, 4 }, { 1, 6 } }),
			Lifetime = NumberRange.new(0.1, 0.13),
			Speed = NumberRange.new(0),
			Brightness = 3,
			ZOffset = 1,
		}, { budget = budget })
		Arcane.crossSlash(center, -dir, el, 4)
	end)
	-- +60 ms: streak sparks, a thin ring over the surface with a dark twin
	task.delay(0.06, function()
		Kit.sparks(center, 30, {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 75,
			speed = { 35, 75 },
			life = { 0.15, 0.35 },
			gravity = 40,
			budget = budget,
		})
		local cf = Mesh.up(point + normal * 0.1, normal)
		Arcane.ring(cf, 0.5, 4.5, 0.28, el.Secondary, { thick = 1.5 })
		Arcane.ring(cf, 0.55, 4.7, 0.28, el.Dark, { thick = 1.5, alpha = 0.4, material = Enum.Material.SmoothPlastic })
	end)
	-- the dark neighbour: navy smoke rolling off the hit
	task.delay(0.1, function()
		Kit.flipBurst(
			att,
			"SmokeRoll",
			4,
			Arcane.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(60, 60),
				Speed = NumberRange.new(3, 7),
				Drag = 2,
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
				ZOffset = -1,
			}),
			{ budget = budget }
		)
	end)
	-- the floor keeps a small gouge with cracks cooling white -> blue -> navy
	if onFloor then
		Kit.groundMark("gouge", point, normal, 4, { el = el, dir = dir, budget = budget, coolTime = 1.4 })
	end
	-- the tail: a few cyan embers drifting off
	task.delay(0.15, function()
		Kit.flipBurst(
			att,
			"EmberSpecks",
			12,
			Arcane.embers(el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(60, 60),
				Speed = NumberRange.new(3, 8),
				Drag = 1.5,
				Acceleration = Vector3.new(0, 2, 0),
				Lifetime = NumberRange.new(0.7, 1.3),
			}),
			{ budget = budget }
		)
	end)
end

return ArcaneBolt
