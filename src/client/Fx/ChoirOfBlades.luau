-- Choir of Blades look (Legendary A6, Angel, a ring of feather-swords, multi-target lock-on; vault Wizard Legendary
-- Abilities.md "Batch 2", W-070). Server: Forms/ChoirBlades.luau decides every hit; this only draws. OwnSteps: this
-- module draws the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch2.py (asset VfxKitChoir), SeraphFeather. Colours: white, gold, sky.
--
-- charge : the caster rises (their own computer lifts the body, Rise studs); eight feather-swords form one by one in
--          a slowly turning ring behind them, like wings made of blades, each with a small flash
-- mark   : a blade mark turns over each target's head with a choir note; the ring turns faster
-- launch : one blade per target leaves the ring and flies at it on a curve, chasing it, a thin light line left
--          behind; a blade whose target is behind a wall strikes the wall and shatters; spare blades fan out and fade
-- strike : struck bodies flash gold; feathers drift down; the caster settles

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Choir

local ChoirOfBlades = { OwnSteps = true }

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 206, 110)
local SKY = Color3.fromRGB(150, 205, 255)
local PALE = Color3.fromRGB(236, 236, 244)

local COUNT = 8
local RING_R = 3.4 -- studs from the ring's centre to a blade's grip
local BLADE_SCALE = 0.95
local BLADE_OFF = Vector3.new(0, 1.99, 0)
local EDGE_OFF = Vector3.new(-0.0416, 2.5679, 0)
local BLADE = Vector3.new(0.9125, 5.46, 0.2)
local EDGE = Vector3.new(0.5496, 4.3102, 0.156)

local function cfg()
	return Config.Spells.List.ChoirOfBlades
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

-- one feather-sword: a blade and its glowing edge, moved together by their grip frame
local function newBlade()
	local b = LegendKit.meshPart("ChoirBlade", {
		Material = Enum.Material.Metal,
		Color = PALE,
		Size = BLADE * BLADE_SCALE,
	})
	local e = LegendKit.meshPart("ChoirEdge", {
		Material = Enum.Material.Neon,
		Color = GOLD,
		Size = EDGE * BLADE_SCALE,
	})
	b.Transparency, e.Transparency = 1, 1
	Common.cleanup(b, 12)
	Common.cleanup(e, 12)
	local blade = { b = b, e = e, free = false }
	function blade.place(grip: CFrame)
		b.CFrame = grip * CFrame.new(BLADE_OFF * BLADE_SCALE)
		e.CFrame = grip * CFrame.new(EDGE_OFF * BLADE_SCALE)
	end
	function blade.show(on: boolean)
		b.Transparency = if on then 0 else 1
		e.Transparency = if on then 0 else 1
	end
	return blade
end

local function shatterAt(p: Vector3, size: number)
	local _, a = Common.anchor(CFrame.new(p), 2)
	Kit.starFlash(a, GOLD, size, 2)
	Kit.sparks(a, 14, { color = GOLD, core = WHITE })
	for _ = 1, 4 do
		local f = LegendKit.meshPart("SeraphFeather", { Material = Enum.Material.Neon, Color = WHITE })
		f.Size = f.Size * 1.1
		local cf = CFrame.new(p) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		f.CFrame = cf
		local drift = Vector3.new(math.random() - 0.5, 0.6, math.random() - 0.5) * 6
		Common.cleanup(f, 2.5)
		Kit.every(function(_dt, t)
			if not f.Parent then
				return false
			end
			local fall = drift * t + Vector3.new(math.sin(t * 5) * 0.6, -2.5 * t * t, 0)
			f.CFrame = cf * CFrame.Angles(0, t * 2, math.sin(t * 4) * 0.4) + fall
			return t < 2.2
		end)
		Kit.fade(f, 0.6, { delay = 1.5 })
	end
end

-- ===== the ring of blades behind the caster =====

local rings: { [Instance]: any } = {}

local function makeRing(char: Model, formTime: number)
	if rings[char] then
		return rings[char]
	end
	local ring = { blades = {}, spin = 0.6, angle = 0, alive = true }
	for i = 1, COUNT do
		ring.blades[i] = newBlade()
		task.delay(formTime * (i - 1) / COUNT, function()
			local bl = ring.blades[i]
			if ring.alive and bl and not bl.free then
				bl.show(true)
				local _, a = Common.anchor(bl.e.CFrame, 0.6)
				Kit.starFlash(a, GOLD, 3, 2)
			end
		end)
	end
	local last = os.clock()
	ring.stop = LegendKit.follow(char, function(frames, _ch)
		if not ring.alive then
			return
		end
		local torso = LegendKit.partFrame(frames, char, "UpperTorso")
		if not torso then
			return
		end
		local now = os.clock()
		ring.angle += (now - last) * ring.spin
		last = now
		-- the ring stands upright behind the back, blades pointing out like the feathers of a fan
		local centre = torso * CFrame.new(0, 0.6, 1.6)
		for i, bl in ipairs(ring.blades) do
			if not bl.free then
				local a = ring.angle + (i - 1) / COUNT * math.pi * 2
				local grip = centre * CFrame.Angles(0, 0, a) * CFrame.new(0, RING_R * 0.5, 0)
				bl.place(grip)
			end
		end
	end)
	rings[char] = ring
	return ring
end

local function endRing(char: Instance)
	local ring = rings[char]
	rings[char] = nil
	if not ring then
		return
	end
	ring.alive = false
	ring.stop()
	-- the spare blades fan out and fade
	for _, bl in ipairs(ring.blades) do
		if not bl.free then
			local cf = bl.b.CFrame
			local out = cf.UpVector
			Kit.every(function(_dt, t)
				if not bl.b.Parent then
					return false
				end
				bl.b.CFrame = cf + out * 6 * t
				bl.e.CFrame = bl.b.CFrame * CFrame.new((EDGE_OFF - BLADE_OFF) * BLADE_SCALE)
				return t < 0.5
			end)
			Kit.fade({ bl.b, bl.e }, 0.45)
		end
	end
end

-- ===== charge =====

function ChoirOfBlades.charge(data, windUp: number)
	local s = cfg()
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = LegendKit.isMine(char)
	local tint = LegendKit.tint(char, WHITE, 0.9, GOLD, windUp + s.MarkTime + s.FlightTime + 2)
	makeRing(char, windUp * 0.85)
	LegendKit.sfx("ChoirNote", root or char)
	if root then
		Kit.floorLight(root.Position - Vector3.new(0, 2.5, 0), GOLD, 12, 2, windUp + s.MarkTime + 0.6)
		if mine then
			-- rise, float (a slow bob) until the blades have flown, then settle
			local from = root.Position
			local hold = windUp + s.MarkTime + s.FlightTime + 0.3
			local face = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			LegendKit.moveBody(root, hold, function(t)
				local k = math.clamp(t / 0.6, 0, 1)
				k = k * k * (3 - 2 * k)
				return from + Vector3.new(0, s.Rise * k + math.sin(t * 3) * 0.25 * k, 0)
			end, face, "ChoirLift")
		end
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endRing(char)
				LegendKit.endAnim(char, 0.25)
				tint:Destroy()
				if root then
					local lv = root:FindFirstChild("ChoirLift")
					if lv then
						lv:Destroy()
					end
				end
			end
		end,
	}
end

-- ===== mark: the blade marks =====

local marks: { [string]: { [Instance]: BasePart } } = {}

function ChoirOfBlades.mark(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local mine = LegendKit.isMine(char)
	local total = s.MarkTime + s.FlightTime + 0.4
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		local ring = makeRing(char, 0.01)
		task.spawn(function()
			local t0 = os.clock()
			while ring.alive and os.clock() - t0 < s.MarkTime do
				ring.spin = 0.6 + 3.4 * math.clamp((os.clock() - t0) / s.MarkTime, 0, 1)
				task.wait()
			end
		end)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			LegendKit.cinematic("ChoirCam", total + 1.2, function(t)
				local k = if t < total then math.clamp(t / 0.6, 0, 1) else 1 - math.clamp((t - total) / 1.2, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(0, 3 * k, 10 * k)
			end)
		end
	end
	local list = {}
	for i, v in ipairs(data.targets or {}) do
		local head = v:FindFirstChild("Head") :: BasePart?
		if head then
			task.delay((i - 1) * 0.15, function()
				if not head.Parent then
					return
				end
				local m = LegendKit.meshPart("ChoirMark", { Material = Enum.Material.Neon, Color = GOLD })
				m.Size = Vector3.new(0.1, 0.04, 0.1)
				list[v] = m
				Common.cleanup(m, total + 1)
				local hl = LegendKit.tint(v, WHITE, 0.85, GOLD, total + 0.3)
				local t0 = os.clock()
				Kit.every(function()
					if not m.Parent or not head.Parent then
						hl:Destroy()
						return false
					end
					local t = os.clock() - t0
					local k = math.clamp(t / 0.2, 0, 1)
					local cam = workspace.CurrentCamera
					local p = head.Position + Vector3.new(0, 2.6, 0)
					-- standing up, turned to face this screen
					local face = if cam then CFrame.lookAt(p, cam.CFrame.Position) else CFrame.new(p)
					m.Size = Vector3.new(2.4 * k + 0.1, 0.04, 2.4 * k + 0.1)
					m.CFrame = face * CFrame.Angles(math.rad(90), 0, 0)
					m.Color = GOLD:Lerp(WHITE, 0.5 + 0.5 * math.sin(t * 9))
					return true
				end)
				local _, a = Common.anchor(CFrame.new(head.Position + Vector3.new(0, 2.6, 0)), 1)
				Kit.sparks(a, 8, { color = GOLD, core = WHITE })
				LegendKit.sfx("ChoirNote", head)
			end)
		end
	end
	marks[key] = list
end

-- ===== launch: one blade at each target =====

function ChoirOfBlades.launch(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local flight: number = data.flight or 0.35
	local ring = char and rings[char]
	LegendKit.sfx("ChoirSwish", data.start)
	local list = marks[key] or {}
	marks[key] = nil
	for _, m in pairs(list) do
		Kit.fade(m, flight + 0.1)
	end
	for i, info in ipairs(data.blades or {}) do
		local bl = ring and ring.blades[((i - 1) * 2) % COUNT + 1]
		if not bl or bl.free then
			bl = newBlade()
			bl.place(CFrame.new(data.start))
			bl.show(true)
		end
		bl.free = true
		local startCf = bl.b.CFrame * CFrame.new(-BLADE_OFF * BLADE_SCALE)
		local from = startCf.Position
		local victim: Model? = info.victim
		local target = function(): Vector3
			if info.to and victim then
				local vr = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
				if vr then
					return vr.Position
				end
			end
			return info.wall or info.to or from
		end
		-- a curve out to the side and up first, then in
		local side = startCf.RightVector * (if i % 2 == 0 then 1 else -1) * 6 + Vector3.new(0, 5, 0)
		local line = Common.part({ Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.3 })
		Common.cleanup(line, flight + 1)
		local prev = from
		Kit.every(function(_dt, t)
			if not bl.b.Parent then
				return false
			end
			local k = math.clamp(t / flight, 0, 1)
			local to = target()
			local ctrl = from:Lerp(to, 0.35) + side
			local p = from:Lerp(ctrl, k):Lerp(ctrl:Lerp(to, k), k)
			local d = p - prev
			if d.Magnitude > 1e-3 then
				-- the blade points along its flight, tip first
				local grip = CFrame.lookAt(p, p + d) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -3, 0)
				bl.place(grip)
				local len = math.min((p - from).Magnitude, 10)
				line.Size = Vector3.new(0.08, 0.08, math.max(len, 0.1))
				line.CFrame = CFrame.lookAt(p - d.Unit * len / 2, p)
			end
			prev = p
			if k >= 1 then
				Kit.fade(line, 0.4)
				if info.wall then
					LegendKit.sfx("ChoirHit", p)
				end
				shatterAt(p, 6)
				Kit.fade({ bl.b, bl.e }, 0.15)
				return false
			end
			return true
		end)
	end
	if char then
		task.delay(0.05, function()
			endRing(char)
		end)
	end
end

function ChoirOfBlades.strike(data)
	local char: Model = data.caster
	for _, victim in ipairs(data.victims or {}) do
		local vRoot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot then
			Kit.hitOverlay(victim, GOLD, 0.4)
			LegendKit.sfx("ChoirHit", vRoot)
			local _, a = Common.anchor(CFrame.new(vRoot.Position), 1)
			Kit.sparks(a, 12, { color = SKY, core = WHITE })
		end
	end
	if char then
		task.delay(0.4, function()
			LegendKit.aura(char, GOLD, WHITE, 3)
		end)
	end
end

return ChoirOfBlades
