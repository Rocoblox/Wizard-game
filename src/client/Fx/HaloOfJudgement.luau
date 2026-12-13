-- Halo of Judgement look (Legendary A7, Angel, a giant saw-toothed halo thrown like a chakram; vault Wizard Legendary
-- Abilities.md "Batch 3", W-071). Server: Forms/HaloJudgement.luau decides every hit; this only draws. OwnSteps: this
-- module draws the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch3.py (asset VfxKitHalo). Colours: white, gold, sky.
--
-- charge : light gathers over the caster's head into a small halo that grows to SIZE studs, turning, a ring of fire
--          round its teeth; the arms raised to it
-- warn   : a white line burns along the aim on the ground; the halo comes down into the right hand, the arm swung back
-- throw  : a sidearm throw: the halo flies out spinning fast, a smeared disc of gold behind it, cutting a burning line
--          in the ground; it hangs at the far end, then flies back to the caster's hand and breaks into light
-- cut    : each body it passes through flashes gold, sparks

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Halo

local HaloOfJudgement = { OwnSteps = true }

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 206, 110)
local FLAME = Color3.fromRGB(255, 120, 30)
local DEEP = Color3.fromRGB(255, 165, 40) -- the halo itself (a deep gold that keeps its teeth under the glow)
local SKY = Color3.fromRGB(150, 205, 255)
local SCORCH = Color3.fromRGB(70, 52, 30)

local SIZE = 9 -- studs across
local RING = Vector3.new(1.9948, 0.14, 1.9948) -- HaloRing's kit size (radius ~1)
local FIRE = Vector3.new(1.9874, 0.124, 1.9874)
local IDLE_SPIN = 3 -- rad/s while held
local FLY_SPIN = 22

local function cfg()
	return Config.Spells.List.HaloOfJudgement
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local function floorUnder(p: Vector3): number
	local g = Ground.find(p, Vector3.yAxis, 12)
	return if g then g.position.Y else p.Y - 4.5
end

-- ===== the halo =====

local halos: { [Instance]: any } = {}

local function makeHalo(char: Model)
	if halos[char] then
		return halos[char]
	end
	local ring = LegendKit.meshPart("HaloRing", { Material = Enum.Material.Neon, Color = DEEP })
	local fire = LegendKit.meshPart("HaloFire", { Material = Enum.Material.Neon, Color = FLAME, Transparency = 0.45 })
	ring.Size, fire.Size = RING * 0.05, FIRE * 0.05
	Common.cleanup(ring, 14)
	Common.cleanup(fire, 14)
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 14
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = ring
	-- (when it flies: the spinning rim smears into a disc of gold)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(RING.X * 0.48, 0, 0)
	a0.Parent = ring
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(RING.X * 0.3, 0, 0)
	a1.Parent = ring
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(DEEP, FLAME)
	trail.Transparency = NumberSequence.new(0.6, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.12
	trail.FaceCamera = false
	trail.Enabled = false
	trail.Parent = ring
	local sparks = Common.emitter(ring, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(WHITE, GOLD),
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.05 } }),
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 30,
	})
	local h = {
		ring = ring,
		fire = fire,
		light = light,
		trail = trail,
		sparks = sparks,
		mode = "head",
		scale = 0.05,
		angle = 0,
		spin = IDLE_SPIN,
		made = os.clock(),
		alive = true,
	}
	local last = os.clock()
	-- place the halo at `cf` (its plane flat in cf), turning on its own axis
	function h.place(cf: CFrame)
		local now = os.clock()
		h.angle += (now - last) * h.spin
		last = now
		local sc = h.scale * SIZE / 2
		local f = cf * CFrame.Angles(0, h.angle, 0)
		ring.Size = Vector3.new(RING.X * sc, RING.Y * math.max(sc, 1), RING.Z * sc)
		fire.Size = Vector3.new(FIRE.X * sc * 1.04, FIRE.Y * math.max(sc, 1), FIRE.Z * sc * 1.04)
		ring.CFrame = f
		fire.CFrame = cf * CFrame.Angles(0, -h.angle * 0.6, 0)
		a0.Position = Vector3.new(ring.Size.X * 0.48, 0, 0)
		a1.Position = Vector3.new(ring.Size.X * 0.3, 0, 0)
		local flicker = 0.5 + 0.5 * math.sin(now * 13)
		fire.Color = FLAME:Lerp(GOLD, flicker)
		ring.Color = DEEP:Lerp(GOLD, 0.5 * flicker)
	end
	h.stop = LegendKit.follow(char, function(frames, _ch)
		if not h.alive or h.mode == "free" then
			return
		end
		local head = LegendKit.partFrame(frames, char, "Head")
		local hand = LegendKit.partFrame(frames, char, "RightHand")
		local torso = LegendKit.partFrame(frames, char, "UpperTorso")
		if not head or not torso then
			return
		end
		local yaw = CFrame.lookAlong(Vector3.zero, Vector3.new(torso.LookVector.X, 0, torso.LookVector.Z))
		local over = CFrame.new(head.Position + Vector3.new(0, 1.6 + h.scale * 1.2, 0)) * yaw
		if h.mode == "head" then
			-- grows over the head
			local k = math.clamp((os.clock() - h.made) / 0.9, 0, 1)
			h.scale = 0.05 + 0.95 * (1 - (1 - k) ^ 3)
			h.place(over)
		elseif h.mode == "held" and hand then
			-- down into the right hand, tilted a little like a discus
			local k = math.clamp((os.clock() - h.heldAt) / 0.35, 0, 1)
			k = k * k * (3 - 2 * k)
			local inHand = CFrame.new(hand.Position) * yaw * CFrame.Angles(0, 0, math.rad(-12))
			h.place(over:Lerp(inHand, k))
		end
	end)
	function h.remove()
		if not h.alive then
			return
		end
		h.alive = false
		h.stop()
		sparks.Enabled = false
		trail.Enabled = false
		local _, a = Common.anchor(CFrame.new(ring.Position), 1.5)
		Kit.starFlash(a, GOLD, 9, 3)
		Kit.sparks(a, 24, { color = GOLD, core = WHITE })
		Kit.fade({ ring, fire }, 0.25)
	end
	halos[char] = h
	return h
end

local function endHalo(char: Instance)
	local h = halos[char]
	halos[char] = nil
	if h then
		h.remove()
	end
end

-- ===== charge =====

function HaloOfJudgement.charge(data, windUp: number)
	local s = cfg()
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tint = LegendKit.tint(char, WHITE, 0.9, GOLD, windUp + s.WarnTime + 3)
	makeHalo(char)
	LegendKit.sfx("HaloForm", root or char)
	if root then
		Kit.floorLight(root.Position - Vector3.new(0, 2.5, 0), GOLD, 14, 2, windUp + s.WarnTime)
		-- motes of light rising into the halo
		local _, a = Common.anchor(CFrame.new(root.Position + Vector3.new(0, 4, 0)), windUp + 0.5)
		local e = Common.emitter(a, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(WHITE, GOLD),
			Size = Common.nseq({ { 0, 0.25 }, { 1, 0.05 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			Speed = NumberRange.new(6, 9),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Rate = 40,
		})
		task.delay(windUp, function()
			e.Enabled = false
		end)
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endHalo(char)
				LegendKit.endAnim(char, 0.25)
				tint:Destroy()
			end
		end,
	}
end

-- ===== warn: the line =====

local lines: { [string]: { BasePart } } = {}

function HaloOfJudgement.warn(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local from: Vector3, to: Vector3 = data.from, data.to
	local y = floorUnder(from) + 0.08
	local a = Vector3.new(from.X, y, from.Z)
	local b = Vector3.new(to.X, y, to.Z)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b)
	local band = Common.part({
		Material = Enum.Material.Neon,
		Color = WHITE,
		Transparency = 0.9,
		Size = Vector3.new(data.width * 2, 0.05, len),
		CFrame = cf,
	})
	local core = Common.part({
		Material = Enum.Material.Neon,
		Color = WHITE,
		Transparency = 0.2,
		Size = Vector3.new(0.3, 0.06, 0.1),
		CFrame = CFrame.lookAt(a, b),
	})
	local edges = {}
	for _, side in ipairs({ -1, 1 }) do
		local e = Common.part({
			Material = Enum.Material.Neon,
			Color = GOLD,
			Transparency = 0.5,
			Size = Vector3.new(0.12, 0.06, len),
			CFrame = cf * CFrame.new(side * data.width, 0, 0),
		})
		table.insert(edges, e)
	end
	local parts = { band, core, edges[1], edges[2] }
	for _, p in ipairs(parts) do
		Common.cleanup(p, data.warnTime + 2)
	end
	lines[key] = parts
	-- the core burns out along the line, then pulses until the throw
	local t0 = os.clock()
	Kit.every(function()
		if not core.Parent then
			return false
		end
		local t = os.clock() - t0
		local k = math.clamp(t / 0.35, 0, 1)
		local l = math.max(len * (1 - (1 - k) ^ 3), 0.1)
		core.Size = Vector3.new(0.3, 0.06, l)
		core.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -l / 2)
		local pulse = 0.5 + 0.5 * math.sin(t * 10)
		band.Transparency = 0.92 - 0.1 * pulse * k
		core.Transparency = 0.25 - 0.15 * pulse
		return t < data.warnTime + 0.5
	end)
	LegendKit.sfx("HaloForm", b)
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		local h = halos[char] or makeHalo(char)
		h.scale = 1
		h.mode = "held"
		h.heldAt = os.clock()
		if LegendKit.isMine(char) then
			local total = data.warnTime + s.OutTime + s.HangTime + s.BackTime
			LegendKit.cinematic("HaloCam", total + 1, function(t)
				local k = if t < total then math.clamp(t / 0.5, 0, 1) else 1 - math.clamp((t - total) / 1, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(0, 3 * k, 8 * k)
			end)
		end
	end
end

-- ===== throw: out, hang, back =====

function HaloOfJudgement.throw(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local from: Vector3, to: Vector3, dir: Vector3 = data.from, data.to, data.dir
	for _, p in ipairs(lines[key] or {}) do
		Kit.fade(p, 0.2)
	end
	lines[key] = nil
	if not char then
		return
	end
	LegendKit.startAnim(char, clip(), s.WindUp + s.WarnTime)
	local h = halos[char] or makeHalo(char)
	h.scale = 1
	h.mode = "free"
	h.spin = FLY_SPIN
	h.trail.Enabled = true
	h.light.Range = 20
	h.light.Brightness = 1.6
	LegendKit.sfx("HaloThrow", from)
	LegendKit.sfx("HaloPass", h.ring)
	if LegendKit.isMine(char) then
		LegendKit.shake(0.4, 0.25)
	end
	local start = h.ring.Position
	local tOut, tHang, tBack = data.outTime, data.hangTime, data.backTime
	local tilt = CFrame.Angles(0, 0, math.rad(-8))
	local yaw = CFrame.lookAlong(Vector3.zero, dir)
	-- the burning cut in the ground behind it
	local y = floorUnder(from) + 0.06
	local cutA = Vector3.new(from.X, y, from.Z)
	local scorch = Common.part({ Material = Enum.Material.Slate, Color = SCORCH, Transparency = 0.15 })
	local ember = Common.part({ Material = Enum.Material.Neon, Color = FLAME, Transparency = 0.1 })
	Common.cleanup(scorch, tOut + tHang + tBack + data.stay + 2)
	Common.cleanup(ember, tOut + tHang + tBack + data.stay + 2)
	local reach = 0
	local function cutTo(p: Vector3)
		local flat = Vector3.new(p.X, y, p.Z)
		local l = (flat - cutA).Magnitude
		if l <= reach then
			return
		end
		reach = l
		local cf = CFrame.lookAt(cutA, flat) * CFrame.new(0, 0, -l / 2)
		scorch.Size = Vector3.new(1.4, 0.05, l)
		scorch.CFrame = cf
		ember.Size = Vector3.new(0.35, 0.07, l)
		ember.CFrame = cf + Vector3.new(0, 0.01, 0)
	end
	local returned = false
	local t0 = os.clock()
	Kit.every(function()
		if not h.ring.Parent then
			return false
		end
		local t = os.clock() - t0
		local p: Vector3
		if t < tOut then
			local k = t / tOut
			k = 1 - (1 - k) ^ 2 -- fast out, slowing toward the far end
			p = start:Lerp(to, k)
			cutTo(p)
		elseif t < tOut + tHang then
			p = to
			cutTo(p)
		else
			local k = math.clamp((t - tOut - tHang) / tBack, 0, 1)
			k = k * k
			local home = from
			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				home = root.Position + Vector3.new(0, 1.5, 0)
			end
			p = to:Lerp(home, k)
			if k >= 1 then
				returned = true
			end
		end
		h.place(CFrame.new(p) * yaw * tilt)
		if returned then
			return false
		end
		return true
	end)
	-- the cut cools, then fades
	task.delay(tOut + tHang + data.stay, function()
		Common.tween(ember, 0.6, { Color = SCORCH })
		Kit.fade({ scorch, ember }, 1)
	end)
	task.delay(tOut + tHang * 0.5, function()
		LegendKit.sfx("HaloPass", to)
	end)
end

-- ===== cut: a body it passed through =====

function HaloOfJudgement.cut(data)
	local victim: Model? = data.victim
	if victim then
		Kit.hitOverlay(victim, GOLD, 0.35)
	end
	LegendKit.sfx("HaloCut", data.at)
	local _, a = Common.anchor(CFrame.new(data.at), 1)
	Kit.sparks(a, 18, { color = GOLD, core = WHITE })
	Kit.starFlash(a, WHITE, 5, 2)
end

-- ===== catch: back in the hand, breaks into light =====

function HaloOfJudgement.catch(data)
	local char: Model = data.caster
	if char then
		endHalo(char)
		task.delay(0.1, function()
			LegendKit.aura(char, GOLD, SKY, 3)
		end)
	else
		local _, a = Common.anchor(CFrame.new(data.at), 1)
		Kit.sparks(a, 20, { color = GOLD, core = WHITE })
	end
end

return HaloOfJudgement
