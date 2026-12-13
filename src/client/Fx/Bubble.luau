-- Bubble look (Water + Bolt, Source "RightHand", LookScale 1.7; Phase C reel bar). Slow (55 studs/s); traps a
-- body in a floating bubble for Trap.Time (the server decides; this only draws).
--
-- In plain words, phase by phase:
--   charge   (0.35 s, pose: the hand raised in front of the face, then both hands push gently forward) a clear
--            bubble of water swells in the open palm: a thin glass skin over a faint white heart, a foam ring
--            spinning round it, spray streaks drawn in.
--   release  a white glint, a ring of tiny bubbles and drops puffed out round the hand, a thin foam ring snapping
--            out.
--   flight   a big wobbling bubble: a thin clear glass skin with a deep-blue rim copy (so its edge reads darker
--            than its middle), two thin white sheen bands sliding round its surface, light glints winking on it,
--            a little water sloshing in its bottom, tiny bubbles trailing behind and rising.
--   trap     (Bubble.trap: needs ElementFx.status to call it, see the Phase C report) on a body: a 2-frame
--            glint, the skin snaps round the body full size (a ring of drops flung off), the body flashes water
--            blue; while trapped: a big glassy bubble wobbling round them, a white sheen band spinning on its
--            equator, bubbles rising inside, drips falling from its bottom, a wet patch on the ground below.
--   pop      the trap bursts: a glint, the skin flies apart in drops and streaks, the splash flipbook, a foam ring
--            in the air, water splashing down into a puddle under the body.
--   wall/floor hit: the bubble pops the same way where it struck.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Bubble = {}

-- The bubble's own parts: a glass skin, a deep-blue rim copy (slightly bigger, more see-through), a faint white
-- heart and two sheen bands. Returns the skin; the rest are its children (moved by place()).
local function makeBubble(cf: CFrame, el): BasePart
	local c = Water.colors(el)
	local skin = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.4,
		CFrame = cf,
		Color = c.water:Lerp(c.foam, 0.35),
		Material = Enum.Material.Glass,
		Transparency = 0.62,
		Reflectance = 0.6,
	})
	local rim = Common.part({
		Name = "Rim",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.42,
		CFrame = cf,
		Color = c.deep,
		Material = Enum.Material.Glass,
		Transparency = 0.8,
		Parent = skin,
	})
	rim:SetAttribute("K", 1.04)
	local heart = Common.part({
		Name = "Heart",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.3,
		CFrame = cf,
		Color = c.foam,
		Transparency = 0.9,
		Parent = skin,
	})
	heart:SetAttribute("K", 0.55)
	local slosh = Common.part({ -- a little water sloshing in its bottom
		Name = "Slosh",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.2,
		CFrame = cf,
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = 0.4,
		Reflectance = 0.4,
		Parent = skin,
	})
	slosh:SetAttribute("K", 0.5)
	for i = 1, 2 do
		local band = Mesh.clone("RingThin", {
			Name = "Band" .. i,
			Color = c.foam,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.35,
			Parent = skin,
		})
		if band then
			band:SetAttribute("Band", i)
		end
	end
	return skin
end

-- Place the bubble and its children: diameter d, wobble w (0..0.1), age t.
local function place(skin: BasePart, cf: CFrame, d: number, w: number, t: number)
	local size = Vector3.new(d * (1 + w), d * (1 - w), d * (1 + w * 0.5))
	skin.Size = size
	skin.CFrame = cf
	for _, ch in ipairs(skin:GetChildren()) do
		if ch:IsA("BasePart") then
			local band = ch:GetAttribute("Band")
			if band then
				local tilt = if band == 1 then 0.6 else -0.9
				ch.CFrame = cf * CFrame.Angles(tilt + math.sin(t * 1.7 + band) * 0.3, t * (2 + band), 0)
				ch.Size = Vector3.new(d * 1.005, 0.02, d * 1.005)
			elseif ch.Name == "Slosh" then
				ch.Size = Vector3.new(d * 0.62, d * 0.24, d * 0.62)
				ch.CFrame = cf
					* CFrame.new(0, -d * 0.3, 0)
					* CFrame.Angles(math.sin(t * 5) * 0.2, 0, math.cos(t * 4) * 0.2)
			else
				ch.Size = size * (ch:GetAttribute("K") or 1)
				ch.CFrame = cf
			end
		end
	end
end

local function hideBubble(skin: BasePart)
	skin.Transparency = 1
	for _, d in ipairs(skin:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Transparency = 1
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
end

-- The skin bursting: glint, drops and streaks flung out, splash, a foam ring in the air, water splashing down.
local function pop(point: Vector3, el, d: number, budget)
	Water.glint(point, el, d * 0.9, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(point, Vector3.yAxis),
		scale = Vector3.new(d * 0.45, 2, d * 0.45),
		grow = Vector3.new(2.2, 0.2, 2.2),
		time = 0.22,
		hold = 0,
		color = el.Core,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.1, 1 },
	})
	Water.drops(point, 46, el, {
		SpreadAngle = Vector2.new(180, 180),
		Speed = NumberRange.new(10, 22),
		Drag = 2,
	}, budget)
	Water.splash(point - Vector3.yAxis * d * 0.25, 1, el, { Size = NumberSequence.new(d * 1.4) }, budget)
	Water.mist(point, 3, el, { Size = Common.nseq({ { 0, d * 0.4 }, { 1, d * 1.1 } }) }, budget)
	Water.dropMeshes(point, if budget and budget.lod < 1 then 1 else 5, el, Vector3.yAxis * 0.3, 16)
	local g = Ground.find(point, Vector3.yAxis, d + 6)
	if g then
		task.delay(0.25, function()
			Water.splash(g.position + g.normal * 0.8, 1, el, { Size = NumberSequence.new(d * 0.9) })
			Water.puddle(g.position, g.normal, d * 1.1, el, 3)
		end)
	end
	Common.sound("SplashCast", point)
end

-- ===== charge =====

function Bubble.charge(data, windUp: number)
	return Water.orb(data, windUp, {
		point = function(char: Model): Vector3?
			return Water.palm(char, 0.45) or Common.castPoint(char, data.spell)
		end,
		r0 = 0.2,
		r1 = 1.1,
		leap = false,
		wet = 0,
		skin = 0.55,
		heart = 0.8,
	})
end

-- ===== release =====

function Bubble.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Water.glint(origin, el, 2.6, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.18,
		hold = 0,
		color = el.Core,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.15, 1 },
	})
	local _, att = Common.anchor(CFrame.new(origin), 1.2)
	Common.burst(att, Kit.budget.count(14, lod), { -- tiny bubbles puffed out round the hand
		Texture = Common.Tex.Ring,
		Color = Common.seq(el.Core),
		LightEmission = 0.3,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0.45 } }),
		Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
		Speed = NumberRange.new(2, 6),
		Drag = 2,
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 3, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
	})
	Water.drops(
		att,
		Kit.budget.count(10, lod),
		el,
		{ SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(3, 8) }
	)
	Common.sound("SplashCast", origin)
end

-- ===== flight =====

function Bubble.make(origin: Vector3, dir: Vector3, el, data)
	local spell = Common.Config.Spells.List[data.spell]
	local d = 2 * (spell and spell.LookScale or 1.7)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local skin = makeBubble(CFrame.lookAt(origin, origin + dir), el)
	skin:SetAttribute("D", d)
	skin:SetAttribute("Born", os.clock())
	place(skin, skin.CFrame, d, 0, 0) -- full size on frame one (look rule 2)
	local att = Instance.new("Attachment")
	att.Parent = skin
	Common.emitter(att, { -- tiny bubbles trailing behind and rising
		Texture = Common.Tex.Ring,
		Color = Common.seq(el.Core),
		LightEmission = 0.3,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.4 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 2.5, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 16 * lod,
	})
	Common.emitter(att, { -- light glinting on its skin
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.5, 0.5 }, { 1, 0 } }),
		Speed = NumberRange.new(0),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25, 0.35),
		Rate = 7,
		LockedToPart = true,
		ZOffset = 1,
	})
	return skin
end

function Bubble.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local skin = entry.core
	local d = skin:GetAttribute("D") or 3.4
	local age = os.clock() - (skin:GetAttribute("Born") or 0)
	-- the skin wobbles, settling after it leaves the hand; it drifts up and down a little as it floats
	local w = math.sin(age * 9) * (0.04 + 0.06 * math.exp(-age * 3))
	local bob = Vector3.new(0, math.sin(age * 4) * 0.15, 0)
	place(skin, CFrame.lookAt(pos + bob, pos + bob + dir), d, w, age)
end

function Bubble.stop(entry, _data)
	hideBubble(entry.core)
	Common.cleanup(entry.core, 1)
end

-- Did it reach a body? (this computer may end it before the server says who it hit)
local function bodyNear(point: Vector3): Model?
	for _, body in ipairs(Targets.all()) do
		local r = Targets.root(body)
		if r and (r.Position - point).Magnitude <= 3 then
			return body
		end
	end
	return nil
end

local function wrapFlash(victim: Model?, entry, el)
	if victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Water.overlay(victim, el)
	end
end

function Bubble.late(entry, data)
	wrapFlash(data.victim, entry, Common.element(data.spell))
end

function Bubble.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local d = 2 * (spell and spell.LookScale or 1.7)
	local budget = Kit.budget.new(data.point, Kit.isMine(data.caster, data.victim))
	local victim = data.victim or (not data.fizzle and bodyNear(data.point)) or nil
	if victim and victim ~= data.caster then
		-- it wraps them: the skin snaps round the body (the held bubble is Bubble.trap, from the status)
		local r = Targets.root(victim)
		local at = if r then r.Position else data.point
		Water.glint(at, el, 5, 2)
		Mesh.play("RingThin", {
			cf = Mesh.up(at, Vector3.yAxis),
			scale = Vector3.new(2, 2, 2),
			grow = Vector3.new(2, 0.2, 2),
			time = 0.2,
			hold = 0,
			color = el.Core,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.1, 1 },
		})
		Water.drops(at, 24, el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(8, 16) }, budget)
		wrapFlash(victim, entry, el)
		Common.sound("SplashCast", at)
		return
	end
	pop(data.point, el, d, budget)
end

-- ===== the trapped body (status "Bubble" / "BubblePop") =====

local traps: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any

-- victim held in a bubble until the server pops it. Called by ElementFx.status for "Bubble" and "BubblePop".
function Bubble.trap(victim: Model, effect: string, _time: number?)
	local el = Water.EL
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local old = traps[victim]
	if effect == "BubblePop" then
		if not old then
			return
		end
		traps[victim] = nil
		local at = old.Position
		local d = old.Size.X
		hideBubble(old)
		Common.cleanup(old, 0.5)
		pop(at, el, d, Kit.budget.new(at, Kit.isMine(nil, victim)))
		Water.overlay(victim, el, 0.3)
		return
	end
	if old then
		old:Destroy()
	end
	local D = 7.5
	local skin = makeBubble(root.CFrame, el)
	traps[victim] = skin
	place(skin, CFrame.new(root.Position + Vector3.new(0, 0.3, 0)), D, 0, 0) -- full size at once
	local att = Instance.new("Attachment")
	att.Parent = skin
	local lod = Kit.budget.lod(root.Position, Kit.isMine(nil, victim))
	Common.emitter(att, { -- bubbles rising inside
		Texture = Common.Tex.Ring,
		Color = Common.seq(el.Core),
		LightEmission = 0.3,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.45 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(1.5, 3),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(25, 25),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Lifetime = NumberRange.new(0.8, 1.2),
		Rate = 14 * lod,
	})
	Common.emitter(att, { -- glints sliding over the skin
		Texture = Common.Tex.Spark4,
		Color = Common.seq(el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.5, 0.6 }, { 1, 0 } }),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.45),
		Rate = 6,
		LockedToPart = true,
		ZOffset = 1,
	})
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -D * 0.45, 0)
	bottom.Parent = skin
	Common.emitter(bottom, { -- drips falling from its bottom
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.12 } }),
		Speed = NumberRange.new(0, 1),
		Acceleration = Vector3.new(0, -50, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 10 * lod,
	})
	local g = Ground.find(root.Position, Vector3.yAxis, 12)
	if g then
		Water.wetGround(g.position, g.normal, 6, 3, el)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if traps[victim] ~= skin or not skin.Parent or not root.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		local w = math.sin(t * 7) * (0.03 + 0.08 * math.exp(-t * 4)) -- snaps on, then a slow wobble
		place(skin, CFrame.new(root.Position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, t * 0.6, 0), D, w, t)
	end)
	Common.cleanup(skin, 8) -- safety
end

return Bubble
