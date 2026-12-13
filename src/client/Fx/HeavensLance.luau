-- Heaven's Lance look (Legendary A2, Angel, spear of light, long-range snipe; vault Wizard Legendary Abilities.md
-- "Batch 1", W-069). Server: Forms/HeavensLance.luau decides every hit; this only draws. OwnSteps: this module draws
-- the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch1.py (asset VfxKitLance). Colours: white, pale gold, sky blue lightning.
--
-- charge : lightning from the sky into the raised right hand; light motes rush in; the spear of light forms there
--          pointing up; feathered light wings unfurl and a gold visor-crown appears over the head
-- aim    : the javelin stance; a blue-white sigil circle at the target, rings closing in, a faint pillar of light
--          from the sky over it; the spear crackles; the world dims; the caster's camera lifts a little
-- throw  : the spear leaves the hand and flies in a shallow arc, a trail of light behind it
-- strike : a huge bolt and the spear driven into the ground: a white flash, a shockwave ring, cracks and a crater,
--          sparks; the spear stays stuck there in a fading pillar of light (LeftoverStay); the wings shatter to light

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Lance

local HeavensLance = { OwnSteps = true }

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 214, 130)
local SKY = Color3.fromRGB(150, 205, 255)
local BLUE = Color3.fromRGB(80, 150, 255)
local STEEL = Color3.fromRGB(230, 236, 245)

local SPEAR = {
	{
		name = "LanceShaft",
		off = Vector3.new(0, 0.55, 0),
		props = { Material = Enum.Material.Neon, Color = Color3.fromRGB(230, 180, 90) },
	},
	{ name = "LanceHead", off = Vector3.new(0, 5.56, 0), props = { Material = Enum.Material.Metal, Color = STEEL } },
	{
		name = "LanceEdge",
		off = Vector3.new(0, 3.9462, 0.0003),
		props = { Material = Enum.Material.Neon, Color = SKY },
	},
}
local COLORS = { shard = SKY, core = WHITE }

local function cfg()
	return Config.Spells.List.HeavensLance
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local spears: { [Instance]: any } = {}
local wings: { [Instance]: any } = {}

local function makeSpear(char: Model)
	if spears[char] then
		return spears[char]
	end
	local h = LegendKit.weapon(char, SPEAR, {
		scale = Clip.SCALE,
		colors = COLORS,
		onFrame = function(w, t)
			local e = w.byName.LanceEdge
			if e then
				e.part.Color = SKY:Lerp(WHITE, 0.5 + 0.5 * math.sin(t * 14))
			end
		end,
	})
	spears[char] = h
	return h
end

local function removeSpear(char: Instance, style: string)
	local h = spears[char]
	spears[char] = nil
	if h then
		h:remove(style)
	end
end

local function makeWings(char: Model)
	if wings[char] then
		return
	end
	local h = LegendKit.body(char, {
		{
			name = "LanceWingL",
			off = Vector3.new(-3.2152, 0.4706, 0.9881),
			at = "back",
			side = -1,
			scale = 1.05,
			props = { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.15 },
		},
		{
			name = "LanceWingR",
			off = Vector3.new(3.2152, 0.4677, 0.9881),
			at = "back",
			side = 1,
			scale = 1.05,
			props = { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.15 },
		},
		{
			name = "LanceVisor",
			off = Vector3.new(0, 0.95, 0.05),
			at = "head",
			scale = 0.55,
			rest = CFrame.Angles(math.rad(-12), 0, 0),
			props = { Material = Enum.Material.Neon, Color = GOLD },
		},
	}, { life = 9 })
	-- gold sparkles drifting off the wings
	for _, pc in ipairs(h.pieces) do
		if pc.d.at == "back" then
			table.insert(
				h.extra,
				Common.emitter(pc.part, {
					Texture = Common.Tex.Sparkle,
					Color = ColorSequence.new(WHITE, GOLD),
					Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
					Lifetime = NumberRange.new(0.5, 0.9),
					Speed = NumberRange.new(0.5, 2),
					Acceleration = Vector3.new(0, -2, 0),
					Rate = 14,
				})
			)
		end
	end
	wings[char] = h
end

local function removeWings(char: Instance)
	local h = wings[char]
	wings[char] = nil
	if h then
		h:remove("shatter", COLORS)
	end
end

local function skyAbove(p: Vector3): Vector3
	return p + Vector3.new((math.random() - 0.5) * 8, 40 + math.random() * 10, (math.random() - 0.5) * 8)
end

function HeavensLance.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = LegendKit.isMine(char)
	local lod = if root then Kit.budget.lod(root.Position, mine) else 1
	local tint = LegendKit.tint(char, WHITE, 0.85, GOLD, windUp + 6)
	local alive = true
	if root then
		LegendKit.sfx("LanceWhine", root)
		-- lightning from the sky into the raised hand, faster toward the end
		local nextBolt = windUp * 0.15
		Kit.every(function(_dt, t)
			if not alive or not char.Parent then
				return false
			end
			if t >= nextBolt then
				nextBolt = t + 0.18 - 0.1 * math.clamp(t / windUp, 0, 1)
				local h = char:FindFirstChild("RightHand") :: BasePart?
				if h then
					LegendKit.bolt(skyAbove(h.Position), h.Position, SKY, { width = 0.25, life = 0.12, branches = 1 })
				end
			end
			return t < windUp
		end)
		-- light motes rushing into the hand
		local _, att = Common.anchor(root.CFrame, windUp + 0.5)
		local motes = Common.emitter(att, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(WHITE, GOLD),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.5),
			Speed = NumberRange.new(-14),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rate = math.floor(40 * math.clamp(lod, 0.3, 1)),
		})
		Kit.every(function(_dt, t)
			local h = char:FindFirstChild("RightHand") :: BasePart?
			if not motes.Parent or t > windUp or not h then
				motes.Enabled = false
				return false
			end
			att.WorldPosition = h.Position
			return true
		end)
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeSpear(char)
		makeWings(char)
		local h = char:FindFirstChild("RightHand") :: BasePart?
		if h then
			local _, a = Common.anchor(CFrame.new(h.Position), 1.5)
			Kit.starFlash(a, SKY, 9, 2)
			Kit.sparks(a, 24, { color = SKY, core = WHITE })
			LegendKit.bolt(h.Position + Vector3.new(0, 45, 0), h.Position, SKY, { width = 0.6, life = 0.22 })
			LegendKit.sfx("LanceThrow", h)
		end
	end
	task.delay(windUp * 0.55, form)
	return {
		stop = function(cancelled: boolean)
			alive = false
			if cancelled then
				formed = true
				removeSpear(char, "fade")
				removeWings(char)
				LegendKit.endAnim(char, 0.25)
				tint:Destroy()
			else
				form()
				task.delay(cfg().AimTime + cfg().FlightTime + 1, function()
					if tint.Parent then
						Common.tween(tint, 0.4, { FillTransparency = 1, OutlineTransparency = 1 })
						Common.cleanup(tint, 0.5)
					end
				end)
			end
		end,
	}
end

-- ===== aim: the target circle =====

local stages: { [string]: any } = {}

function HeavensLance.aim(data)
	local s = cfg()
	local char: Model = data.caster
	local point: Vector3 = data.target
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	local total = s.AimTime + s.FlightTime
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		makeSpear(char)
		makeWings(char)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			-- face the target, and lift the camera a little so the circle shows
			local f = Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z)
			if f.Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
			end
			LegendKit.cinematic("HeavensLanceCam", total + 1.2, function(t)
				local k = math.clamp(t / 0.6, 0, 1)
				if t > total then
					k = 1 - math.clamp((t - total) / 1.2, 0, 1)
				end
				k = k * k * (3 - 2 * k)
				return CFrame.new(1.5 * k, 3 * k, 5 * k)
			end)
		end
	end
	local circle = LegendKit.circle(point, normal, r, {
		sigil = "LanceSigil",
		color = SKY,
		core = WHITE,
		dark = Color3.fromRGB(10, 20, 40),
		life = total + 0.1,
		every = 0.35,
		spin = 0.8,
	})
	HeavensLance[LegendKit.key(data)] = circle
	-- a faint pillar of light from the sky over the circle, brighter toward the strike
	local pillar = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(120, r * 0.6, r * 0.6),
		CFrame = CFrame.new(point + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = SKY,
		Transparency = 0.95,
	})
	Common.cleanup(pillar, total + 2)
	Kit.every(function(_dt, t)
		if not pillar.Parent then
			return false
		end
		local k = math.clamp(t / total, 0, 1)
		pillar.Transparency = 0.95 - 0.2 * k * k
		local w = r * (0.6 - 0.45 * k)
		pillar.Size = Vector3.new(120, w, w)
		if t >= total then
			pillar:Destroy()
			return false
		end
		return true
	end)
	-- light motes falling into the circle
	local _, att = Common.anchor(CFrame.new(point + Vector3.new(0, 14, 0)), total + 1)
	local fall = Common.emitter(att, {
		Texture = Common.Tex.Sparkle,
		Color = ColorSequence.new(WHITE, SKY),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0.1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
		Speed = NumberRange.new(10, 14),
		EmissionDirection = Enum.NormalId.Bottom,
		Shape = Enum.ParticleEmitterShape.Disc,
		Rate = math.floor(30 * math.clamp(lod, 0.3, 1)),
	})
	att.CFrame = CFrame.Angles(0, 0, 0)
	task.delay(total, function()
		fall.Enabled = false
	end)
	-- the world dims until the strike
	stages[LegendKit.key(data)] = Kit.stage({ manual = true, from = point, range = r * 12, worldOnly = true })
	-- the spear crackles in the hand while aimed
	if char then
		Kit.every(function(_dt, t)
			local sp = spears[char]
			if not sp or t > s.AimTime then
				return false
			end
			if math.random() < 0.35 then
				local head = sp.byName.LanceHead
				local shaft = sp.byName.LanceShaft
				if head and shaft then
					Common.arc(shaft.part.Position, head.part.Position, WHITE, 0.08, 0.08, 0.6, 3)
				end
			end
			return true
		end)
	end
end

-- ===== throw: the spear flies =====

local function flyingSpear(): { BasePart }
	local list = {}
	for _, d in ipairs(SPEAR) do
		local p = LegendKit.meshPart(d.name, d.props)
		p.Size *= 1.25
		table.insert(list, p)
		Common.cleanup(p, 10)
	end
	return list
end

local stuck: { [string]: { BasePart } } = {}

function HeavensLance.throw(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local start: Vector3 = data.start
	local target: Vector3 = data.target
	local flight: number = data.flight
	local arcH: number = data.arc or 10
	if char then
		LegendKit.startAnim(char, clip(), clip().throwAt)
		local sp = spears[char]
		local h = sp and sp.byName.LanceHead
		if h then
			start = h.part.Position
		end
		removeSpear(char, "fade")
	end
	LegendKit.sfx("LanceThrow", start)
	local parts = flyingSpear()
	stuck[key] = parts
	local function at(k: number): Vector3
		return start:Lerp(target, k) + Vector3.new(0, arcH * 4 * k * (1 - k), 0)
	end
	-- a long trail of light
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0.4, 0, 0)
	a0.Parent = parts[1]
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-0.4, 0, 0)
	a1.Parent = parts[1]
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(WHITE, SKY)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.35
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Parent = parts[1]
	local sparks = Common.emitter(parts[1], {
		Texture = Common.Tex.Sparkle,
		Color = ColorSequence.new(WHITE, SKY),
		Size = Common.nseq({ { 0, 0.4 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.2, 0.4),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 60,
	})
	Kit.every(function(_dt, t)
		if not parts[1].Parent then
			return false
		end
		local k = math.clamp(t / flight, 0, 1)
		local p = at(k)
		local ahead = at(math.min(k + 0.02, 1.02))
		local dir = ahead - p
		if dir.Magnitude < 1e-3 then
			dir = target - start
		end
		-- the spear's +Y along its flight; tip leading
		local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		for i, d in ipairs(SPEAR) do
			parts[i].CFrame = cf * CFrame.new(d.off * 1.25 - Vector3.new(0, 5.56 * 1.25, 0))
		end
		if k >= 1 then
			sparks.Enabled = false
			trail.Enabled = false
			return false
		end
		return true
	end)
end

-- ===== strike =====

function HeavensLance.strike(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local stay: number = data.stay or s.LeftoverStay
	local mine = LegendKit.isMine(char)
	local budget = Kit.budget.new(point, mine)
	local lod = Kit.budget.lod(point, mine)
	local circle = HeavensLance[key]
	HeavensLance[key] = nil
	if circle then
		circle:finish(0.15)
	end
	local stage = stages[key]
	stages[key] = nil
	if stage then
		stage:pulse()
		task.delay(0.4, function()
			stage:release()
		end)
	end
	LegendKit.sfx("LanceThunder", point)
	-- the bolt: one huge one and a few around it
	LegendKit.bolt(point + Vector3.new(0, 90, 0), point, SKY, { width = 1.6, life = 0.35, branches = 5 })
	for i = 1, 4 do
		task.delay(0.04 * i, function()
			local a = math.random() * math.pi * 2
			local p = point + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.4 + math.random() * 0.5)
			LegendKit.bolt(p + Vector3.new(0, 60, 0), p, BLUE, { width = 0.5, life = 0.2, branches = 1 })
		end)
	end
	local _, a = Common.anchor(CFrame.new(point + normal * 1.5), 3)
	Kit.starFlash(a, SKY, r * 2.4, 3)
	Common.burst(a, 1, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(WHITE, SKY),
		Size = Common.nseq({ { 0, r * 0.8 }, { 1, r * 3 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.35),
		Speed = NumberRange.new(0),
	})
	Kit.sparks(a, Kit.budget.count(60, lod), { color = SKY, core = WHITE, speed = { 50, 110 } })
	local up = Mesh.up(point + normal * 0.2, normal)
	Mesh.play("ShockRing", { cf = up, scale = r * 0.25, grow = 5, time = 0.5, color = WHITE, colorTo = SKY })
	Mesh.play("ThinRing", { cf = up, scale = r * 0.4, grow = 3.5, time = 0.7, color = GOLD, alpha = { 0.2, 1 } })
	Mesh.play("ShockFront", { cf = up, scale = r * 0.3, grow = 2.6, time = 0.45, color = SKY, alpha = { 0.3, 1 } })
	Mesh.play("LightRays", { cf = up, scale = r * 0.5, grow = 1.6, time = 0.6, color = WHITE, colorTo = GOLD })
	Ground.impact(point, normal, r * 0.6, { life = stay, tint = SKY })
	Kit.floorLight(point, SKY, r * 3, 6, 1.2, { budget = budget })
	-- the spear stuck in the ground at an angle, in a fading pillar of light
	local parts = stuck[key]
	stuck[key] = nil
	if parts and parts[1] and parts[1].Parent then
		local cf = parts[1].CFrame
		local dir = cf.UpVector
		local tipDown = point - dir * 1.2
		local frame = CFrame.lookAt(tipDown, tipDown + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		for i, d in ipairs(SPEAR) do
			if parts[i] then
				parts[i].CFrame = frame
					* CFrame.new(d.off * 1.25 - Vector3.new(0, 5.56 * 1.25, 0) + Vector3.new(0, 2.5, 0))
			end
		end
		task.delay(stay - 0.6, function()
			LegendKit.shatter(parts, SKY, WHITE)
			Kit.fade(parts, 0.3)
		end)
	end
	local pillar = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(80, r * 0.9, r * 0.9),
		CFrame = CFrame.new(point + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = WHITE,
		Transparency = 0.2,
	})
	Kit.every(function(_dt, t)
		if not pillar.Parent then
			return false
		end
		local k = math.clamp(t / stay, 0, 1)
		local w = r * 0.9 * (1 - k) ^ 2 + 0.3
		pillar.Size = Vector3.new(80, w, w)
		pillar.Transparency = 0.2 + 0.8 * k
		pillar.Color = WHITE:Lerp(SKY, math.min(t * 3, 1))
		if k >= 1 then
			pillar:Destroy()
			return false
		end
		return true
	end)
	-- the ground keeps crackling a moment
	Kit.every(function(_dt, t)
		if t > stay * 0.6 then
			return false
		end
		if math.random() < 0.2 * lod then
			local a1 = math.random() * math.pi * 2
			local p0 = point + Vector3.new(math.cos(a1), 0.2, math.sin(a1)) * math.random() * r
			local a2 = a1 + (math.random() - 0.5) * 1.5
			local p1 = point + Vector3.new(math.cos(a2), 0.2, math.sin(a2)) * math.random() * r
			Common.arc(p0, p1, SKY, 0.1, 0.1, nil, 4)
		end
		return true
	end)
	-- victims flash white-blue
	for _, v in ipairs(data.victims or {}) do
		Kit.hitOverlay(v, SKY, 0.5)
	end
	if char then
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if mine then
			LegendKit.shake(1.2, 0.6)
		elseif root and (root.Position - point).Magnitude < r * 3 then
			LegendKit.shake(0.8, 0.4)
		end
		task.delay(0.7, function()
			removeWings(char)
			LegendKit.aura(char, SKY, GOLD, 3)
		end)
	else
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - point).Magnitude < r * 5 then
			LegendKit.shake(0.8, 0.4)
		end
	end
end

return HeavensLance
