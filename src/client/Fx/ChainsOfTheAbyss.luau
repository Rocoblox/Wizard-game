-- Chains of the Abyss look (Legendary D2, Demon, chains, lockdown; vault Wizard Legendary Abilities.md "Batch 2",
-- W-070). Server: Forms/ChainsAbyss.luau decides every hit; this only draws. OwnSteps: this module draws the charge
-- and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch2.py (asset VfxKitChains) and the kit's ChainLink. Colours: black
-- iron, crimson cracks, ember.
--
-- charge : red cracks open round the caster's feet; black chains coil up both forearms out of them, a spiked iron
--          cuff on each wrist; short horns, a dark crimson tint
-- warn   : glowing red cracks spread over the circle (the ChainsSigil turning in it, rings closing in), embers and
--          red light rising out of the cracks; the ground rumbles
-- bind   : black chains burst up out of the cracks and wrap every bound body (a spiked cuff round the waist), more
--          chains whip up across the circle, barbed heads swaying
-- drag   : the chains yank down into the ground; a red shock ring, cracks and broken chain links left behind
--          (LeftoverStay); the arm chains rust and crumble

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Chains

local ChainsOfTheAbyss = { OwnSteps = true }

local CRIMSON = Color3.fromRGB(190, 22, 28)
local EMBER = Color3.fromRGB(255, 90, 36)
local HOT = Color3.fromRGB(255, 190, 140)
local IRON = Color3.fromRGB(34, 31, 33)
local RUST = Color3.fromRGB(96, 52, 36)
local SMOKE = Color3.fromRGB(24, 18, 18)
local ASH = Color3.fromRGB(86, 80, 78)

local LINK = Vector3.new(0.6, 0.13, 0.99) -- ChainLink's kit size (long along Z)
local COLORS = { ash = ASH, ember = EMBER }

local function cfg()
	return Config.Spells.List.ChainsOfTheAbyss
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

-- ===== a chain of links along a path =====

local function link(scale: number, hot: boolean?): BasePart
	return LegendKit.meshPart("ChainLink", {
		Material = if hot then Enum.Material.Neon else Enum.Material.Metal,
		Color = if hot then EMBER else IRON,
		Size = LINK * scale,
	})
end

-- Places links every `step` studs along pts (a list of points); returns the links in order and their frames.
local function chainAlong(pts: { Vector3 }, scale: number, hotFirst: number?): ({ BasePart }, { CFrame })
	local links, frames = {}, {}
	local step = LINK.Z * scale * 0.78
	local carry = 0
	local n = 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local seg = b - a
		local len = seg.Magnitude
		if len > 1e-3 then
			local d = seg.Unit
			local at = carry
			while at < len do
				n += 1
				local p = a + d * at
				local cf = CFrame.lookAt(p, p + d) * CFrame.Angles(0, 0, if n % 2 == 0 then math.pi / 2 else 0)
				local l = link(scale, hotFirst ~= nil and n <= hotFirst)
				l.CFrame = cf
				table.insert(links, l)
				table.insert(frames, cf)
				at += step
			end
			carry = at - len
		end
	end
	return links, frames
end

-- ===== the arm chains, the horns =====

local arms: { [Instance]: any } = {}
local horns: { [Instance]: any } = {}

-- a spiral of links up each forearm from the wrist and a spiked cuff, following the posed hands
local function makeArms(char: Model, grow: number)
	if arms[char] then
		return
	end
	local h = { parts = {}, alive = true }
	local sides = {}
	for _, side in ipairs({ "Right", "Left" }) do
		local list = {}
		for i = 1, 9 do
			local l = link(0.5, i <= 2)
			l.Transparency = 1
			table.insert(list, l)
			table.insert(h.parts, l)
		end
		local cuff = LegendKit.meshPart("ChainsShackle", { Material = Enum.Material.Metal, Color = IRON })
		cuff.Size = Vector3.new(0.85, 0.2, 0.74)
		cuff.Transparency = 1
		table.insert(h.parts, cuff)
		sides[side] = { links = list, cuff = cuff }
	end
	for _, p in ipairs(h.parts) do
		Common.cleanup(p, 12)
	end
	local t0 = os.clock()
	h.stop = LegendKit.follow(char, function(frames, _ch)
		if not h.alive then
			return
		end
		local k = math.clamp((os.clock() - t0) / grow, 0, 1)
		for side, s in pairs(sides) do
			local hand = (frames and frames[side .. "Hand"])
				or (function()
					local p = char:FindFirstChild(side .. "Hand") :: BasePart?
					return p and p.CFrame
				end)()
			if hand then
				local shown = math.floor(#s.links * k + 0.5)
				for i, l in ipairs(s.links) do
					-- in the hand's space the forearm runs up +Y toward the elbow
					local u = (i - 1) / (#s.links - 1)
					local a = u * math.pi * 4 + (if side == "Left" then math.pi else 0)
					local r = 0.36
					local p = Vector3.new(math.cos(a) * r, 0.15 + 1.15 * u, math.sin(a) * r)
					local tangent =
						Vector3.new(-math.sin(a) * r * 4 * math.pi, 1.15, math.cos(a) * r * 4 * math.pi).Unit
					l.CFrame = hand
						* CFrame.lookAt(p, p + tangent)
						* CFrame.Angles(0, 0, if i % 2 == 0 then 1.57 else 0)
					l.Transparency = if i <= shown then 0 else 1
				end
				s.cuff.CFrame = hand * CFrame.new(0, 0.25, 0)
				s.cuff.Transparency = if k > 0.15 then 0 else 1
			end
		end
	end)
	arms[char] = h
end

local function removeArms(char: Instance)
	local h = arms[char]
	arms[char] = nil
	if not h or not h.alive then
		return
	end
	h.alive = false
	h.stop()
	-- rust and crumble
	for i, p in ipairs(h.parts) do
		task.delay(i * 0.03, function()
			if p.Parent then
				p.Material = Enum.Material.Slate
				Common.tween(p, 0.3, { Color = RUST })
				Kit.fade(p, 0.5, { delay = 0.15 })
			end
		end)
	end
	local anyPart = h.parts[1]
	if anyPart and anyPart.Parent then
		local _, a = Common.anchor(anyPart.CFrame, 1.5)
		Common.burst(a, 10, {
			Texture = Common.Tex.Square,
			Color = ColorSequence.new(RUST, ASH),
			Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(1, 4),
			Acceleration = Vector3.new(0, -20, 0),
			SpreadAngle = Vector2.new(180, 180),
		})
	end
end

local function makeHorns(char: Model)
	if horns[char] then
		return
	end
	local h = LegendKit.body(char, {
		{
			name = "ChainsHorns",
			off = Vector3.new(0, 0.7975, -0.0862),
			at = "head",
			scale = 0.8,
			grow = 0.25,
			props = { Material = Enum.Material.Slate, Color = Color3.fromRGB(38, 28, 26) },
		},
	}, { life = 10 })
	table.insert(h.extra, LegendKit.tint(char, SMOKE, 0.55, CRIMSON, 10))
	horns[char] = h
end

local function removeHorns(char: Instance)
	local h = horns[char]
	horns[char] = nil
	if h then
		h:remove("crumble", COLORS)
	end
end

-- ===== charge =====

function ChainsOfTheAbyss.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local g = Ground.find(root.Position, Vector3.yAxis, 8)
		local floor = if g then g.position else root.Position - Vector3.new(0, 3, 0)
		local n = if g then g.normal else Vector3.yAxis
		Ground.crack(floor, n, 9, { life = windUp + 2, tint = CRIMSON })
		local sig = LegendKit.meshPart("ChainsSigil", { Material = Enum.Material.Neon, Color = CRIMSON })
		sig.Size = Vector3.new(7, 0.05, 7)
		sig.CFrame = CFrame.new(floor + n * 0.06)
		Kit.fade(sig, 0.6, { delay = windUp + 0.6 })
		Kit.floorLight(floor, CRIMSON, 12, 2, windUp + 0.8)
		local _, a = Common.anchor(CFrame.new(floor + n * 0.3), windUp + 1)
		local em = Common.emitter(a, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(HOT, EMBER),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(30, 30),
			Rate = 30,
		})
		task.delay(windUp, function()
			em.Enabled = false
		end)
		LegendKit.sfx("ChainsRattle", root, windUp * 0.15)
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeArms(char, 0.35)
		makeHorns(char)
	end
	task.delay(windUp * 0.3, form)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				removeArms(char)
				removeHorns(char)
				LegendKit.endAnim(char, 0.25)
			else
				form()
			end
		end,
	}
end

-- ===== warn: the cracks spread =====

local circles: { [string]: any } = {}
local bound: { [string]: { BasePart } } = {}

function ChainsOfTheAbyss.warn(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local warnTime: number = data.warnTime
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	circles[key] = LegendKit.circle(point, normal, r, {
		sigil = "ChainsSigil",
		color = CRIMSON,
		core = EMBER,
		dark = Color3.fromRGB(20, 6, 6),
		life = warnTime + s.DragDelay + 0.3,
		every = 0.35,
		spin = 0.35,
	})
	-- the cracks spreading out from the middle to the edge
	for i = 1, 4 do
		task.delay(warnTime * (i - 1) / 5, function()
			Ground.crack(point, normal, r * 0.55 * i, { life = warnTime + s.DragDelay + 1, tint = CRIMSON })
		end)
	end
	-- embers and red light rising out of the cracks, more toward the bind
	Kit.every(function(_dt, t)
		if t > warnTime then
			return false
		end
		if math.random() < (0.25 + 0.6 * t / warnTime) * lod then
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * r
			local p = point + Vector3.new(math.cos(a) * d, 0.2, math.sin(a) * d)
			local _, at = Common.anchor(CFrame.new(p), 1.2)
			Common.burst(at, 3, {
				Texture = Common.Tex.Sparkle,
				Color = ColorSequence.new(HOT, CRIMSON),
				Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.5, 0.9),
				Speed = NumberRange.new(4, 10),
				SpreadAngle = Vector2.new(15, 15),
			})
		end
		return true
	end)
	LegendKit.sfx("ChainsCrack", point)
	LegendKit.sfx("ChainsCrack", point, warnTime * 0.6)
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		makeArms(char, 0.01)
		makeHorns(char)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			local f = Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z)
			if f.Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
			end
			local total = warnTime + s.DragDelay
			LegendKit.cinematic("ChainsCam", total + 1.4, function(t)
				local k = if t < total then math.clamp(t / 0.6, 0, 1) else 1 - math.clamp((t - total) / 1.4, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(0, 5 * k, 9 * k)
			end)
		end
	end
end

-- ===== bind: the chains burst up =====

-- a chain whipping up out of the ground at `base` to `top`, the links appearing from the ground up over `rise` s
local function risingChain(pts: { Vector3 }, rise: number, scale: number, barb: boolean): { BasePart }
	local links = chainAlong(pts, scale, 2)
	for i, l in ipairs(links) do
		l.Transparency = 1
		task.delay(rise * (i - 1) / math.max(#links, 1), function()
			if l.Parent then
				l.Transparency = 0
			end
		end)
	end
	if barb and #pts >= 2 then
		local tip = pts[#pts]
		local d = (tip - pts[#pts - 1]).Unit
		local b = LegendKit.meshPart("ChainsBarb", { Material = Enum.Material.Metal, Color = IRON })
		b.Size = Vector3.new(0.66, 1.85, 0.76) * scale * 1.1
		b.CFrame = CFrame.lookAt(tip, tip + d) * CFrame.Angles(-math.pi / 2, 0, 0)
		b.Transparency = 1
		task.delay(rise, function()
			if b.Parent then
				b.Transparency = 0
			end
		end)
		table.insert(links, b)
	end
	return links
end

function ChainsOfTheAbyss.bind(data)
	local key = LegendKit.key(data)
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local dragDelay: number = data.dragDelay or 1.2
	local mine = LegendKit.isMine(data.caster)
	local lod = Kit.budget.lod(point, mine)
	local life = dragDelay + 0.6
	local list: { BasePart } = {}
	local function keep(parts: { BasePart })
		for _, p in ipairs(parts) do
			table.insert(list, p)
			Common.cleanup(p, life + 0.5)
		end
	end
	LegendKit.sfx("ChainsRattle", point)
	LegendKit.sfx("ChainsClank", point, 0.05)
	local up = Mesh.up(point + normal * 0.2, normal)
	Mesh.play("JaggedRing", { cf = up, scale = r * 0.3, grow = 1.5, time = 0.45, color = EMBER, alpha = { 0.2, 1 } })
	Kit.floorLight(point, CRIMSON, r * 2.2, 4, life)
	-- chains whipping up across the circle, barbed heads swaying
	local n = math.floor(14 * math.clamp(lod, 0.4, 1))
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		local d = r * (0.3 + math.random() * 0.65)
		local base = point + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local h = 6 + math.random() * 5
		local lean = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3
		local pts = {}
		for k = 0, 6 do
			local u = k / 6
			table.insert(pts, base + lean * u * u + Vector3.new(math.sin(u * 5 + i) * 0.4, h * u, 0))
		end
		local links = risingChain(pts, 0.18, 1.8, true)
		keep(links)
		-- a gentle sway while they stand
		local frames0 = {}
		for _, l in ipairs(links) do
			table.insert(frames0, l.CFrame)
		end
		local seed = math.random() * 10
		Kit.every(function(_dt, t)
			if t > life or not links[1].Parent then
				return false
			end
			for j, l in ipairs(links) do
				local rel = frames0[j].Position - base
				local sway = math.sin(t * 2.5 + seed) * 0.05 * rel.Y
				l.CFrame = frames0[j] + Vector3.new(sway, 0, sway * 0.5)
			end
			return true
		end)
		local _, at = Common.anchor(CFrame.new(base), 1)
		Common.smoke(at, 4, Color3.fromRGB(40, 30, 28), { Speed = NumberRange.new(4, 8) })
	end
	-- the bound bodies: chains from the ground spiralling round them, a spiked cuff round the waist
	for _, victim in ipairs(data.victims or {}) do
		local vRoot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot then
			Kit.hitOverlay(victim, CRIMSON, 0.5)
			local c = vRoot.Position
			local feet = Vector3.new(c.X, point.Y, c.Z)
			for j = 1, 3 do
				local a0 = j / 3 * math.pi * 2
				local pts = {}
				for k = 0, 14 do
					local u = k / 14
					local a = a0 + u * math.pi * 2.2
					local rr = 2.6 - 1.4 * math.min(u * 2, 1)
					table.insert(pts, feet + Vector3.new(math.cos(a) * rr, 0.1 + 3.6 * u, math.sin(a) * rr))
				end
				keep(risingChain(pts, 0.22, 1.0, false))
			end
			local cuff = LegendKit.meshPart("ChainsShackle", { Material = Enum.Material.Metal, Color = IRON })
			cuff.Size = Vector3.new(3.4, 0.5, 2.95)
			cuff.CFrame = CFrame.new(c + Vector3.new(0, -0.2, 0))
			keep({ cuff })
			local _, at = Common.anchor(CFrame.new(c), 1)
			Kit.sparks(at, 14, { color = EMBER, core = HOT })
		end
	end
	bound[key] = list
	local cam = workspace.CurrentCamera
	if mine then
		LegendKit.shake(0.7, 0.3)
	elseif cam and (cam.CFrame.Position - point).Magnitude < r * 4 then
		LegendKit.shake(0.4, 0.25)
	end
end

-- ===== drag: down into the ground =====

function ChainsOfTheAbyss.drag(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local stay: number = data.stay or 4
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	local circle = circles[key]
	circles[key] = nil
	if circle then
		circle:finish(0.3)
	end
	-- every chain yanked down into the ground
	local list = bound[key] or {}
	bound[key] = nil
	for _, p in ipairs(list) do
		if p.Parent then
			local cf = p.CFrame
			local depth = math.max(cf.Position.Y - point.Y, 0) + 1
			Kit.every(function(_dt, t)
				if not p.Parent then
					return false
				end
				local k = math.clamp(t / 0.22, 0, 1)
				p.CFrame = cf - Vector3.new(0, depth * k * k, 0)
				if k >= 1 then
					p:Destroy()
					return false
				end
				return true
			end)
		end
	end
	LegendKit.sfx("ChainsClank", point)
	LegendKit.sfx("ChainsSlam", point, 0.05)
	local up = Mesh.up(point + normal * 0.2, normal)
	local _, a = Common.anchor(CFrame.new(point + normal), 2)
	Kit.starFlash(a, CRIMSON, r * 1.2, 2)
	Mesh.play("ShockRing", {
		cf = up,
		scale = 1,
		grow = r * 2 / 2.2,
		time = 0.45,
		color = EMBER,
		colorTo = CRIMSON,
		alpha = { 0.1, 1 },
	})
	Mesh.play("JaggedRing", { cf = up, scale = r * 0.25, grow = 1.6, time = 0.5, color = CRIMSON, alpha = { 0.1, 1 } })
	Ground.impact(point, normal, r * 0.45, { life = stay, tint = CRIMSON })
	Kit.floorLight(point, CRIMSON, r * 2, 4, 1.2)
	for _, victim in ipairs(data.victims or {}) do
		local vRoot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot then
			local _, at = Common.anchor(CFrame.new(vRoot.Position), 1.5)
			Kit.sparks(at, 18, { color = EMBER, core = HOT, speed = { 20, 40 } })
			Common.smoke(at, 6, Color3.fromRGB(40, 30, 28), { Speed = NumberRange.new(6, 12) })
			Kit.hitOverlay(victim, CRIMSON, 0.4)
		end
	end
	-- broken chain links left on the ground, cooling
	local nLinks = math.floor(18 * math.clamp(lod, 0.3, 1))
	for _ = 1, nLinks do
		local ang = math.random() * math.pi * 2
		local d = math.sqrt(math.random()) * r * 0.9
		local p = point + Vector3.new(math.cos(ang) * d, 0.08, math.sin(ang) * d)
		local l = link(0.9, math.random() < 0.3)
		l.CFrame = CFrame.new(p) * CFrame.Angles(0, math.random() * 6.28, math.rad(80 + math.random() * 20))
		Common.cleanup(l, stay + 1)
		if l.Material == Enum.Material.Neon then
			Common.tween(l, stay * 0.6, { Color = IRON })
		end
		Kit.fade(l, 0.6, { delay = stay })
	end
	local cam = workspace.CurrentCamera
	if mine then
		LegendKit.shake(1.1, 0.45)
	elseif cam and (cam.CFrame.Position - point).Magnitude < r * 4 then
		LegendKit.shake(0.7, 0.35)
	end
	if char then
		task.delay(0.6, function()
			removeArms(char)
			removeHorns(char)
			LegendKit.aura(char, CRIMSON, EMBER, 3)
		end)
	end
end

return ChainsOfTheAbyss
