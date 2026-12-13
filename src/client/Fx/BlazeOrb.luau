-- Blaze Orb look (Fire + Orb, Source "RightHand"; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). A big, slow ball of molten rock: a dark cracked crust
-- (Blender "MagmaShell") round a white-orange molten heart glowing through the cracks. Not the Fireball (a
-- rolling ball of flame) and not the Arcane Orb.
--
-- In plain words, phase by phase:
--   charge   a lump of magma forms in the open right palm: a 2-frame spark, then a white-hot drop that swells,
--            its dark crust closing round it while flames lick up off it, streak sparks are sucked in, lava
--            drips off the hand, a soot wisp rises and a small warm light glows under the hand.
--   release  a star flash, a cone of fire and streak sparks thrown forward, a thin ring snapping out, a dark puff.
--   flight   the full-size crust (full size on frame one) tumbling slowly round its glowing heart: lazy flames and
--            a dark smoke tail rolling off it, glowing lava drops falling off it that burn small spots below,
--            streak sparks shed behind it and a modest, flickering firelight.
--   impact   a hard 3-frame star, a spiky fire crown (SpikeBurst) and a ring of thin flame blades bursting up
--            (Blender "FlameCrown"), the big fire blast flipbook, streak sparks, a thin shock ring out to the blast
--            radius, the crust breaking into curved plates (Blender "CrustPlate") and molten chunks that cool to
--            dark as they fly, a dark smoke column, a magma burn with a crusted lava pool (glowing cracks) that cools to near-black,
--            a short floor light, every body in the blast flashing fire orange, then a 1-2 s tail of small
--            flames and embers.
--
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and BlazeOrb.charge for
-- Fx/Charge.luau.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local BlazeOrb = {}

local CRUST = Color3.fromRGB(46, 38, 34)
local CRUST_LOOK = { color = CRUST, material = Enum.Material.Basalt }
local SIZE = 3.4 -- studs across the crust in flight
local HEART = Color3.fromRGB(215, 80, 15) -- deep orange: glows in the cracks, no white bloom over the crust
local HEART_HOT = Color3.fromRGB(255, 150, 50)

local crusts: { [BasePart]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any

local function groundBelow(caster: Instance?, pos: Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder, caster :: any }
	return workspace:Raycast(pos, Vector3.new(0, -14, 0), params)
end

-- the ball's centre on the open right palm (R15: the palm faces the hand's -X), else the spell's Source point
local function palmBall(char: Model, radius: number): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local out = (-cf.RightVector + Vector3.yAxis * 0.8).Unit
		return cf.Position - cf.UpVector * 0.15 + out * (hand.Size.X * 0.5 + radius)
	end
	return Common.castPoint(char, "BlazeOrb")
end

-- the crust: one cracked shell mesh, or (no mesh) a few dark rocks packed round the heart
local function makeCrust(core: BasePart, size: number, cf: CFrame)
	local pieces = {}
	local shell = Mesh.clone("MagmaShell", {
		Size = Vector3.one * size,
		Color = CRUST,
		Material = Enum.Material.Basalt,
		CFrame = cf,
	})
	if shell then
		shell:SetAttribute("Off", CFrame.identity)
		table.insert(pieces, shell)
	else
		local n = 10
		for i = 1, n do
			local y = 1 - (i - 0.5) / n * 2
			local rr = math.sqrt(1 - y * y)
			local a = i * 2.4
			local d = Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
			local r = Mesh.clone("Rock" .. (i % 4 + 1), {
				Size = Vector3.one * size * 0.44,
				Color = CRUST,
				Material = Enum.Material.Basalt,
			})
			if r then
				r:SetAttribute("Off", CFrame.lookAt(d * size * 0.42, d * size))
				table.insert(pieces, r)
			end
		end
	end
	crusts[core] = pieces
	return pieces
end

local function placeCrust(core: BasePart, cf: CFrame, scale: number?)
	for _, p in ipairs(crusts[core] or {}) do
		local off = p:GetAttribute("Off") :: CFrame
		if scale then
			off = off - off.Position + off.Position * scale
		end
		p.CFrame = cf * off
	end
end

-- ===== charge: the magma forming in the open palm =====

local R0, R1 = 0.15, 0.7 -- ball radius at the start / end of the charge

function BlazeOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(char:GetPivot().Position, Kit.isMine(char, nil))
	local pos0 = palmBall(char, R0)
	if not pos0 then
		return nil
	end
	local t0 = os.clock()
	local done = false

	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R0 * 1.6,
		CFrame = CFrame.new(pos0),
		Color = el.Core,
	})
	makeCrust(heart, R0 * 2, CFrame.new(pos0))
	for _, p in ipairs(crusts[heart] or {}) do
		p.Transparency = 1 -- the crust closes in during the second half of the charge
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	local up = Instance.new("Attachment")
	up.Parent = heart

	-- flames licking up off it, a hot inner glow, lava drips off the hand, sparks pulled in, a soot wisp
	local flames = Common.emitter(
		up,
		Flame.loop({
			Rate = 22,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.2 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			Rotation = NumberRange.new(-10, 10),
			RotSpeed = NumberRange.new(0),
			LightEmission = 0.4,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(1),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	local drips = Common.emitter(
		att,
		Flame.embers(el, {
			Rate = 10 * lod,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0.1 } }),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -50, 0),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	local pull = Common.emitter(
		att,
		Flame.streaks(el, {
			Rate = 30 * lod,
			Color = Flame.HOT,
			Size = Common.nseq({ { 0, 0.12 }, { 1, 0.03 } }),
			Speed = NumberRange.new(-12, -8),
			Drag = 0,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.14),
			LockedToPart = true,
		})
	)
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		up,
		Flame.smoke(el.Dark, {
			Rate = if lod > 0.3 then 12 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	local light: PointLight? = if lod > 0.3 then Common.light(heart, el.Light, 4, 0.2) else nil
	Kit.starFlash(pos0, el.Secondary, 1.8, 2, { pop = false, streak = false })
	Common.sound("FlameCast", heart)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not char.Parent then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = R0 + (R1 - R0) * e
		local p = palmBall(char, r)
		if not p then
			return
		end
		local flicker = 1 + (math.random() - 0.5) * 0.1
		local cf = CFrame.new(p) * CFrame.Angles(os.clock() * 1.3, os.clock() * 0.9, 0)
		heart.CFrame = cf
		heart.Size = Vector3.one * r * 1.6 * flicker
		heart.Color = el.Core:Lerp(HEART_HOT, math.clamp(k * 1.4 - 0.2, 0, 1))
		-- the crust closes in over the second half: pieces appear, then darken over the glow
		local crustK = math.clamp((k - 0.35) / 0.5, 0, 1)
		for _, c in ipairs(crusts[heart] or {}) do
			c.Size = Vector3.one * r * 2 * (1.25 - 0.25 * crustK) * (if c.Name == "MagmaShell" then 1 else 0.44)
			c.Transparency = if crustK <= 0 then 1 else 0.6 * (1 - crustK)
			c.Color = HEART_HOT:Lerp(CRUST, crustK)
		end
		placeCrust(heart, cf, if crusts[heart] and #crusts[heart] > 1 then r / R0 else nil)
		glow.Size = NumberSequence.new(r * 4)
		flames.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 0.4 } })
		pull.Rate = (25 + 60 * k) * lod
		up.WorldCFrame = CFrame.new(p + Vector3.new(0, r * 0.7, 0))
		if light then
			light.Range = 4 + 4 * e
			light.Brightness = (0.2 + 0.8 * e) * flicker
		end
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d ~= drips and d ~= wisp then
					d:Clear()
				end
			end
		end
		for _, c in ipairs(crusts[heart] or {}) do
			c:Destroy()
		end
		crusts[heart] = nil
		heart.Transparency = 1
		if light then
			light.Enabled = false
		end
		Common.cleanup(heart, 1)
		if cancelled then -- the magma cracks and spills out of the hand
			Kit.sparks(p, 12, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Common.burst(
				att,
				6,
				Flame.embers(el, {
					Speed = NumberRange.new(2, 5),
					Acceleration = Vector3.new(0, -50, 0),
					Lifetime = NumberRange.new(0.4, 0.6),
				})
			)
			Common.burst(
				att,
				3,
				Flame.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.7 }, { 1, 2.4 } }),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function BlazeOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local _, att = Common.anchor(cf, 1.6)
	Kit.starFlash(origin, el.Primary, 6, 2)
	Common.burst(
		att,
		Kit.budget.count(6, lod),
		Flame.fire({
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(28, 28),
			Speed = NumberRange.new(10, 20),
			Drag = 6,
			Size = Common.nseq({ { 0, 2 }, { 1, 3.4 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.4),
			LightEmission = 0.45,
		})
	)
	Kit.sparks(att, 16, { el = el, dir = dir, spread = 30, speed = { 35, 65 }, life = { 0.12, 0.25 }, lod = lod })
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(1, 3, 1),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.18,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		Flame.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 3.2 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 0.9),
		})
	)
	Common.sound("OrbCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight =====

function BlazeOrb.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the molten heart
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * (SIZE * 0.82),
		CFrame = cf,
		Color = HEART,
	})
	makeCrust(core, SIZE, cf)
	local att = Instance.new("Attachment")
	att.Parent = core
	local top = Instance.new("Attachment") -- emits straight up / back whatever the tumble does (set in step)
	top.Name = "Top"
	top.Parent = core
	local back = Instance.new("Attachment")
	back.Name = "Back"
	back.Parent = core

	-- 1. lazy flames rolling up off the top
	Common.emitter(
		top,
		Flame.fire({
			Rate = 26,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 9, 0),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.8 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	-- 2. the hot glow bleeding out of the cracks
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 22,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(SIZE * 1.6),
		Transparency = Common.nseq({ { 0, 0.62 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	-- 3. the dark smoke tail (the dark neighbour)
	if lod > 0.3 then
		Common.emitter(
			back,
			Flame.smoke(el.Dark, {
				Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
				Rate = 26,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(1, 2),
				Acceleration = Vector3.new(0, 5, 0),
				Size = Common.nseq({ { 0, 1.8 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.9, 1.3),
				ZOffset = -1,
			})
		)
	end
	-- 4. glowing drops of lava dripping off, and streak sparks shed behind
	Common.emitter(
		att,
		Flame.embers(el, {
			Rate = 18 * math.max(lod, 0.5),
			Size = Common.nseq({ { 0, 0.32 }, { 1, 0.18 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(0, -60, 0),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Common.emitter(
		back,
		Flame.streaks(el, {
			Rate = 30 * lod,
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -24, 0),
			Lifetime = NumberRange.new(0.3, 0.55),
		})
	)
	-- 5. its firelight, modest and flickering (bodies must not wash out)
	if lod > 0.3 then
		local light = Common.light(core, el.Light, 10, 1)
		task.spawn(function()
			while core.Parent and light.Parent and light.Enabled do
				light.Brightness = 0.8 + math.random() * 0.4
				task.wait(0.05)
			end
		end)
	end
	-- the spawn frame: a star over the full-size orb
	Kit.starFlash(origin, el.Secondary, 5, 2, { pop = false })
	return core
end

function BlazeOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local core = entry.core
	local cf = CFrame.new(pos) * CFrame.Angles(t * 0.9, t * 0.6, t * 0.4) -- a slow heavy tumble
	core.CFrame = cf
	core.Color = HEART:Lerp(HEART_HOT, 0.3 + math.sin(t * 9) * 0.25) -- the heart pulses
	placeCrust(core, cf)
	local top = core:FindFirstChild("Top") :: Attachment?
	local back = core:FindFirstChild("Back") :: Attachment?
	if top then
		top.WorldCFrame = CFrame.new(pos + Vector3.new(0, SIZE * 0.35, 0))
	end
	if back then
		back.WorldCFrame = CFrame.new(pos - dir * SIZE * 0.4)
	end
	entry.nextDrip = (entry.nextDrip or 0.2) - dt
	if entry.nextDrip <= 0 then -- a drop lands and burns a small spot
		entry.nextDrip = 0.24
		local hit = groundBelow(entry.caster, pos)
		if hit then
			local fall = math.sqrt(2 * math.max(pos.Y - hit.Position.Y, 0) / 60)
			local at, n = hit.Position, hit.Normal
			task.delay(fall, function()
				Ground.scorch(at, n, 1.2 + math.random() * 0.6, 2.5, 0.3)
				local _, a = Common.anchor(CFrame.lookAt(at, at + n), 1.2)
				Common.burst(
					a,
					1,
					Flame.fire({
						Size = Common.nseq({ { 0, 0.8 }, { 1, 1.3 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } }),
						Speed = NumberRange.new(0.5, 1),
						EmissionDirection = Enum.NormalId.Front,
						Acceleration = Vector3.new(0, 6, 0),
						Lifetime = NumberRange.new(0.45, 0.6),
					})
				)
			end)
		end
	end
end

function BlazeOrb.stop(entry, data)
	local core = entry.core
	for _, p in ipairs(crusts[core] or {}) do
		p:Destroy()
	end
	crusts[core] = nil
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	core.Transparency = 1
	core.CFrame = CFrame.new(data.point)
	Common.cleanup(core, 1.4)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if entry and entry.overlaid then
		return
	end
	if entry then
		entry.overlaid = true
	end
	local spell = Common.Config.Spells.List[data.spell]
	if data.victim then
		Flame.overlay(data.victim, el, 0)
	end
	Flame.overlayAround(data.point, spell.Explode.Radius + 1, data.caster or (entry and entry.caster), el, 0.2)
end

-- the server's BoltEnd arrived after this computer already drew the impact: flash the struck body now
function BlazeOrb.late(_entry, data)
	if data.victim then
		Flame.overlay(data.victim, Common.element(data.spell), 0.2)
	end
end

-- A pool of lava left on the ground, read as dark crust (not a red disc): a rough basalt crust split by thin
-- glowing cracks (white-hot at first, then orange, deep red, and out), small flames licking out of the cracks,
-- the whole crust cooling to near-black before it fades.
local COOLED = Color3.fromRGB(20, 17, 15)
local function lavaPool(pos: Vector3, normal: Vector3, radius: number, el, budget)
	local cf = Mesh.up(pos + normal * 0.06, normal)
	local crust = Common.part({ -- the dark crust itself, full size on frame one
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, radius * 2, radius * 2),
		CFrame = cf * CFrame.Angles(0, 0, math.pi / 2),
		Color = CRUST,
		Material = Enum.Material.Basalt,
	})
	-- thin glowing cracks: a few seams running out from the middle, each with a short side branch
	local cracks = {}
	local n = 6
	for k = 1, n do
		local ang = (k + math.random() * 0.6) / n * math.pi * 2
		local len = radius * (0.7 + math.random() * 0.45)
		local w = 0.1 + math.random() * 0.08
		local seam = cf * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0.04, -len * 0.5)
		table.insert(cracks, Common.part({ Size = Vector3.new(w, 0.04, len), CFrame = seam, Color = el.Core }))
		local bAng = (if math.random() < 0.5 then -1 else 1) * (0.5 + math.random() * 0.4)
		local bLen = len * (0.3 + math.random() * 0.2)
		local branch = seam
			* CFrame.new(0, 0, len * (math.random() * 0.3 - 0.1))
			* CFrame.Angles(0, bAng, 0)
			* CFrame.new(0, 0, -bLen * 0.5)
		table.insert(cracks, Common.part({ Size = Vector3.new(w * 0.7, 0.04, bLen), CFrame = branch, Color = el.Core }))
	end
	table.insert( -- a small molten eye in the middle where the seams meet
		cracks,
		Common.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.05, radius * 0.35, radius * 0.35),
			CFrame = cf * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color = el.Core,
		})
	)
	-- the cracks cool: white-hot -> orange -> deep red -> dark, then they are just crust
	for _, c in ipairs(cracks) do
		Common.tween(c, 0.35, { Color = el.Secondary })
		task.delay(0.35, function()
			Common.tween(c, 1.1, { Color = el.Primary })
			task.delay(1.1, function()
				Common.tween(c, 0.9, { Color = Color3.fromRGB(90, 22, 8), Transparency = 0.3 })
				task.delay(0.9, function()
					Common.tween(c, 0.6, { Color = COOLED, Transparency = 1 })
				end)
			end)
		end)
		Common.cleanup(c, 3.6)
	end
	local flames = nil
	if budget:take("emitters", 1) > 0 then
		flames = Common.emitter(
			crust,
			Flame.fire({
				Shape = Enum.ParticleEmitterShape.Box, -- over the crust: small flames licking out of the cracks
				EmissionDirection = Enum.NormalId.Right, -- the cylinder's axis = the ground normal
				Size = Common.nseq({ { 0, 0.6 }, { 0.5, 1.2 }, { 1, 0.3 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 8, 0),
				Lifetime = NumberRange.new(0.4, 0.6),
				Rate = 9 * budget.lod,
			})
		)
	end
	task.delay(1.1, function() -- the flames die down and the crust cools to near-black
		if flames then
			flames.Enabled = false
		end
		Common.tween(crust, 1.6, { Color = COOLED })
		task.delay(2, function()
			Common.tween(crust, 0.5, { Transparency = 1 })
		end)
	end)
	Common.cleanup(crust, 3.6)
end

-- the crust breaking into curved plates and molten chunks
local function shatter(center: Vector3, normal: Vector3, el, budget)
	local plates = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 2
	local hasPlate = Mesh.has("CrustPlate")
	for i = 1, plates do
		local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * 2).Unit
		local s = 0.7 + math.random() * 0.5
		local cf = CFrame.lookAt(center + out * SIZE * 0.4, center + out * SIZE) * CFrame.Angles(-math.pi / 2, 0, 0)
		local o = {
			cf = cf,
			scale = s,
			vel = out * (18 + math.random() * 20),
			gravity = 90,
			drag = 0.5,
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 12,
			time = 0.8 + math.random() * 0.4,
			hold = 0.8,
			alpha = { 0, 1 },
		}
		if hasPlate then
			-- the dark outer crust, and a thin molten skin under it that cools as it flies
			Mesh.play("CrustPlate", Mesh.with(o, { color = CRUST, material = Enum.Material.Basalt }))
			Mesh.play(
				"CrustPlate",
				Mesh.with(o, {
					cf = cf * CFrame.new(0, -0.06, 0),
					scale = s * 0.94,
					color = el.Secondary,
					colorTo = el.Primary:Lerp(el.Dark, 0.7),
				})
			)
		elseif i % 2 == 0 then
			Mesh.rock("Rock" .. math.random(1, 4), Mesh.with(o, { scale = s * 0.5 }), CRUST_LOOK)
		end
	end
	if Mesh.has("EmberChunk") then
		for _ = 1, (if budget.lod >= 1 then 7 elseif budget.lod >= 0.5 then 4 else 2) do
			local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.8).Unit
			Mesh.play("EmberChunk", {
				cf = CFrame.new(center + normal * 0.5) * Mesh.randomTurn(),
				scale = 0.4 + math.random() * 0.5,
				vel = out * (22 + math.random() * 22),
				gravity = 90,
				drag = 0.6,
				spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
				time = 0.8 + math.random() * 0.5,
				hold = 0.75,
				color = el.Secondary,
				colorTo = el.Primary:Lerp(el.Dark, 0.65),
				alpha = { 0, 1 },
			})
		end
	end
end

function BlazeOrb.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local r = spell.Explode.Radius
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)

	if data.fizzle then -- spent at the end of its range: the crust cracks and it gutters out in soot
		Kit.starFlash(point, el.Primary, 3, 2, { pop = false })
		shatter(point, Vector3.yAxis, el, { lod = math.min(budget.lod, 0.5) })
		Kit.flipBurst(point, "FireBurstHD", 3, {
			Color = Flame.COOL,
			Size = Common.nseq({ { 0, 2 }, { 1, 0.8 } }),
			Lifetime = NumberRange.new(0.3, 0.4),
			Speed = NumberRange.new(2, 5),
		}, { budget = budget })
		Kit.flipBurst(
			point,
			"SmokeRoll",
			4,
			Flame.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 4, 0),
				Lifetime = NumberRange.new(0.9, 1.2),
			}),
			{ budget = budget }
		)
		return
	end

	local center = point + normal * 1.4
	local up = Vector3.yAxis
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)

	-- frame 1: the peak. A hard star, a spiky crown for 3 frames, a ring of flame blades bursting up, a blast shell
	Kit.starFlash(center, el.Primary, 13, 3)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 3.8, time = 0.05, cut = true, dark = false }, el)
	Mesh.energy("Blob", {
		cf = Mesh.up(center, normal),
		scale = 1.6,
		grow = 2.8,
		time = 0.16,
		hold = 0,
		alpha = { 0, 1 },
		dark = false,
	}, el)
	if Mesh.has("FlameCrown") then
		local crownCf = Mesh.up(point + up * 0.2, up)
		Mesh.play("FlameCrown", { -- the orange rim crown, widening and thinning out
			cf = crownCf * CFrame.new(0, 1.2, 0),
			scale = Vector3.new(1.4, 2.2, 1.4),
			grow = Vector3.new(2.6, 0.5, 2.6),
			time = 0.32,
			hold = 0.15,
			color = el.Secondary,
			colorTo = el.Primary,
			alpha = { 0.15, 1 },
		})
		Mesh.play("FlameCrown", { -- the white-hot inner crown, gone first
			cf = crownCf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0.4, 0),
			scale = Vector3.new(1.1, 1.6, 1.1),
			grow = Vector3.new(2.2, 0.4, 2.2),
			time = 0.18,
			hold = 0.1,
			color = el.Core,
			colorTo = el.Secondary,
			alpha = { 0.05, 1 },
		})
	end
	-- the big blast flipbook, full size on frame one (the sheet's own colours: an orange tint on orange goes muddy)
	Kit.flipBurst(att, "FireBurstHD", 12, {
		Color = Flame.OWN,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(90, 90),
		Speed = NumberRange.new(6, 16),
		Drag = 6,
		Acceleration = Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 7 }, { 0.4, 10.5 }, { 1, 13 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.65, 0.9),
		LightEmission = 0.55,
		Brightness = 1.5,
		ZOffset = 0.5,
	}, { budget = budget })
	if budget:take("emitters", 1) > 0 then -- the hot fire mass behind it (painted glow)
		Common.burst(att, 2, {
			Texture = Common.Tex.Glow,
			Color = Flame.BLAST,
			Brightness = 1.5,
			Size = Common.nseq({ { 0, 9 }, { 1, 13 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.5, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.28),
			ZOffset = 0.5,
		})
	end
	Kit.floorLight(point, el.Light, 18, 2.4, 0.8, { budget = budget })
	overlay(entry, data, el)
	Common.sound("OrbImpact", center)
	Common.sound("FlameCast", center)
	Common.shake(0.6, 0.35, center, 50)

	-- +35 ms: streak sparks spray out of the blast
	task.delay(0.035, function()
		Kit.sparks(center, 44, {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 45, 100 },
			life = { 0.2, 0.45 },
			gravity = 50,
			size = 0.28,
			budget = budget,
		})
	end)
	-- +60 ms: a thin shock ring races out to the blast radius, the crust breaks apart
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(2, 4, 2),
			grow = Vector3.new(r / 2, 0.15, r / 2),
			time = 0.32,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		shatter(center, normal, el, budget)
	end)
	-- +200 ms: the dark smoke column rising out of the fire, drawn behind it
	task.delay(0.2, function()
		Kit.flipBurst(
			point + normal * 3,
			"SmokeRoll",
			9,
			Flame.smoke(el.Dark, {
				Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(5, 12),
				Drag = 1.2,
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 3.5 }, { 1, 9 } }),
				Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.3 }, { 0.6, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.4, 2),
				ZOffset = -1.5,
			}),
			{ budget = budget }
		)
	end)
	-- the ground: a magma burn with glowing cracks, and a pool of lava that cools to rock
	local ground = Ground.find(point + Vector3.new(0, 1, 0), Vector3.yAxis, 6)
	if ground then
		Kit.groundMark("magma", ground.position, ground.normal, r * 1.1, { el = el, budget = budget, coolTime = 2.6 })
		lavaPool(ground.position, ground.normal, r * 0.3, el, budget)
	end
	-- +150 ms to 2 s: the tail. Embers drifting up in the heat
	task.delay(0.15, function()
		local n = budget:take("particles", 28)
		if n > 0 and budget:take("emitters", 1) > 0 then
			local pad = Common.part({
				Size = Vector3.new(5, 5, 0.2),
				CFrame = CFrame.lookAt(point + up * 0.3, point + up * 2),
				Transparency = 1,
			})
			Common.cleanup(pad, 2.6)
			Common.burst(
				pad,
				n,
				Flame.embers(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(40, 40),
					Speed = NumberRange.new(3, 10),
					Drag = 1,
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(1.1, 2),
				})
			)
		end
	end)
end

return BlazeOrb
