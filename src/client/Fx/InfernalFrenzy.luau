-- Infernal Frenzy look (Legendary D3, Demon, twin blades, assassin; vault Wizard Legendary Abilities.md "Batch 1",
-- W-069). Server: Forms/InfernalFrenzy.luau decides every hit; this only draws. OwnSteps: this module draws the
-- charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch1.py (asset VfxKitFrenzy). Colours: obsidian black, ember, crimson
-- (no pink; menacing, no gore).
--
-- charge : fire runs up both arms and hardens into two curved obsidian blades with glowing edges; swept-back horns;
--          the body smoulders, a dark crimson outline
-- mark   : a crimson brand turns over each marked body, a ring shows the reach on the ground; a low crouch
-- dash   : a burning streak from where the caster was to where they stop; afterimages left behind; the caster's own
--          computer moves the body
-- slash  : crossed fire crescents on the target, sparks; the last one is bigger
-- back   : one more streak back to the start; the blades crumble to ash and embers

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Frenzy

local InfernalFrenzy = { OwnSteps = true }

local CRIMSON = Color3.fromRGB(178, 20, 26)
local DEEP = Color3.fromRGB(96, 8, 12)
local EMBER = Color3.fromRGB(255, 96, 30)
local HOT = Color3.fromRGB(255, 196, 120)
local OBSIDIAN = Color3.fromRGB(24, 20, 24)
local SMOKE = Color3.fromRGB(20, 16, 18)
local ASH = Color3.fromRGB(86, 80, 78)

local function blade(): { any }
	return {
		{
			name = "FrenzyBlade",
			off = Vector3.new(0, 1.0275, -0.56),
			props = { Material = Enum.Material.Glass, Color = OBSIDIAN, Reflectance = 0.15 },
		},
		{
			name = "FrenzyEdge",
			off = Vector3.new(0, 1.7413, -0.9258),
			props = { Material = Enum.Material.Neon, Color = EMBER },
		},
	}
end
local COLORS = { ash = ASH, ember = EMBER }

local function cfg()
	return Config.Spells.List.InfernalFrenzy
end

local clips: { [number]: any } = {}
local function clip(n: number)
	if not clips[n] then
		clips[n] = Clip.build(cfg(), n)
	end
	return clips[n]
end

local held: { [Instance]: { any } } = {}
local horns: { [Instance]: any } = {}

local function trailOn(part: BasePart, len: number)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, len / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -len / 2, 0)
	a1.Parent = part
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = ColorSequence.new(HOT, CRIMSON)
	tr.Transparency = NumberSequence.new(0.1, 1)
	tr.LightEmission = 1
	tr.Lifetime = 0.18
	tr.Parent = part
	return tr
end

local function makeBlades(char: Model)
	if held[char] then
		return
	end
	local pair = {}
	for _, side in ipairs({ "RightHand", "LeftHand" }) do
		local left = side == "LeftHand"
		local h = LegendKit.weapon(char, blade(), {
			scale = Clip.SCALE,
			hand = side,
			gripCh = if left then "lgrip" else "grip",
			turnCh = if left then "lturn" else "turn",
			colors = COLORS,
			onFrame = function(w, t)
				local e = w.byName.FrenzyEdge
				if e then
					e.part.Color = EMBER:Lerp(HOT, 0.35 + 0.35 * math.sin(t * 11 + (if left then 1.5 else 0)))
				end
			end,
		})
		local e = h.byName.FrenzyEdge
		if e then
			trailOn(e.part, 2)
			Common.emitter(e.part, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(EMBER, CRIMSON),
				Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.2, 0.35),
				Speed = NumberRange.new(0.5, 2),
				Acceleration = Vector3.new(0, 6, 0),
				Rate = 24,
			})
		end
		table.insert(pair, h)
	end
	held[char] = pair
end

local function removeBlades(char: Instance, style: string)
	local pair = held[char]
	held[char] = nil
	for _, h in ipairs(pair or {}) do
		h:remove(style)
	end
end

local function makeHorns(char: Model)
	if horns[char] then
		return
	end
	local h = LegendKit.body(char, {
		{
			name = "FrenzyHorns",
			off = Vector3.new(0, 0.6434, 0.8302),
			at = "head",
			scale = 0.85,
			grow = 0.2,
			props = { Material = Enum.Material.Slate, Color = Color3.fromRGB(36, 26, 26) },
		},
	}, { life = 10 })
	table.insert(h.extra, LegendKit.tint(char, SMOKE, 0.5, CRIMSON, 10))
	local torso = char:FindFirstChild("UpperTorso")
	if torso then
		table.insert(
			h.extra,
			Common.emitter(torso, {
				Texture = Common.Tex.Sparkle,
				Color = ColorSequence.new(EMBER, CRIMSON),
				Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.5, 0.9),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 5, 0),
				SpreadAngle = Vector2.new(180, 180),
				Rate = 14,
			})
		)
	end
	horns[char] = h
end

local function removeHorns(char: Instance)
	local h = horns[char]
	horns[char] = nil
	if h then
		h:remove("crumble", COLORS)
	end
end

function InfernalFrenzy.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(0), 0, { restart = true })
	local mine = LegendKit.isMine(char)
	-- fire running up both arms
	local ems = {}
	for _, n in ipairs({ "RightLowerArm", "LeftLowerArm", "RightHand", "LeftHand" }) do
		local p = char:FindFirstChild(n) :: BasePart?
		if p then
			table.insert(
				ems,
				Common.emitter(p, {
					Texture = Common.Tex.Glow,
					Color = Common.seq(HOT, EMBER, CRIMSON),
					Size = Common.nseq({ { 0, 0.9 }, { 1, 0 } }),
					Lifetime = NumberRange.new(0.25, 0.4),
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 8, 0),
					Rate = math.floor(30 * math.clamp(Kit.budget.lod(p.Position, mine), 0.3, 1)),
				})
			)
		end
	end
	LegendKit.sfx("FrenzyIgnite", (char:FindFirstChild("HumanoidRootPart") or char) :: any)
	local function stopArms()
		for _, e in ipairs(ems) do
			e.Enabled = false
			Common.cleanup(e, 1)
		end
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeBlades(char)
		makeHorns(char)
		for _, n in ipairs({ "RightHand", "LeftHand" }) do
			local h = char:FindFirstChild(n) :: BasePart?
			if h then
				local _, a = Common.anchor(CFrame.new(h.Position), 1.2)
				Kit.sparks(a, 16, { color = EMBER, core = HOT })
				Common.burst(a, 1, {
					Texture = Common.Tex.Glow,
					Color = ColorSequence.new(HOT, EMBER),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 6 } }),
					Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.2),
					Speed = NumberRange.new(0),
				})
			end
		end
		LegendKit.sfx("FrenzySlash", (char:FindFirstChild("RightHand") or char) :: any)
	end
	task.delay(windUp * 0.7, function()
		form()
		stopArms()
	end)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				stopArms()
				removeBlades(char, "fade")
				removeHorns(char)
				LegendKit.endAnim(char, 0.25)
			else
				form()
				stopArms()
			end
		end,
	}
end

-- ===== mark =====

local marks: { [string]: { [Instance]: BasePart } } = {}
local counts: { [string]: number } = {}

function InfernalFrenzy.mark(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local start: Vector3 = data.start
	local reach: number = data.reach
	local n: number = data.count or 0
	counts[key] = n
	local mine = LegendKit.isMine(char)
	local total = s.MarkTime + math.max(n, 1) * (s.DashTime + s.SlashTime) + s.ReturnTime
	if char then
		LegendKit.startAnim(char, clip(n), s.WindUp, { restart = true })
		makeBlades(char)
		makeHorns(char)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			LegendKit.cinematic("FrenzyCam", total + 1.2, function(t)
				local k = if t < total then math.clamp(t / 0.5, 0, 1) else 1 - math.clamp((t - total) / 1.2, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(0, 6 * k, 12 * k)
			end)
		end
	end
	-- the reach ring
	local g = Ground.find(start, Vector3.yAxis, 8)
	local floor = if g then g.position else start - Vector3.new(0, 3, 0)
	local ring = LegendKit.ring(floor + Vector3.new(0, 0.12, 0), reach, 0.35, CRIMSON, 0.25)
	Kit.fade(ring, 0.4, { delay = s.MarkTime })
	Mesh.play("ShockRing", {
		cf = Mesh.up(floor + Vector3.new(0, 0.2, 0)),
		scale = 1.5,
		grow = 3,
		time = 0.35,
		color = EMBER,
		colorTo = CRIMSON,
		alpha = { 0.3, 1 },
	})
	-- a brand turning over each marked body
	local list = {}
	for _, v in ipairs(data.targets or {}) do
		local head = v:FindFirstChild("Head") :: BasePart?
		if head then
			local m = LegendKit.meshPart("FrenzyMark", { Material = Enum.Material.Neon, Color = CRIMSON })
			m.Size = Vector3.new(2.2, 0.05, 2.2)
			list[v] = m
			Common.cleanup(m, total + 1)
			local hl = LegendKit.tint(v, DEEP, 0.75, CRIMSON, total + 0.5)
			Kit.every(function(_dt, t)
				if not m.Parent or not head.Parent then
					hl:Destroy()
					return false
				end
				local k = math.clamp(t / 0.2, 0, 1)
				m.Size = Vector3.new(2.2 * k + 0.1, 0.05, 2.2 * k + 0.1)
				m.CFrame = CFrame.new(head.Position + Vector3.new(0, 2.4, 0)) * CFrame.Angles(math.rad(70), t * 3, 0)
				m.Color = CRIMSON:Lerp(EMBER, 0.5 + 0.5 * math.sin(t * 10))
				return true
			end)
			local _, a = Common.anchor(CFrame.new(head.Position + Vector3.new(0, 2.4, 0)), 1)
			Kit.sparks(a, 10, { color = CRIMSON, core = EMBER })
		end
	end
	marks[key] = list
	LegendKit.sfx("FrenzyIgnite", start)
end

-- ===== dash / slash / back =====

local function streak(from: Vector3, to: Vector3, life: number)
	local d = to - from
	if d.Magnitude < 0.5 then
		return
	end
	local mid = (from + to) / 2
	local core = Common.part({
		Size = Vector3.new(0.35, 0.35, d.Magnitude),
		CFrame = CFrame.lookAt(mid, to),
		Color = HOT,
	})
	local glow = Common.part({
		Size = Vector3.new(1.4, 1.4, d.Magnitude),
		CFrame = CFrame.lookAt(mid, to),
		Color = CRIMSON,
		Transparency = 0.55,
	})
	Kit.fade({ core, glow }, life, { thin = "XY" })
	-- embers along it
	for k = 0.2, 0.9, 0.35 do
		local _, att = Common.anchor(CFrame.new(from:Lerp(to, k)), 1.2)
		Kit.sparks(att, 6, { color = EMBER, core = HOT, speed = { 6, 14 } })
	end
end

-- a dark afterimage of the body, fading where it stood
local function afterimage(char: Model)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	for _, n in ipairs({
		"UpperTorso",
		"LowerTorso",
		"Head",
		"RightUpperArm",
		"LeftUpperArm",
		"RightUpperLeg",
		"LeftUpperLeg",
	}) do
		local p = char:FindFirstChild(n) :: BasePart?
		if p then
			local ghost = Common.part({
				Size = p.Size * 1.05,
				CFrame = p.CFrame,
				Color = DEEP,
				Transparency = 0.45,
			})
			Kit.fade(ghost, 0.35)
		end
	end
end

function InfernalFrenzy.dash(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local i: number = data.index
	local from: Vector3 = data.start
	local to: Vector3 = data.to
	local time: number = data.time
	local n = counts[key] or 1
	if char then
		local c = clip(n)
		LegendKit.startAnim(char, c, c.dashAt + (i - 1) * c.step)
		afterimage(char)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and LegendKit.isMine(char) and (to - from).Magnitude > 0.5 then
			LegendKit.moveBody(root, time, function(t)
				local k = math.clamp(t / time, 0, 1)
				return from:Lerp(to, 1 - (1 - k) ^ 2)
			end, data.dir, "FrenzyVelocity")
		end
	end
	LegendKit.sfx("FrenzyDash", from)
	task.delay(time * 0.5, function()
		streak(from, to, 0.35)
	end)
end

function InfernalFrenzy.slash(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local at: Vector3 = data.at
	local dir: Vector3 = data.dir
	local victim: Model? = data.victim
	local last: boolean = data.last == true
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(at, mine)
	local vroot = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	local centre = if vroot and data.hit then vroot.Position else at + dir * 2.5
	local size = if last then 11 else 8
	-- crossed fire crescents
	local face = CFrame.lookAt(centre - dir * 0.5, centre - dir * 0.5 + dir)
	Kit.slash(face * CFrame.Angles(0, 0, math.rad(35)), { color = EMBER, core = HOT, size = size, time = 0.22 })
	Kit.slash(face * CFrame.Angles(0, 0, math.rad(-35)), {
		color = CRIMSON,
		core = HOT,
		size = size,
		time = 0.24,
		sweep = -0.7,
	})
	local _, a = Common.anchor(CFrame.new(centre), 1.5)
	Kit.sparks(a, Kit.budget.count(if last then 40 else 22, lod), { color = EMBER, core = HOT, dir = dir, spread = 60 })
	LegendKit.sfx("FrenzySlash", centre)
	if data.hit and victim then
		Kit.hitOverlay(victim, EMBER, 0.35)
	end
	local list = marks[key]
	local m = list and victim and list[victim]
	if m then
		list[victim :: any] = nil
		LegendKit.shatter({ m }, CRIMSON, EMBER)
		m:Destroy()
	end
	if last then
		LegendKit.sfx("FrenzyFinish", centre)
		Kit.starFlash(a, EMBER, 9, 2)
		Mesh.play("ShockRing", { cf = Mesh.up(centre), scale = 1.5, grow = 4, time = 0.35, color = EMBER })
	end
	if mine then
		LegendKit.shake(if last then 0.9 else 0.5, 0.25)
	end
end

function InfernalFrenzy.back(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local from: Vector3 = data.start
	local to: Vector3 = data.to
	local time: number = data.time
	local n = counts[key] or 1
	counts[key] = nil
	-- any marks left (a skipped target) burn away
	for _, m in pairs(marks[key] or {}) do
		Kit.fade(m, 0.3)
	end
	marks[key] = nil
	if char then
		local c = clip(n)
		LegendKit.startAnim(char, c, c.returnAt)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if (to - from).Magnitude > 0.5 then
			afterimage(char)
			LegendKit.sfx("FrenzyDash", from)
			task.delay(time * 0.5, function()
				streak(from, to, 0.35)
			end)
			if root and LegendKit.isMine(char) then
				LegendKit.moveBody(root, time, function(t)
					local k = math.clamp(t / time, 0, 1)
					return from:Lerp(to, 1 - (1 - k) ^ 2)
				end, nil, "FrenzyVelocity")
			end
		end
		task.delay(time + 0.7, function()
			removeBlades(char, "crumble")
			removeHorns(char)
			LegendKit.aura(char, EMBER, CRIMSON, 3)
		end)
	end
end

return InfernalFrenzy
