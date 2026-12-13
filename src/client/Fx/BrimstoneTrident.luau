-- Brimstone Trident look (Legendary D5, Demon, trident, launcher; vault Wizard Legendary Abilities.md "Batch 2",
-- W-070). Server: Forms/BrimstoneTrident.luau decides every hit; this only draws. OwnSteps: this module draws the
-- charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch2.py (asset VfxKitTrident). Colours: black iron, lava orange,
-- sulphur yellow, steam.
--
-- charge : lava drips UP out of the ground into the raised right hand and hardens into the trident (white-hot,
--          cooling to iron, molten prongs dripping); a crown of horns
-- warn   : a ring of steaming vents cracks open at the target (TridentSigil turning, vents rising out of the ground,
--          steam and sulphur glow building toward the blast); the trident raised overhead
-- erupt  : the trident is driven down; fire geysers roar up out of every vent and the ground in the ring, a flash and
--          shock ring; thrown bodies trail fire; steaming vents and scorched ground stay (LeftoverStay)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Trident

local BrimstoneTrident = { OwnSteps = true }

local CRIMSON = Color3.fromRGB(178, 20, 26)
local LAVA = Color3.fromRGB(255, 110, 30)
local SULPHUR = Color3.fromRGB(255, 200, 70)
local HOT = Color3.fromRGB(255, 225, 170)
local IRON = Color3.fromRGB(36, 32, 34)
local ROCK = Color3.fromRGB(40, 32, 30)
local STEAM = Color3.fromRGB(210, 205, 200)
local ASH = Color3.fromRGB(86, 80, 78)

local TRIDENT = {
	{ name = "TridentHaft", off = Vector3.new(0, -0.15, 0), props = { Material = Enum.Material.Slate, Color = IRON } },
	{ name = "TridentHead", off = Vector3.new(0, 4.7, 0), props = { Material = Enum.Material.Metal, Color = IRON } },
	{
		name = "TridentEdge",
		off = Vector3.new(0, 4.8199, -0.0604),
		props = { Material = Enum.Material.Neon, Color = LAVA },
	},
}
local VENT = Vector3.new(3, 0.79, 3) -- TridentVent's kit size
local VENT_GLOW = Vector3.new(3.07, 0.75, 2.96)
local GLOW_OFF = Vector3.new(-0.0097, -0.0052, -0.0167) -- the glow's centre from the vent's
local COLORS = { ash = ASH, ember = LAVA }

local function cfg()
	return Config.Spells.List.BrimstoneTrident
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local tridents: { [Instance]: any } = {}
local crowns: { [Instance]: any } = {}

local function makeTrident(char: Model)
	if tridents[char] then
		return tridents[char]
	end
	local made = os.clock()
	local h = LegendKit.weapon(char, TRIDENT, {
		scale = Clip.SCALE,
		colors = COLORS,
		onFrame = function(w, _t)
			-- white-hot when it forms, cooling to iron over 0.9 s; the prongs keep glowing
			local k = math.clamp((os.clock() - made) / 0.9, 0, 1)
			for _, n in ipairs({ "TridentHead", "TridentHaft" }) do
				local pc = w.byName[n]
				if pc then
					pc.part.Color = HOT:Lerp(IRON, k)
				end
			end
			local e = w.byName.TridentEdge
			if e then
				e.part.Color = LAVA:Lerp(SULPHUR, 0.3 + 0.3 * math.sin(os.clock() * 7))
			end
		end,
	})
	tridents[char] = h
	local head = h.byName.TridentHead
	if head then
		-- lava dripping off the prongs
		Common.emitter(head.part, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(SULPHUR, LAVA),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.05 } }),
			Lifetime = NumberRange.new(0.4, 0.7),
			Speed = NumberRange.new(0, 1),
			Acceleration = Vector3.new(0, -40, 0),
			SpreadAngle = Vector2.new(20, 20),
			Rate = 14,
		})
	end
	return h
end

local function removeTrident(char: Instance, style: string)
	local h = tridents[char]
	tridents[char] = nil
	if h then
		h:remove(style)
	end
end

local function makeCrown(char: Model)
	if crowns[char] then
		return
	end
	local h = LegendKit.body(char, {
		{
			name = "TridentCrown",
			off = Vector3.new(-0.0012, 0.8889, -0.0597),
			at = "head",
			scale = 0.8,
			grow = 0.25,
			props = { Material = Enum.Material.Slate, Color = Color3.fromRGB(40, 28, 26) },
		},
	}, { life = 10 })
	table.insert(h.extra, LegendKit.tint(char, Color3.fromRGB(40, 14, 10), 0.6, LAVA, 10))
	-- lava dripping off the crown
	local crown = h.pieces[1] and h.pieces[1].part
	if crown then
		table.insert(
			h.extra,
			Common.emitter(crown, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(SULPHUR, LAVA),
				Size = Common.nseq({ { 0, 0.22 }, { 1, 0.05 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
				Speed = NumberRange.new(0, 1),
				Acceleration = Vector3.new(0, -30, 0),
				Rate = 8,
			})
		)
	end
	crowns[char] = h
end

local function removeCrown(char: Instance)
	local h = crowns[char]
	crowns[char] = nil
	if h then
		h:remove("crumble", COLORS)
	end
end

-- ===== charge: lava drips up into the hand =====

function BrimstoneTrident.charge(data, windUp: number)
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
		Mesh.play("LavaPool", {
			cf = Mesh.up(floor + Vector3.new(0, 0.1, 0)),
			scale = 1.3,
			grow = 1.2,
			time = windUp + 1,
			color = LAVA,
			colorTo = CRIMSON,
			alpha = { 0, 1 },
			hold = 0.7,
		})
		Kit.floorLight(floor, LAVA, 12, 2, windUp + 0.8)
		LegendKit.sfx("TridentForge", root)
		-- drops of lava falling UP into the right hand, stretched along their path
		local n = math.floor(16 * math.clamp(lod, 0.3, 1))
		for _ = 1, n do
			local drop =
				Common.part({ Material = Enum.Material.Neon, Color = if math.random() < 0.5 then LAVA else SULPHUR })
			local a0 = math.random() * math.pi * 2
			local r0 = 0.8 + math.random() * 1.8
			local t0 = windUp * 0.55 * math.random()
			local t1 = t0 + 0.3 + math.random() * 0.15
			Common.cleanup(drop, windUp + 0.5)
			Kit.every(function(_dt, t)
				if not drop.Parent then
					return false
				end
				local hd = char:FindFirstChild("RightHand") :: BasePart?
				local target = if hd then hd.Position else floor + Vector3.new(0, 4, 0)
				local start = floor + Vector3.new(math.cos(a0) * r0, 0, math.sin(a0) * r0)
				local k = math.clamp((t - t0) / (t1 - t0), 0, 1)
				local p = start:Lerp(target, k * k)
				local v = (target - start).Unit
				drop.Size = Vector3.new(0.18, 0.18, 0.5 + 0.8 * k)
				drop.CFrame = CFrame.lookAt(p, p + v)
				drop.Transparency = if t < t0 then 1 else 0
				if k >= 1 then
					drop:Destroy()
					return false
				end
				return true
			end)
		end
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeTrident(char)
		makeCrown(char)
		local h = char:FindFirstChild("RightHand") :: BasePart?
		if h then
			local _, a = Common.anchor(CFrame.new(h.Position), 1.5)
			Common.burst(a, 1, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(HOT, LAVA),
				Size = Common.nseq({ { 0, 2 }, { 1, 8 } }),
				Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25),
				Speed = NumberRange.new(0),
			})
			Kit.sparks(a, 24, { color = LAVA, core = HOT })
		end
	end
	task.delay(windUp * 0.7, form)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				removeTrident(char, "fade")
				removeCrown(char)
				LegendKit.endAnim(char, 0.25)
			else
				form()
			end
		end,
	}
end

-- ===== warn: the ring of vents =====

local warns: { [string]: any } = {}

local function vent(cf: CFrame, scale: number, life: number)
	local rock =
		LegendKit.meshPart("TridentVent", { Material = Enum.Material.Basalt, Color = ROCK, Size = VENT * scale })
	local glow =
		LegendKit.meshPart("TridentVentGlow", { Material = Enum.Material.Neon, Color = LAVA, Size = VENT_GLOW * scale })
	local final = cf * CFrame.new(0, VENT.Y * scale / 2 - 0.15, 0)
	local sunk = final - Vector3.new(0, VENT.Y * scale, 0)
	rock.CFrame = sunk
	glow.CFrame = sunk * CFrame.new(GLOW_OFF * scale)
	Common.cleanup(rock, life + 1)
	Common.cleanup(glow, life + 1)
	Kit.every(function(_dt, t)
		if not rock.Parent then
			return false
		end
		local k = math.clamp(t / 0.35, 0, 1)
		k = 1 - (1 - k) ^ 3
		local c = sunk:Lerp(final, k)
		rock.CFrame = c
		glow.CFrame = c * CFrame.new(GLOW_OFF * scale)
		return k < 1
	end)
	local _, a = Common.anchor(final * CFrame.new(0, VENT.Y * scale * 0.5, 0), life + 1)
	local steam = Common.emitter(a, {
		Texture = Common.Tex.Smoke,
		Color = ColorSequence.new(STEAM),
		LightEmission = 0,
		Size = Common.nseq({ { 0, 1.2 * scale }, { 1, 4 * scale } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.9, 1.4),
		Speed = NumberRange.new(5, 9),
		SpreadAngle = Vector2.new(12, 12),
		Rate = 6,
	})
	return { rock = rock, glow = glow, steam = steam, top = final.Position + Vector3.new(0, VENT.Y * scale * 0.5, 0) }
end

function BrimstoneTrident.warn(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local warnTime: number = data.warnTime
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	local stay = s.LeftoverStay
	local circle = LegendKit.circle(point, normal, r, {
		sigil = "TridentSigil",
		color = CRIMSON,
		core = LAVA,
		dark = Color3.fromRGB(30, 12, 6),
		life = warnTime + 0.1,
		every = 0.32,
		spin = -0.4,
	})
	local vents = {}
	local n = 8
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local p = point + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.75
		local g = Ground.find(p + Vector3.new(0, 3, 0), Vector3.yAxis, 8)
		local at = if g then g.position else p
		task.delay(warnTime * 0.4 * (i - 1) / n, function()
			table.insert(vents, vent(CFrame.new(at) * CFrame.Angles(0, math.random() * 6.28, 0), 1.15, warnTime + stay))
		end)
	end
	table.insert(vents, vent(CFrame.new(point), 1.5, warnTime + stay))
	warns[key] = { circle = circle, vents = vents }
	-- the steam and the sulphur glow building toward the blast
	local light = Kit.floorLight(point, LAVA, r * 2, 1, warnTime + 0.2)
	Kit.every(function(_dt, t)
		if t > warnTime then
			return false
		end
		local k = t / warnTime
		for _, v in ipairs(vents) do
			v.steam.Rate = (6 + 30 * k) * lod
			v.glow.Color = LAVA:Lerp(SULPHUR, k * (0.6 + 0.4 * math.sin(t * 18)))
		end
		if light and light.Parent then
			light.Brightness = 1 + 2.5 * k
		end
		return true
	end)
	LegendKit.sfx("TridentHiss", point)
	LegendKit.sfx("TridentHiss", point, warnTime * 0.55)
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		makeTrident(char)
		makeCrown(char)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			local f = Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z)
			if f.Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
			end
			LegendKit.cinematic("TridentCam", warnTime + 2.6, function(t)
				local k = if t < warnTime + 1.2
					then math.clamp(t / 0.6, 0, 1)
					else 1 - math.clamp((t - warnTime - 1.2) / 1.4, 0, 1)
				k = k * k * (3 - 2 * k)
				-- pulled back, then up as the bodies are thrown
				local lift = math.clamp((t - warnTime) / 0.8, 0, 1)
				return CFrame.new(0, (4 + 6 * lift) * k, 10 * k)
			end)
		end
	end
end

-- ===== erupt: the geysers =====

local function geyser(base: Vector3, height: number, width: number, delay: number)
	task.delay(delay, function()
		local up = Mesh.up(base + Vector3.new(0, height * 0.5, 0))
		if Mesh.has("FlameJet") then
			Mesh.play("FlameJet", {
				cf = up,
				scale = Vector3.new(width / 2.2, height / 6, width / 2.2), -- (FlameJet is 2.2 x 6 x 2.2 at scale 1)
				grow = Vector3.new(0.6, 1.25, 0.6),
				time = 0.75,
				hold = 0.35,
				color = SULPHUR,
				colorTo = LAVA,
				alpha = { 0.05, 1 },
			})
			Mesh.play("FlameJet", {
				cf = up,
				scale = Vector3.new(width * 0.45 / 2.2, height / 5.5, width * 0.45 / 2.2),
				grow = Vector3.new(0.6, 1.3, 0.6),
				time = 0.4,
				hold = 0.3,
				color = HOT,
				alpha = { 0, 1 },
			})
		end
		local _, a = Common.anchor(CFrame.new(base + Vector3.new(0, 0.5, 0)), 2)
		Common.burst(a, 14, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(SULPHUR, LAVA),
			Size = Common.nseq({ { 0, width * 0.8 }, { 1, width * 0.2 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(height * 1.2, height * 2),
			SpreadAngle = Vector2.new(8, 8),
			Acceleration = Vector3.new(0, -30, 0),
		})
		Common.smoke(a, 5, Color3.fromRGB(50, 40, 36), { Speed = NumberRange.new(10, 20) })
		Kit.sparks(a, 10, { color = LAVA, core = SULPHUR, speed = { 30, 60 } })
	end)
end

function BrimstoneTrident.erupt(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local stay: number = data.stay or 4
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	local w = warns[key]
	warns[key] = nil
	if char then
		LegendKit.startAnim(char, clip(), clip().eruptAt)
	end
	LegendKit.sfx("TridentWhump", point)
	LegendKit.sfx("TridentGeyser", point, 0.03)
	local up = Mesh.up(point + normal * 0.2, normal)
	local _, a = Common.anchor(CFrame.new(point + normal * 1.5), 3)
	Kit.starFlash(a, SULPHUR, r * 1.5, 3)
	Mesh.play("ShockRing", {
		cf = up,
		scale = 1,
		grow = r * 2.2 / 2.2,
		time = 0.45,
		color = SULPHUR,
		colorTo = LAVA,
		alpha = { 0.1, 1 },
	})
	-- geysers out of every vent, then more out of the ground between
	if w then
		w.circle:finish(0.1)
		for i, v in ipairs(w.vents) do
			geyser(v.top, if i == #w.vents then 30 else 24, if i == #w.vents then 6 else 4.5, 0.02 * i)
			v.glow.Color = SULPHUR
			Common.tween(v.glow, stay, { Color = CRIMSON })
			Kit.fade({ v.rock, v.glow }, 0.8, { delay = stay })
			-- the vents keep steaming, thinning out
			v.steam.Rate = 14 * lod
			task.delay(stay * 0.6, function()
				v.steam.Enabled = false
			end)
			-- sinking back into the ground at the end
			task.delay(stay - 0.4, function()
				if v.rock.Parent then
					Common.tween(v.rock, 1, { CFrame = v.rock.CFrame - Vector3.new(0, 1, 0) })
					Common.tween(v.glow, 1, { CFrame = v.glow.CFrame - Vector3.new(0, 1, 0) })
				end
			end)
		end
	end
	local extra = math.floor(7 * math.clamp(lod, 0.3, 1))
	for i = 1, extra do
		local ang = math.random() * math.pi * 2
		local d = math.sqrt(math.random()) * r * 0.9
		geyser(point + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d), 16 + math.random() * 8, 3, 0.05 + 0.04 * i)
	end
	Ground.impact(point, normal, r * 0.5, { life = stay, tint = LAVA })
	Kit.floorLight(point, LAVA, r * 2.6, 6, 1.4)
	-- thrown bodies trail fire
	for _, victim in ipairs(data.victims or {}) do
		local vRoot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot then
			Kit.hitOverlay(victim, LAVA, 0.6)
			local fire = Common.emitter(vRoot, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(SULPHUR, LAVA),
				Size = Common.nseq({ { 0, 1.6 }, { 1, 0.2 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.3, 0.5),
				Speed = NumberRange.new(1, 3),
				Rate = 40,
			})
			task.delay(1.4, function()
				fire.Enabled = false
				Common.cleanup(fire, 1)
			end)
		end
	end
	local cam = workspace.CurrentCamera
	if mine then
		LegendKit.shake(1.3, 0.55)
	elseif cam and (cam.CFrame.Position - point).Magnitude < r * 5 then
		LegendKit.shake(0.8, 0.4)
	end
	if char then
		task.delay(0.8, function()
			removeTrident(char, "crumble")
			removeCrown(char)
			LegendKit.aura(char, LAVA, SULPHUR, 3)
		end)
	end
end

return BrimstoneTrident
