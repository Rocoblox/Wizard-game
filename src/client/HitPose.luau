-- How a body reacts to being hit, drawn on every computer for every body (players and dummies). Looks only:
-- the server already decided the hit, the damage and the push (HitService).
--
-- In plain words: for a split second after a hit we bend the victim's joints (neck, waist, shoulders, elbows,
-- hips, knees) on top of whatever animation they are playing, so each kind of magic looks like it hurts in its
-- own way. Each spell picks one with `Reaction` in Config.Spells:
--   Flinch   the body snaps away from the hit, head whips back, arms jerk up (the default)
--   Stagger  rocked back off balance, arms windmilling (strong wind, beams)
--   Shock    lightning: body locks stiff, arms thrown out, every joint convulsing (Zap)
--   Frozen   hunched and stiff with arms clutched in, shivering, frost over the body (Ice Shards)
--   Burn     twisting away from the heat, swatting at the flames, smoke rising off the body (Flame Burst)
--   Yank     dragged forward by the chest, arms and legs trailing behind (Arcane Hook)
--   Soaked   arms thrown up against the water, then shaking it off, the body wet and dripping (Splash)
-- A knocked-down body (ragdoll) is not posed here: it flies with its own spin (server RagdollService.spin).
-- When a thrown body slams into the ground, dust and a small crack burst where it lands.
--
-- How: Motor6D.Transform is set every frame right after the animations (RunService.Stepped), multiplied on top
-- of what the animation wrote, and put back when the reaction ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)

local HitPose = {}

local rad = math.rad
local A = CFrame.Angles

local JOINTS = {
	"Root",
	"Waist",
	"Neck",
	"RightShoulder",
	"LeftShoulder",
	"RightElbow",
	"LeftElbow",
	"RightHip",
	"LeftHip",
	"RightKnee",
	"LeftKnee",
}

-- seconds each reaction lasts
local LENGTH = {
	Flinch = 0.38,
	Stagger = 0.75,
	Shock = 0.6,
	Frozen = 0.9,
	Burn = 0.8,
	Yank = 0.55,
	Soaked = 0.85,
}

-- a hard hit, then easing out: 0 -> 1 in `rise` seconds, back to 0 by the end
local function env(t: number, length: number, rise: number): number
	if t < rise then
		local k = t / rise
		return 1 - (1 - k) * (1 - k)
	end
	local k = math.clamp((t - rise) / math.max(length - rise, 1e-3), 0, 1)
	return (1 - k) * (1 - k)
end

-- smooth random wobble in -1..1
local function wob(t: number, freq: number, seed: number): number
	return math.noise(t * freq, seed, seed * 0.37) * 2
end

-- tip the body (or a joint) by `deg` toward the local direction `p` (flat vector in the joint's space)
local function lean(p: Vector3, deg: number): CFrame
	local axis = Vector3.new(0, 1, 0):Cross(p)
	if axis.Magnitude < 1e-3 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, rad(deg))
end

-- Each reaction: f(t, length, p, seed) -> { [jointName] = CFrame }.
-- p: the push direction in the body's own space (flat), pointing away from whoever hit it.
-- Shoulder: +X raises the arm forward, +Z (right) / -Z (left) raises it out to the side. Elbow: +X bends.
-- Hip: +X lifts the leg forward. Knee: -X bends. Neck/Waist/Root: lean() tips toward p.
local REACT = {}

function REACT.Flinch(t, length, p, seed)
	local e = env(t, length, 0.05)
	local side = if seed % 2 < 1 then 1 else -1
	return {
		Root = lean(p, 9 * e),
		Waist = lean(p, 12 * e) * A(0, rad(10 * e * side), 0),
		Neck = lean(p, 22 * e) * A(0, rad(-12 * e * side), 0),
		RightShoulder = A(rad(35 * e), 0, rad(22 * e)),
		LeftShoulder = A(rad(28 * e), 0, rad(-26 * e)),
		RightElbow = A(rad(40 * e), 0, 0),
		LeftElbow = A(rad(45 * e), 0, 0),
		RightKnee = A(rad(-12 * e), 0, 0),
		LeftKnee = A(rad(-8 * e), 0, 0),
	}
end

function REACT.Stagger(t, length, p, seed)
	local e = env(t, length, 0.1)
	local s1 = math.sin(t * 17 + seed) * e
	local s2 = math.sin(t * 17 + seed + 2.2) * e
	return {
		Root = lean(p, 15 * e),
		Waist = lean(p, 16 * e) * A(0, rad(14 * s1), 0),
		Neck = lean(p, 18 * e),
		RightShoulder = A(rad(50 * e + 45 * s1), 0, rad(35 * e)),
		LeftShoulder = A(rad(50 * e + 45 * s2), 0, rad(-35 * e)),
		RightElbow = A(rad(30 * e), 0, 0),
		LeftElbow = A(rad(30 * e), 0, 0),
		RightHip = A(rad(18 * e), 0, 0),
		LeftHip = A(rad(-10 * e), 0, 0),
		RightKnee = A(rad(-25 * e), 0, 0),
		LeftKnee = A(rad(-10 * e), 0, 0),
	}
end

function REACT.Shock(t, length, p, seed)
	local e = env(t, length, 0.03)
	local j = 14 * e -- convulsion strength (degrees)
	local function jit(i)
		-- fast, hard jerks (30 Hz), each joint on its own
		return rad(wob(t, 31, seed + i) * j)
	end
	return {
		Root = lean(p, 6 * e) * A(jit(1) * 0.4, 0, jit(2) * 0.4),
		Waist = A(rad(10 * e) + jit(3), jit(4), jit(5)), -- arched back
		Neck = A(rad(25 * e) + jit(6), jit(7), 0), -- head thrown back
		RightShoulder = A(rad(20 * e) + jit(8), 0, rad(70 * e) + jit(9)), -- arms locked out
		LeftShoulder = A(rad(20 * e) + jit(10), 0, rad(-70 * e) + jit(11)),
		RightElbow = A(rad(-5 * e) + jit(12), 0, 0),
		LeftElbow = A(rad(-5 * e) + jit(13), 0, 0),
		RightHip = A(jit(14) * 0.6, 0, rad(8 * e)),
		LeftHip = A(jit(15) * 0.6, 0, rad(-8 * e)),
		RightKnee = A(rad(-10 * e) + jit(16) * 0.5, 0, 0),
		LeftKnee = A(rad(-10 * e) + jit(17) * 0.5, 0, 0),
	}
end

function REACT.Frozen(t, length, p, seed)
	local e = env(t, length, 0.06)
	local hold = math.clamp(1 - (t - length * 0.6) / (length * 0.4), 0, 1) -- stays stiff, then thaws
	local k = math.max(e, hold * 0.9)
	local shiver = wob(t, 26, seed) * 3 * k
	return {
		Root = lean(p, 5 * k),
		Waist = A(rad(-18 * k), rad(shiver), 0), -- hunched forward
		Neck = A(rad(-15 * k + shiver), 0, 0), -- head ducked
		RightShoulder = A(rad(55 * k), rad(-25 * k), rad(-20 * k)), -- arms clutched across the chest
		LeftShoulder = A(rad(55 * k), rad(25 * k), rad(20 * k)),
		RightElbow = A(rad(95 * k), 0, 0),
		LeftElbow = A(rad(95 * k), 0, 0),
		RightKnee = A(rad(-14 * k), 0, 0),
		LeftKnee = A(rad(-14 * k), 0, 0),
		RightHip = A(rad(8 * k), 0, rad(-4 * k)), -- knees pulled together
		LeftHip = A(rad(8 * k), 0, rad(4 * k)),
	}
end

function REACT.Burn(t, length, p, seed)
	local e = env(t, length, 0.07)
	local swat = math.sin(t * 22 + seed)
	return {
		Root = lean(p, 10 * e),
		Waist = lean(p, 14 * e) * A(0, rad(25 * e * math.sin(seed)), 0), -- twist away from the heat
		Neck = lean(p, 15 * e) * A(0, rad(30 * e), 0), -- face turned away
		RightShoulder = A(rad((70 + 35 * swat) * e), 0, rad(-15 * e)), -- swatting at the chest
		LeftShoulder = A(rad((70 - 35 * swat) * e), 0, rad(15 * e)),
		RightElbow = A(rad((80 + 30 * swat) * e), 0, 0),
		LeftElbow = A(rad((80 - 30 * swat) * e), 0, 0),
		RightKnee = A(rad(-15 * e), 0, 0),
	}
end

function REACT.Yank(t, length, p, seed)
	local e = env(t, length, 0.05)
	local flap = math.sin(t * 14 + seed) * e
	-- p points toward the caster (the pull): the chest leads, everything else trails behind
	return {
		Root = lean(p, 22 * e),
		Waist = lean(p, 10 * e),
		Neck = lean(p, -20 * e), -- head snaps back
		RightShoulder = A(rad(-45 * e + 15 * flap), 0, rad(25 * e)), -- arms flung back
		LeftShoulder = A(rad(-45 * e - 15 * flap), 0, rad(-25 * e)),
		RightElbow = A(rad(20 * e), 0, 0),
		LeftElbow = A(rad(20 * e), 0, 0),
		RightHip = A(rad(-25 * e + 20 * flap), 0, 0), -- legs dragging
		LeftHip = A(rad(-15 * e - 20 * flap), 0, 0),
		RightKnee = A(rad(-30 * e), 0, 0),
		LeftKnee = A(rad(-20 * e), 0, 0),
	}
end

function REACT.Soaked(t, length, p, seed)
	local guard = env(t, length * 0.6, 0.05) -- arms up against the wave
	local shake = if t > length * 0.45 then env(t - length * 0.45, length * 0.55, 0.08) else 0 -- shaking it off
	local sh = math.sin(t * 32 + seed) * shake
	return {
		Root = lean(p, 10 * guard),
		Waist = lean(p, 12 * guard) * A(0, rad(10 * sh), 0),
		Neck = A(rad(-20 * guard), rad(28 * sh), 0), -- face ducked behind the arms, then a head shake
		RightShoulder = A(rad(115 * guard + 20 * sh), rad(-20 * guard), 0),
		LeftShoulder = A(rad(115 * guard - 20 * sh), rad(20 * guard), 0),
		RightElbow = A(rad(100 * guard), 0, 0),
		LeftElbow = A(rad(100 * guard), 0, 0),
	}
end

-- ===== playing them =====

type Active = { kind: string, t0: number, length: number, p: Vector3, seed: number }
local active: { [Model]: Active } = {}
local motors: { [Model]: { [string]: Motor6D } } = {}
local written: { [Motor6D]: CFrame } = {} -- what we wrote last frame
local base: { [Motor6D]: CFrame } = {} -- what the animation had under it

local function motorsOf(char: Model): { [string]: Motor6D }
	local m = motors[char]
	if m then
		return m
	end
	m = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then
			m[d.Name] = d
		end
	end
	motors[char] = m
	char.Destroying:Connect(function()
		motors[char] = nil
		active[char] = nil
	end)
	return m
end

-- Is this joint still holding exactly what we wrote last frame (nobody animated it since)? Roblox stores
-- CFrames with less precision than Luau numbers, so "equal" has to mean "within a hair".
local function unchanged(m: Motor6D): boolean
	local w = written[m]
	if not w then
		return false
	end
	local now = m.Transform
	return (now.Position - w.Position).Magnitude < 1e-3
		and now.LookVector:Dot(w.LookVector) > 0.99999
		and now.UpVector:Dot(w.UpVector) > 0.99999
end

local function restore(char: Model)
	for _, m in pairs(motorsOf(char)) do
		if unchanged(m) then
			m.Transform = base[m] or CFrame.identity
		end
		written[m] = nil
		base[m] = nil
	end
end

-- Start a reaction on a body. pushDir: world direction the hit pushes it (away from the attacker).
function HitPose.play(char: Model?, kind: string?, pushDir: Vector3?)
	if not char or not kind or not REACT[kind] or char:GetAttribute("Ragdolled") then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir = pushDir or -root.CFrame.LookVector
	local p = root.CFrame:VectorToObjectSpace(dir)
	p = Vector3.new(p.X, 0, p.Z)
	p = if p.Magnitude > 1e-3 then p.Unit else Vector3.new(0, 0, 1)
	local current = active[char]
	if current and current.kind == kind and os.clock() - current.t0 < current.length * 0.35 then
		return -- a stream/beam hitting every tick: don't restart the same reaction every few frames
	end
	active[char] = { kind = kind, t0 = os.clock(), length = LENGTH[kind], p = p, seed = math.random() * 100 }
	HitPose.overlay(char, kind, LENGTH[kind])
end

-- A coloured glow over the whole body for the magic that has one (frost, fire, lightning, water), plus
-- smoke / drips / frost mist rising off it.
local overlays: { [Model]: Highlight } = {}
local LOOK = {
	Shock = { fill = Color3.fromRGB(255, 235, 140), outline = Color3.fromRGB(255, 255, 220), flicker = true },
	Frozen = { fill = Color3.fromRGB(150, 215, 255), outline = Color3.fromRGB(235, 250, 255) },
	Burn = { fill = Color3.fromRGB(255, 120, 40), outline = Color3.fromRGB(255, 200, 120), flicker = true },
	Soaked = { fill = Color3.fromRGB(60, 140, 255), outline = Color3.fromRGB(190, 230, 255) },
}

function HitPose.overlay(char: Model, kind: string, length: number)
	local look = LOOK[kind]
	if not look then
		return
	end
	local h = overlays[char]
	if not h or h.Parent ~= char then
		h = Instance.new("Highlight")
		h.Name = "HitGlow"
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = char
		overlays[char] = h
	end
	h.FillColor = look.fill
	h.OutlineColor = look.outline
	h.Enabled = true
	local t0 = os.clock()
	local myStart = t0
	h:SetAttribute("Start", myStart)
	task.spawn(function()
		while h.Parent and h:GetAttribute("Start") == myStart do
			local t = os.clock() - t0
			if t >= length then
				h.Enabled = false
				break
			end
			local k = 1 - t / length
			local f = if look.flicker then (0.6 + 0.4 * math.random()) else 1
			h.FillTransparency = 1 - 0.55 * k * f
			h.OutlineTransparency = 1 - 0.8 * k * f
			task.wait()
		end
	end)
	-- something rising or dripping off the body
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	if not torso then
		return
	end
	local Common = require(script.Parent.Fx.Common)
	local att = Instance.new("Attachment")
	att.Parent = torso
	task.delay(length + 1.5, function()
		att:Destroy()
	end)
	if kind == "Burn" then
		Common.flipSmoke(att, 6, Color3.fromRGB(40, 34, 30), {
			Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 4, 0),
			LightInfluence = 1,
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			SpreadAngle = Vector2.new(30, 30),
			EmissionDirection = Enum.NormalId.Top,
		})
		Common.sparks(att, 10, {
			Color = Common.seq(Color3.fromRGB(255, 230, 150), Color3.fromRGB(255, 110, 30)),
			Speed = NumberRange.new(6, 12),
			Acceleration = Vector3.new(0, 10, 0),
			SpreadAngle = Vector2.new(40, 40),
			EmissionDirection = Enum.NormalId.Top,
		})
	elseif kind == "Frozen" then
		Common.flipSmoke(att, 4, Color3.fromRGB(200, 235, 255), {
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -1, 0),
			Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		})
		Common.specks(att, 10, Color3.fromRGB(235, 250, 255), Color3.fromRGB(40, 70, 100), {
			Speed = NumberRange.new(1, 3),
		})
	elseif kind == "Soaked" then
		local drips = Common.emitter(att, {
			Texture = Common.Tex.Specs,
			Rate = 40,
			Color = Common.seq(Color3.fromRGB(190, 230, 255)),
			Size = Common.nseq({ { 0, 0.14 }, { 1, 0.1 } }),
			Speed = NumberRange.new(0, 1),
			Acceleration = Vector3.new(0, -60, 0),
			Lifetime = NumberRange.new(0.3, 0.5),
			Shape = Enum.ParticleEmitterShape.Box,
		})
		drips.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		task.delay(length + 0.6, function()
			drips.Enabled = false
		end)
	end
end

-- ===== bodies slamming into the ground =====

local fall: { [Model]: number } = {} -- downward speed last frame
local landedAt: { [Model]: number } = {}

local function landed(char: Model, root: BasePart, speed: number)
	local Common = require(script.Parent.Fx.Common)
	local Ground = require(script.Parent.Fx.Ground)
	local look = Ground.find(root.Position, Vector3.yAxis, 5)
	if not look then
		return
	end
	local power = math.clamp((speed - 25) / 40, 0, 1)
	local dustColor = look.color:Lerp(Color3.fromRGB(150, 145, 140), 0.5)
	local _, att = Common.anchor(CFrame.lookAt(look.position, look.position + look.normal), 2.5)
	Common.flipSmoke(att, 5 + math.floor(power * 5), dustColor, {
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4 + power * 2 } }),
		Speed = NumberRange.new(5, 10),
		SpreadAngle = Vector2.new(80, 80),
		EmissionDirection = Enum.NormalId.Front,
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
	})
	Common.rocks(att, 4 + math.floor(power * 6), dustColor, { Speed = NumberRange.new(8, 16) })
	if power > 0.35 then
		Ground.crack(look.position, look.normal, 3 + power * 3, {})
	end
	Common.sound("BodyLand", look.position)
	if char == Players.LocalPlayer.Character then
		Common.shake(0.2 + 0.4 * power, 0.25)
	end
end

local function watchLandings()
	local now = os.clock()
	for _, char in ipairs(Targets.all()) do
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local vy = root.AssemblyLinearVelocity.Y
			local before = fall[char] or 0
			if char:GetAttribute("Ragdolled") and before < -25 and vy > -6 and now - (landedAt[char] or 0) > 0.4 then
				landedAt[char] = now
				landed(char, root, -before)
			end
			fall[char] = vy
		end
	end
end

function HitPose.start()
	RunService.Stepped:Connect(function()
		local now = os.clock()
		for char, a in pairs(active) do
			local t = now - a.t0
			if char.Parent == nil or t >= a.length or char:GetAttribute("Ragdolled") then
				restore(char)
				active[char] = nil
				continue
			end
			local offsets = REACT[a.kind](t, a.length, a.p, a.seed)
			for name, m in pairs(motorsOf(char)) do
				local off = offsets[name]
				if off and m.Enabled then
					-- the animation rewrites Transform each frame; if it didn't (a dummy), reuse what was under ours
					local under = if unchanged(m) then base[m] else m.Transform
					base[m] = under
					local value = (under or CFrame.identity) * off
					m.Transform = value
					written[m] = value
				end
			end
		end
	end)
	RunService.Heartbeat:Connect(watchLandings)
end

return HitPose
