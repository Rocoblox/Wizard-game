-- Cleaver of Ruin look (Legendary D4, Demon, great axe, divide the arena; vault Wizard Legendary Abilities.md
-- "Batch 1", W-069). Server: Forms/CleaverRuin.luau decides every hit and owns the solid wall; this only draws.
-- OwnSteps: this module draws the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch1.py (asset VfxKitCleaver). Colours: black iron, magma orange, crimson,
-- white-hot (no pink; menacing, no gore).
--
-- charge : a magma pool bubbles up under the caster; magma climbs into the hands and cools into the great axe (glowing
--          white-hot, then iron with ember veins); ram horns; a dark crimson outline
-- warn   : a burning line races out along the aim and pulses; embers rise off it; the ground rumbles
-- chop   : a small leap and the axe driven into the ground at the line's start: a burst of sparks and magma
-- tear   : the fissure tears from the start to the end, rock thrown up along it; the lava wall rises out of it piece
--          by piece (crusted rock with glowing magma seams), stands WallStay s, then cools dark and sinks away

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Cleaver

local CleaverOfRuin = { OwnSteps = true }

local CRIMSON = Color3.fromRGB(178, 20, 26)
local EMBER = Color3.fromRGB(255, 96, 30)
local MAGMA = Color3.fromRGB(255, 130, 40)
local HOT = Color3.fromRGB(255, 210, 140)
local IRON = Color3.fromRGB(38, 34, 36)
local ROCK = Color3.fromRGB(46, 36, 34)
local SMOKE = Color3.fromRGB(26, 20, 20)
local ASH = Color3.fromRGB(86, 80, 78)

local AXE = {
	{
		name = "CleaverHaft",
		off = Vector3.new(-0.0283, 1.044, 0),
		props = { Material = Enum.Material.Slate, Color = IRON },
	},
	{
		name = "CleaverHead",
		off = Vector3.new(0, 3.9585, -0.8107),
		props = { Material = Enum.Material.Metal, Color = IRON },
	},
	{
		name = "CleaverEdge",
		off = Vector3.new(0, 3.9565, -2.6295),
		props = { Material = Enum.Material.Neon, Color = EMBER },
	},
	{
		name = "CleaverVeins",
		off = Vector3.new(0, 2.8183, -1.1039),
		props = { Material = Enum.Material.Neon, Color = MAGMA },
	},
}
local COLORS = { ash = ASH, ember = EMBER }
local WALL_OFF = Vector3.new(0.0085, 6.4379, 0.0086)
local MAGMA_OFF = Vector3.new(0.0011, 5.6979, 0)
local WALL_H = 12.88 -- the wall mesh's height (studs)
local WALL_LEN = 6.38

local function cfg()
	return Config.Spells.List.CleaverOfRuin
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local axes: { [Instance]: any } = {}
local horns: { [Instance]: any } = {}

local function makeAxe(char: Model)
	if axes[char] then
		return axes[char]
	end
	local made = os.clock()
	local h = LegendKit.weapon(char, AXE, {
		scale = Clip.SCALE,
		colors = COLORS,
		onFrame = function(w, _t)
			-- white-hot when it forms, cooling to iron over 0.8 s; the edge and veins keep glowing
			local k = math.clamp((os.clock() - made) / 0.8, 0, 1)
			for _, n in ipairs({ "CleaverHead", "CleaverHaft" }) do
				local pc = w.byName[n]
				if pc then
					pc.part.Color = HOT:Lerp(IRON, k)
				end
			end
			local v = w.byName.CleaverVeins
			if v then
				v.part.Color = MAGMA:Lerp(HOT, 0.3 + 0.3 * math.sin(os.clock() * 6))
			end
		end,
	})
	axes[char] = h
	local head = h.byName.CleaverHead
	if head then
		Common.emitter(head.part, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(HOT, EMBER),
			Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 5, 0),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 18,
		})
	end
	return h
end

local function removeAxe(char: Instance, style: string)
	local h = axes[char]
	axes[char] = nil
	if h then
		h:remove(style)
	end
end

local function makeHorns(char: Model)
	if horns[char] then
		return
	end
	local h = LegendKit.body(char, {
		{
			name = "CleaverHorns",
			off = Vector3.new(0, 0.318, 0.3813),
			at = "head",
			scale = 0.85,
			grow = 0.25,
			props = { Material = Enum.Material.Slate, Color = Color3.fromRGB(42, 30, 28) },
		},
	}, { life = 9 })
	table.insert(h.extra, LegendKit.tint(char, SMOKE, 0.55, CRIMSON, 9))
	horns[char] = h
end

local function removeHorns(char: Instance)
	local h = horns[char]
	horns[char] = nil
	if h then
		h:remove("crumble", COLORS)
	end
end

function CleaverOfRuin.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = LegendKit.isMine(char)
	local lod = if root then Kit.budget.lod(root.Position, mine) else 1
	if root then
		local g = Ground.find(root.Position, Vector3.yAxis, 8)
		local floor = if g then g.position else root.Position - Vector3.new(0, 3, 0)
		Kit.groundMark("magma", floor, Vector3.yAxis, 7, { color = EMBER, core = HOT, dark = ROCK, life = 3 })
		Mesh.play("LavaPool", {
			cf = Mesh.up(floor + Vector3.new(0, 0.1, 0)),
			scale = 1.6,
			grow = 1.3,
			time = windUp + 1.2,
			color = MAGMA,
			colorTo = CRIMSON,
			alpha = { 0, 1 },
			hold = 0.7,
		})
		LegendKit.sfx("CleaverBubble", root)
		-- magma blobs climbing into the hands
		local n = math.floor(10 * math.clamp(lod, 0.3, 1))
		for i = 1, n do
			local blob = Common.part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * (0.35 + math.random() * 0.3),
				Color = if i % 2 == 0 then MAGMA else EMBER,
			})
			local a0 = math.random() * math.pi * 2
			local r0 = 1.5 + math.random() * 2
			local t0 = windUp * 0.4 * math.random()
			local t1 = t0 + windUp * 0.45
			Kit.every(function(_dt, t)
				if not blob.Parent then
					return false
				end
				local k = math.clamp((t - t0) / (t1 - t0), 0, 1)
				local hd = char:FindFirstChild(if i % 2 == 0 then "RightHand" else "LeftHand") :: BasePart?
				local target = if hd then hd.Position else floor + Vector3.new(0, 3, 0)
				local a = a0 + k * 4
				local p = floor:Lerp(target, k ^ 1.5) + Vector3.new(math.cos(a), 0, math.sin(a)) * r0 * (1 - k)
				blob.CFrame = CFrame.new(p)
				blob.Transparency = if t < t0 then 1 else 0
				if k >= 1 then
					blob:Destroy()
					return false
				end
				return true
			end)
			Common.cleanup(blob, windUp + 0.5)
		end
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeAxe(char)
		makeHorns(char)
		local h = char:FindFirstChild("RightHand") :: BasePart?
		if h then
			local _, a = Common.anchor(CFrame.new(h.Position), 1.5)
			Common.burst(a, 1, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(HOT, EMBER),
				Size = Common.nseq({ { 0, 2 }, { 1, 9 } }),
				Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25),
				Speed = NumberRange.new(0),
			})
			Kit.sparks(a, 26, { color = EMBER, core = HOT })
			LegendKit.sfx("CleaverChop", h)
		end
	end
	task.delay(windUp * 0.7, form)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				removeAxe(char, "fade")
				removeHorns(char)
				LegendKit.endAnim(char, 0.25)
			else
				form()
			end
		end,
	}
end

-- ===== warn: the burning line =====

local lines: { [string]: { BasePart } } = {}
local stages: { [string]: any } = {}

local function lineFrame(a: Vector3, dir: Vector3, along: number, y: number?): CFrame
	local p = a + dir * along
	return CFrame.lookAt(Vector3.new(p.X, y or p.Y, p.Z), Vector3.new(p.X, y or p.Y, p.Z) + dir)
end

function CleaverOfRuin.warn(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local a: Vector3 = data.a
	local dir: Vector3 = data.dir
	local width: number = data.width
	local heights: { number } = data.heights
	local len = (data.b - a).Magnitude
	local count = #heights
	local seg = len / count
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(a, mine)
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		makeAxe(char)
		makeHorns(char)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
			local total = s.WarnTime + s.ChopTime + s.TearTime + 1
			LegendKit.cinematic("CleaverCam", total + 1.4, function(t)
				local k = if t < total then math.clamp(t / 0.8, 0, 1) else 1 - math.clamp((t - total) / 1.4, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(3 * k, 5 * k, 9 * k)
			end)
		end
	end
	LegendKit.sfx("CleaverRumble", a + dir * len / 2)
	stages[key] = Kit.stage({ manual = true, from = a, range = len * 3, worldOnly = true })
	-- the line: per piece a dark scorched band and a glowing core strip, racing out in 0.35 s
	local parts = {}
	for i = 1, count do
		local y = heights[i]
		local cf = lineFrame(a, dir, (i - 0.5) * seg, y + 0.06)
		local band = Common.part({
			Size = Vector3.new(width, 0.05, seg + 0.05),
			CFrame = cf,
			Color = Color3.new(0, 0, 0),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 1,
		})
		local core = Common.part({
			Size = Vector3.new(width * 0.18, 0.08, seg + 0.05),
			CFrame = cf + Vector3.new(0, 0.03, 0),
			Color = EMBER,
			Transparency = 1,
		})
		local edgeL = Common.part({
			Size = Vector3.new(0.18, 0.08, seg + 0.05),
			CFrame = cf * CFrame.new(-width / 2, 0.03, 0),
			Color = CRIMSON,
			Transparency = 1,
		})
		local edgeR = edgeL:Clone()
		edgeR.CFrame = cf * CFrame.new(width / 2, 0.03, 0)
		edgeR.Parent = edgeL.Parent
		for _, p in ipairs({ band, core, edgeL, edgeR }) do
			table.insert(parts, p)
			Common.cleanup(p, s.WarnTime + s.ChopTime + s.TearTime + 2)
		end
		local appear = (i - 1) / count * 0.35
		task.delay(appear, function()
			band.Transparency = 0.45
			core.Transparency = 0
			edgeL.Transparency = 0.2
			edgeR.Transparency = 0.2
		end)
		if i % 2 == 1 then
			local _, att = Common.anchor(cf, s.WarnTime + 2)
			local em = Common.emitter(att, {
				Texture = Common.Tex.Sparkle,
				Color = ColorSequence.new(HOT, EMBER),
				Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.6, 1),
				Speed = NumberRange.new(2, 5),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Rate = math.floor(10 * math.clamp(lod, 0.3, 1)),
			})
			em.Enabled = false
			task.delay(appear, function()
				em.Enabled = true
			end)
			task.delay(s.WarnTime + s.ChopTime, function()
				em.Enabled = false
			end)
		end
	end
	lines[key] = parts
	-- the core pulses brighter toward the chop
	Kit.every(function(_dt, t)
		if t > s.WarnTime + s.ChopTime then
			return false
		end
		local k = math.clamp(t / s.WarnTime, 0, 1)
		local c = EMBER:Lerp(HOT, (0.5 + 0.5 * math.sin(t * (8 + 16 * k))) * k)
		for i = 2, #parts, 4 do
			if parts[i].Parent then
				parts[i].Color = c
			end
		end
		return true
	end)
end

function CleaverOfRuin.chop(data)
	local s = cfg()
	local char: Model = data.caster
	local a: Vector3 = data.a
	local chopTime: number = data.chopTime
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp + s.WarnTime)
	end
	task.delay(chopTime, function()
		LegendKit.sfx("CleaverChop", a)
		local _, att = Common.anchor(CFrame.new(a + Vector3.new(0, 0.5, 0)), 2)
		Kit.starFlash(att, EMBER, 10, 2)
		Kit.sparks(att, 40, { color = EMBER, core = HOT, dir = Vector3.yAxis, spread = 60, gravity = 60 })
		Common.burst(att, 1, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(HOT, EMBER),
			Size = Common.nseq({ { 0, 3 }, { 1, 12 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3),
			Speed = NumberRange.new(0),
		})
		Mesh.play(
			"ShockRing",
			{ cf = Mesh.up(a + Vector3.new(0, 0.3, 0)), scale = 2, grow = 4, time = 0.4, color = EMBER }
		)
		local cam = workspace.CurrentCamera
		if LegendKit.isMine(char) then
			LegendKit.shake(1.3, 0.5)
		elseif cam and (cam.CFrame.Position - a).Magnitude < 40 then
			LegendKit.shake(0.8, 0.4)
		end
	end)
end

-- ===== tear: the fissure and the wall =====

function CleaverOfRuin.tear(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local a: Vector3 = data.from
	local b: Vector3 = data.to
	local dir: Vector3 = data.dir
	local heights: { number } = data.heights
	local tearTime: number = data.tearTime
	local wallH: number = data.wallHeight
	local wallT: number = data.wallThick
	local rise: number = data.wallRise
	local stay: number = data.wallStay
	local len = (b - a).Magnitude
	local count = #heights
	local seg = len / count
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(a, mine)
	local stage = stages[key]
	stages[key] = nil
	if stage then
		stage:pulse()
		task.delay(tearTime + 0.4, function()
			stage:release()
		end)
	end
	local parts = lines[key]
	lines[key] = nil
	if parts then
		Kit.fade(parts, tearTime + 0.3)
	end
	LegendKit.sfx("CleaverRock", a + dir * len / 2)
	local look = Ground.find(a, Vector3.yAxis, 8)
	for i = 1, count do
		local mid = a + dir * ((i - 0.5) * seg)
		local ground = Vector3.new(mid.X, heights[i], mid.Z)
		local passAt = tearTime * (i - 0.5) / count
		-- the tear passes: cracks, rock thrown up, a burst of magma
		task.delay(passAt, function()
			Ground.crack(ground, Vector3.yAxis, 9, { life = stay + 1.5, tint = EMBER })
			Mesh.play("EmberCrack", {
				cf = CFrame.lookAt(ground + Vector3.new(0, 0.1, 0), ground + Vector3.new(0, 0.1, 0) + dir),
				scale = 2.2,
				time = stay + 1.5,
				color = EMBER,
				colorTo = CRIMSON,
				alpha = { 0, 1 },
				hold = 0.8,
			})
			if look and i % 2 == 0 then
				Mesh.throwRocks(ground, Vector3.yAxis, 4, look, math.max(1, math.floor(3 * lod)), 0.9)
			end
			local _, att = Common.anchor(CFrame.new(ground + Vector3.new(0, 0.5, 0)), 2)
			Kit.sparks(att, Kit.budget.count(14, lod), { color = EMBER, core = HOT, dir = Vector3.yAxis, spread = 40 })
			Common.burst(att, 1, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(HOT, EMBER),
				Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.3),
				Speed = NumberRange.new(0),
			})
		end)
		-- the wall piece rises from under the ground once the tear has passed (the server makes it solid then)
		local scaleY = wallH / WALL_H
		local scaleX = (seg + 0.3) / WALL_LEN
		local scaleZ = wallT / 3.19
		local base = CFrame.lookAt(ground, ground + dir) * CFrame.Angles(0, math.pi / 2, 0) -- the mesh's X along dir
		local crust = LegendKit.meshPart("CleaverWall", { Material = Enum.Material.Slate, Color = ROCK })
		local magma = LegendKit.meshPart("CleaverMagma", { Material = Enum.Material.Neon, Color = MAGMA })
		local cs = crust.Size
		crust.Size = Vector3.new(cs.X * scaleX, cs.Y * scaleY, cs.Z * scaleZ)
		local ms = magma.Size
		magma.Size = Vector3.new(ms.X * scaleX, ms.Y * scaleY, ms.Z * scaleZ * 0.96)
		local scale = Vector3.new(scaleX, scaleY, scaleZ)
		local function place(sink: number)
			local down = CFrame.new(0, -sink, 0)
			crust.CFrame = base * down * CFrame.new(WALL_OFF * scale)
			magma.CFrame = base * down * CFrame.new(MAGMA_OFF * scale)
		end
		place(wallH + 1)
		Common.cleanup(crust, passAt + rise + stay + 3)
		Common.cleanup(magma, passAt + rise + stay + 3)
		local startRise = passAt + tearTime / count * 0.5
		local endAll = tearTime + rise + stay
		Kit.every(function(_dt, t)
			if not crust.Parent then
				return false
			end
			if t < startRise then
				return true
			end
			if t < startRise + rise then
				local k = (t - startRise) / rise
				k = 1 - (1 - k) ^ 3
				place((wallH + 1) * (1 - k) - 0.3 * math.sin(k * math.pi))
				return true
			end
			if t < endAll then
				place(0)
				magma.Color = MAGMA:Lerp(HOT, 0.25 + 0.25 * math.sin(t * 5 + i))
				return true
			end
			-- cools dark, cracks, sinks
			local k = math.clamp((t - endAll) / 0.8, 0, 1)
			magma.Color = MAGMA:Lerp(ROCK, k)
			place((wallH + 1) * k * k)
			crust.Transparency = k * 0.5
			if k >= 1 then
				crust:Destroy()
				magma:Destroy()
				return false
			end
			return true
		end)
		-- heat: embers and dark smoke off the top of the wall
		if i % 2 == 1 or lod > 0.7 then
			task.delay(startRise + rise * 0.5, function()
				local _, att = Common.anchor(CFrame.new(ground + Vector3.new(0, wallH, 0)), stay + 2)
				local em = Common.emitter(att, {
					Texture = Common.Tex.Sparkle,
					Color = ColorSequence.new(HOT, EMBER),
					Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
					Lifetime = NumberRange.new(0.8, 1.4),
					Speed = NumberRange.new(2, 5),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(30, 30),
					Rate = math.floor(8 * math.clamp(lod, 0.3, 1)),
				})
				local sm = Common.emitter(att, {
					Texture = Common.Tex.Glow,
					Color = ColorSequence.new(SMOKE),
					LightEmission = 0,
					Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 0.7 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.6),
					Speed = NumberRange.new(2, 4),
					EmissionDirection = Enum.NormalId.Top,
					Rate = math.floor(4 * math.clamp(lod, 0.3, 1)),
				})
				task.delay(endAll - startRise - rise * 0.5, function()
					em.Enabled = false
					sm.Enabled = false
				end)
			end)
		end
	end
	-- the bubbling and the wall's glow on the ground
	task.delay(tearTime, function()
		LegendKit.sfx("CleaverBubble", a + dir * len / 2)
		Kit.floorLight(a + dir * len / 2, EMBER, len * 0.6, 3, rise + stay)
	end)
	-- the axe is wrenched out, then crumbles to ash; the horns go
	if char then
		task.delay(clip().length - clip().impact - 0.3, function()
			removeAxe(char, "crumble")
			removeHorns(char)
			LegendKit.aura(char, EMBER, CRIMSON, 3)
		end)
	end
end

return CleaverOfRuin
