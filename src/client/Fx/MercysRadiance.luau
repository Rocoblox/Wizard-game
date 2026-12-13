-- Mercy's Radiance look (Legendary A8, Angel, a sceptre, a wide cone of blinding light; vault Wizard Legendary
-- Abilities.md "Batch 3", W-071). Server: Forms/MercyRadiance.luau decides every hit; this only draws. OwnSteps: this
-- module draws the charge and every SpellStep of the spell (Fx/init.luau). The white screen on the dazzled players
-- is ShadowVision's Dazzle (the server stamps a longer one).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch3.py (asset VfxKitMercy). Colours: white, gold, sky.
--
-- charge : white petals spiral in to the right hand and the sceptre grows there; sky wings open on the back
-- warn   : a fan of light (MercyFan) lies on the ground in front, brightening; the sceptre's head glows, raised high
-- wave   : the sceptre sweeps down: a blinding fan sweeps out to the end, petals riding its front, rays from the
--          sceptre; then the sceptre breaks into light and the wings fade

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Mercy

local MercysRadiance = { OwnSteps = true }

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 206, 110)
local SKY = Color3.fromRGB(150, 205, 255)
local PALE = Color3.fromRGB(236, 236, 244)
local WINGS = SKY:Lerp(WHITE, 0.45)

local FAN = Vector3.new(1.3009, 0.012, 1.0031) -- MercyFan's kit size: a 80 degree fan of radius ~1 pointing -Z
local FAN_OFF = -0.5104 -- its centre from its point, along Z

local function cfg()
	return Config.Spells.List.MercysRadiance
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local function floorUnder(p: Vector3): Vector3
	local g = Ground.find(p, Vector3.yAxis, 10)
	return if g then g.position else p - Vector3.new(0, 3, 0)
end

-- a fan on the ground from `origin` along `dir`, `len` studs long (the mesh is 80 degrees wide)
local function fanFrame(origin: Vector3, dir: Vector3, len: number): (CFrame, Vector3)
	local cf = CFrame.lookAt(origin, origin + dir) * CFrame.new(0, 0, FAN_OFF * len)
	return cf, Vector3.new(FAN.X * len, 0.05, FAN.Z * len)
end

-- ===== sceptre and wings =====

local held: { [Instance]: any } = {}

local function makeHeld(char: Model)
	if held[char] then
		return held[char]
	end
	local sceptre = LegendKit.weapon(char, {
		{
			name = "MercySceptre",
			off = Vector3.new(0, 0.762, 0),
			props = { Material = Enum.Material.Metal, Color = PALE },
		},
		{ name = "MercyHead", off = Vector3.new(0, 2.981, 0), props = { Material = Enum.Material.Neon, Color = GOLD } },
	}, { scale = 1, colors = { shard = WHITE, core = GOLD }, life = 10 })
	local headPart = sceptre.byName.MercyHead and sceptre.byName.MercyHead.part
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 10
	light.Brightness = 1
	light.Shadows = false
	if headPart then
		light.Parent = headPart
		Common.emitter(headPart, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(WHITE, GOLD),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.05 } }),
			Lifetime = NumberRange.new(0.4, 0.7),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 18,
		})
	end
	local wingProps = { Material = Enum.Material.Neon, Color = WINGS, Transparency = 0.15 }
	local wings = LegendKit.body(char, {
		{
			name = "MercyWingL",
			off = Vector3.new(-2.4045, 0.4778, 0.7648),
			at = "back",
			side = -1,
			spread = 0.35,
			beat = 0.1,
			props = wingProps,
		},
		{
			name = "MercyWingR",
			off = Vector3.new(2.4045, 0.4753, 0.7648),
			at = "back",
			side = 1,
			spread = 0.35,
			beat = 0.1,
			props = wingProps,
		},
	}, { life = 10 })
	table.insert(wings.extra, LegendKit.tint(char, WHITE, 0.9, GOLD, 10))
	local h = { sceptre = sceptre, wings = wings, light = light, head = headPart }
	held[char] = h
	return h
end

local function endHeld(char: Instance)
	local h = held[char]
	held[char] = nil
	if h then
		h.sceptre:remove("shatter")
		task.delay(0.2, function()
			h.wings:remove("shatter", { shard = WINGS, core = WHITE })
		end)
	end
end

-- ===== charge: petals into the hand =====

function MercysRadiance.charge(data, windUp: number)
	local s = cfg()
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = LegendKit.isMine(char)
	LegendKit.sfx("MercyForm", root or char)
	-- the sceptre forms a little after the petals start
	task.delay(windUp * 0.45, function()
		if char.Parent then
			makeHeld(char)
		end
	end)
	if root then
		local floor = floorUnder(root.Position)
		Kit.floorLight(floor, GOLD, 12, 2, windUp + s.WarnTime)
		local lod = Kit.budget.lod(root.Position, mine)
		local n = math.floor(10 * math.clamp(lod, 0.4, 1))
		for i = 1, n do
			local petal = LegendKit.meshPart("MercyPetal", { Material = Enum.Material.Neon, Color = WHITE })
			petal.Size = petal.Size * 0.9
			Common.cleanup(petal, windUp + 0.5)
			local a0 = (i / n) * math.pi * 2
			local r0 = 4 + math.random() * 1.5
			local h0 = -1 + math.random() * 3
			local t1 = windUp * (0.4 + 0.15 * math.random())
			Kit.every(function(_dt, t)
				if not petal.Parent then
					return false
				end
				local hand = char:FindFirstChild("RightHand") :: BasePart?
				local target = if hand then hand.Position else root.Position
				local k = math.clamp(t / t1, 0, 1)
				local e = k * k
				local a = a0 + k * 3.5
				local r = r0 * (1 - e)
				local p = target + Vector3.new(math.cos(a) * r, h0 * (1 - e), math.sin(a) * r)
				petal.CFrame = CFrame.lookAt(p, target) * CFrame.Angles(0, 0, t * 6)
				if k >= 1 then
					local _, att = Common.anchor(CFrame.new(target), 0.6)
					Kit.sparks(att, 3, { color = GOLD, core = WHITE })
					petal:Destroy()
					return false
				end
				return true
			end)
		end
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endHeld(char)
				LegendKit.endAnim(char, 0.25)
			end
		end,
	}
end

-- ===== warn: the fan of light =====

local fans: { [string]: BasePart } = {}

function MercysRadiance.warn(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local floor = floorUnder(data.origin) + Vector3.new(0, 0.07, 0)
	local cf, size = fanFrame(floor, data.dir, data.length)
	local fan = LegendKit.meshPart("MercyFan", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 1 })
	fan.Size = size
	fan.CFrame = cf
	Common.cleanup(fan, data.warnTime + 2)
	fans[key] = fan
	local t0 = os.clock()
	Kit.every(function()
		if not fan.Parent then
			return false
		end
		local t = os.clock() - t0
		local k = math.clamp(t / data.warnTime, 0, 1)
		local pulse = 0.5 + 0.5 * math.sin(t * (8 + 10 * k))
		fan.Transparency = 0.9 - 0.35 * k - 0.08 * pulse
		fan.Color = GOLD:Lerp(WHITE, 0.4 + 0.6 * k)
		return t < data.warnTime + 0.4
	end)
	LegendKit.sfx("MercySwell", floor)
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		local h = held[char] or makeHeld(char)
		-- the head glows brighter toward the wave
		Kit.every(function(_dt, t)
			if not h.light.Parent then
				return false
			end
			local k = math.clamp(t / data.warnTime, 0, 1)
			h.light.Range = 10 + 14 * k
			h.light.Brightness = 1 + 4 * k
			return k < 1
		end)
		if LegendKit.isMine(char) then
			local total = data.warnTime + s.WaveTime + 0.6
			LegendKit.cinematic("MercyCam", total + 1, function(t)
				local k = if t < total then math.clamp(t / 0.5, 0, 1) else 1 - math.clamp((t - total) / 1, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(0, 4 * k, 9 * k)
			end)
		end
	end
end

-- ===== wave =====

function MercysRadiance.wave(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local old = fans[key]
	fans[key] = nil
	if old then
		Kit.fade(old, 0.15)
	end
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp + s.WarnTime)
	end
	local origin: Vector3, dir: Vector3, len: number = data.origin, data.dir, data.length
	local floor = floorUnder(origin) + Vector3.new(0, 0.09, 0)
	local time: number = data.waveTime
	LegendKit.sfx("MercyWave", origin)
	LegendKit.sfx("MercyBoom", origin)
	-- the burst at the sceptre
	local h = char and held[char]
	local burstAt = if h and h.head then h.head.Position else origin + Vector3.new(0, 2, 0)
	local _, att = Common.anchor(CFrame.new(burstAt), 1.5)
	Kit.starFlash(att, WHITE, 14, 3)
	Kit.sparks(att, 30, { color = GOLD, core = WHITE })
	Mesh.play("LightRays", {
		cf = CFrame.lookAt(burstAt, burstAt + dir) * CFrame.Angles(math.rad(-90), 0, 0),
		scale = 3,
		grow = 2,
		time = 0.6,
		color = WHITE,
		colorTo = GOLD,
	})
	Kit.floorLight(floor, WHITE, 30, 5, time + 0.8)
	if LegendKit.isMine(char) then
		LegendKit.shake(0.5, 0.3)
	end
	-- the blinding fan sweeps out, then lingers a moment and fades
	local fan = LegendKit.meshPart("MercyFan", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.05 })
	local glow = LegendKit.meshPart("MercyFan", { Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.5 })
	Common.cleanup(fan, time + 2)
	Common.cleanup(glow, time + 2)
	local halfW = math.tan(math.rad(data.angle / 2))
	local t0 = os.clock()
	Kit.every(function()
		if not fan.Parent then
			return false
		end
		local t = os.clock() - t0
		local k = math.clamp(t / time, 0, 1)
		local l = math.max(len * (1 - (1 - k) ^ 2), 0.5)
		local cf, size = fanFrame(floor, dir, l)
		fan.Size, fan.CFrame = size, cf
		glow.Size, glow.CFrame = size * Vector3.new(1.05, 1, 1.05), cf + Vector3.new(0, 0.02, 0)
		return k < 1
	end)
	task.delay(time, function()
		Kit.fade({ fan, glow }, 0.8, { delay = 0.15 })
	end)
	-- petals riding the wave front
	local right = dir:Cross(Vector3.yAxis)
	for i = 1, 12 do
		local u = (i - 0.5) / 12 * 2 - 1 -- -1..1 across the fan
		local d = (dir + right * u * halfW).Unit
		local petal = LegendKit.meshPart("MercyPetal", { Material = Enum.Material.Neon, Color = WHITE })
		Common.cleanup(petal, time + 1.5)
		local h0 = 1 + math.random() * 3
		Kit.every(function(_dt, t)
			if not petal.Parent then
				return false
			end
			local k = math.clamp(t / time, 0, 1)
			local p = floor + d * len * (1 - (1 - k) ^ 2) + Vector3.new(0, h0 + t * 2, 0)
			petal.CFrame = CFrame.lookAt(p, p + d) * CFrame.Angles(t * 8, 0, t * 5)
			return t < time + 0.8
		end)
		Kit.fade(petal, 0.6, { delay = time + 0.2 })
	end
	if char then
		task.delay(0.9, function()
			endHeld(char)
			LegendKit.aura(char, GOLD, SKY, 3)
		end)
	end
end

return MercysRadiance
