-- Hellfire Lash look (Legendary D6, Demon, a burning bone whip, grab and launch; vault Wizard Legendary Abilities.md
-- "Batch 3", W-071). Server: Forms/HellfireLash.luau decides every hit; this only draws. OwnSteps: this module draws
-- the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch3.py (asset VfxKitLash). Colours: black, crimson, lava, ember.
--
-- charge : a charred bone handle grows in the right fist and a burning whip uncoils from it, whirled overhead; black
--          bat wings with glowing veins open on the back
-- aim    : a burning line locks onto the target (a red outline on them); the whip trails behind, swaying
-- crack  : the whip snaps out to the target with a crack and a flash; it wraps them and drags them in, leaving a
--          burning streak on the ground. No target: it cracks on the ground at the aim.
-- launch : a second crack under them and a column of fire throws them up; the whip crumbles to embers, wings fold

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Lash

local HellfireLash = { OwnSteps = true }

local BLACK = Color3.fromRGB(22, 16, 16)
local CHAR = Color3.fromRGB(44, 30, 28)
local CRIMSON = Color3.fromRGB(178, 20, 26)
local LAVA = Color3.fromRGB(255, 96, 30)
local EMBER = Color3.fromRGB(255, 170, 60)
local SCORCH = Color3.fromRGB(46, 30, 24)
local COLORS = { ash = Color3.fromRGB(86, 80, 78), ember = LAVA }

local SCALE = 1.1 -- the handle
local HANDLE_TOP = 1.62 -- studs along the handle (scale 1) where the whip leaves it
local SEGMENTS = 16
local REST = 7 -- studs of whip

local function cfg()
	return Config.Spells.List.HellfireLash
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

-- ===== the whip =====

local whips: { [Instance]: any } = {}

local function bezier(a: Vector3, c: Vector3, b: Vector3, k: number): Vector3
	return a:Lerp(c, k):Lerp(c:Lerp(b, k), k)
end

local function makeWhip(char: Model)
	if whips[char] then
		return whips[char]
	end
	local w = { mode = "swirl", angle = 0, alive = true, made = os.clock() }
	w.handle = LegendKit.weapon(char, {
		{
			name = "LashHandle",
			off = Vector3.new(-0.0289, 0.2704, 0),
			props = { Material = Enum.Material.Slate, Color = CHAR },
		},
	}, { scale = SCALE, colors = COLORS, life = 12 })
	w.segs = {}
	for i = 1, SEGMENTS do
		local k = i / SEGMENTS
		local p = Common.part({
			Material = Enum.Material.Neon,
			Color = LAVA:Lerp(CRIMSON, k),
			Size = Vector3.new(0.2, 0.2, 0.2),
		})
		Common.cleanup(p, 12)
		w.segs[i] = p
	end
	w.tip = LegendKit.meshPart("LashTip", { Material = Enum.Material.Neon, Color = EMBER })
	w.tip.Size = w.tip.Size * 0.9
	Common.cleanup(w.tip, 12)
	Common.emitter(w.tip, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(EMBER, CRIMSON),
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.05 } }),
		Lifetime = NumberRange.new(0.25, 0.45),
		Speed = NumberRange.new(0, 2),
		Acceleration = Vector3.new(0, 8, 0),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 40,
	})
	local last = os.clock()
	local tipPos: Vector3? = nil
	w.stop = LegendKit.follow(char, function(frames, _ch)
		if not w.alive then
			return
		end
		local hand = LegendKit.partFrame(frames, char, "RightHand")
		local torso = LegendKit.partFrame(frames, char, "UpperTorso")
		local hp = w.handle.byName.LashHandle
		if not hand or not torso or not hp then
			return
		end
		local now = os.clock()
		local dt = now - last
		last = now
		local top = (hp.part.CFrame * CFrame.new(0, (HANDLE_TOP - 0.27) * SCALE, 0)).Position
		local grow = math.clamp((now - w.made) / 0.5, 0, 1)
		local len = REST * grow
		local want: Vector3
		local sag = Vector3.new(0, -1.2, 0)
		if w.mode == "swirl" then
			w.angle += dt * 10
			want = top + Vector3.new(math.cos(w.angle) * len * 0.75, 1.2, math.sin(w.angle) * len * 0.75)
			sag = Vector3.new(math.cos(w.angle - 1.2), 0, math.sin(w.angle - 1.2)) * len * 0.25
		elseif w.mode == "trail" then
			local back = torso.LookVector * -1
			want = top + back * len * 0.6 + Vector3.new(0, -len * 0.45, 0) + torso.RightVector * math.sin(now * 3) * 0.8
			sag = Vector3.new(0, -0.6, 0)
		elseif w.mode == "lash" then
			local k = math.clamp((now - w.lashAt) / 0.12, 0, 1)
			local goal = w.goal()
			want = (w.lashFrom :: Vector3):Lerp(goal, k * k)
			sag = Vector3.new(0, 2.5 * (1 - k), 0)
		else -- "rip": up and over
			local k = math.clamp((now - w.lashAt) / 0.2, 0, 1)
			local goal = w.goal()
			want = goal:Lerp(goal + Vector3.new(0, 9, 0), k)
			sag = Vector3.new(0, 1.5, 0)
		end
		-- the tip lags a little behind where it wants to be (a whip, not a stick), except when lashing
		if not tipPos or w.mode == "lash" or w.mode == "rip" then
			tipPos = want
		else
			tipPos = (tipPos :: Vector3):Lerp(want, math.clamp(dt * 14, 0, 1))
		end
		local tp = tipPos :: Vector3
		local ctrl = top:Lerp(tp, 0.5) + sag
		local prev = top
		for i, p in ipairs(w.segs) do
			local q = bezier(top, ctrl, tp, i / SEGMENTS)
			local d = q - prev
			local l = d.Magnitude
			if l > 1e-3 then
				local th = 0.24 - 0.12 * (i / SEGMENTS)
				p.Size = Vector3.new(th, th, l + 0.05)
				p.CFrame = CFrame.lookAt(prev:Lerp(q, 0.5), q)
			end
			prev = q
		end
		local before = bezier(top, ctrl, tp, 0.94)
		if (tp - before).Magnitude > 1e-3 then
			w.tip.CFrame = CFrame.lookAt(tp, tp + (tp - before)) * CFrame.Angles(-math.pi / 2, 0, 0)
		end
		for i, p in ipairs(w.segs) do
			p.Color = LAVA:Lerp(CRIMSON, i / SEGMENTS):Lerp(EMBER, 0.25 + 0.25 * math.sin(now * 12 - i * 0.6))
		end
	end)
	function w.lash(goal: () -> Vector3, mode: string?)
		w.mode = mode or "lash"
		w.lashAt = os.clock()
		w.lashFrom = w.tip.Position
		w.goal = goal
	end
	function w.remove()
		if not w.alive then
			return
		end
		w.alive = false
		w.stop()
		w.handle:remove("crumble")
		for i, p in ipairs(w.segs) do
			task.delay(i * 0.02, function()
				if p.Parent then
					local _, a = Common.anchor(CFrame.new(p.Position), 1)
					Kit.sparks(a, 2, { color = EMBER, core = LAVA })
					Common.tween(p, 0.2, { Color = SCORCH })
					Kit.fade(p, 0.3)
				end
			end)
		end
		Kit.fade(w.tip, 0.3)
	end
	whips[char] = w
	return w
end

local function endWhip(char: Instance)
	local w = whips[char]
	whips[char] = nil
	if w then
		w.remove()
	end
end

-- ===== wings =====

local wings: { [Instance]: any } = {}

local function makeWings(char: Model)
	if wings[char] then
		return
	end
	local skin = { Material = Enum.Material.Slate, Color = BLACK }
	local veins = { Material = Enum.Material.Neon, Color = LAVA, Transparency = 0.1 }
	wings[char] = LegendKit.body(char, {
		{ name = "LashWingL", off = Vector3.new(-1.8592, 0.0839, 0.7307), at = "back", side = -1, props = skin },
		{ name = "LashWingGlowL", off = Vector3.new(-2.5603, -0.0439, 0.9), at = "back", side = -1, props = veins },
		{ name = "LashWingR", off = Vector3.new(1.8592, 0.0839, 0.7307), at = "back", side = 1, props = skin },
		{ name = "LashWingGlowR", off = Vector3.new(2.5603, -0.0439, 0.9), at = "back", side = 1, props = veins },
	}, { life = 12 })
	table.insert(wings[char].extra, LegendKit.tint(char, Color3.fromRGB(40, 10, 10), 0.6, CRIMSON, 12))
end

local function endWings(char: Instance)
	local h = wings[char]
	wings[char] = nil
	if h then
		h:remove("crumble", COLORS)
	end
end

local function finish(char: Model?)
	if not char or not whips[char] then
		return
	end
	endWhip(char)
	task.delay(0.4, function()
		endWings(char)
		LegendKit.aura(char, CRIMSON, LAVA, 3)
	end)
end

-- ===== charge =====

function HellfireLash.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	makeWhip(char)
	makeWings(char)
	LegendKit.sfx("LashSwish", root or char)
	LegendKit.sfx("LashSwish", root or char, windUp * 0.5)
	if root then
		Kit.floorLight(root.Position - Vector3.new(0, 2.5, 0), CRIMSON, 12, 2, windUp + cfg().AimTime)
		Mesh.play("FlameCrown", {
			cf = Mesh.up(root.Position - Vector3.new(0, 2.9, 0)),
			scale = 1.4,
			grow = 1.3,
			time = windUp + 0.4,
			color = LAVA,
			colorTo = CRIMSON,
			alpha = { 0.2, 1 },
			hold = 0.6,
		})
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endWhip(char)
				endWings(char)
				LegendKit.endAnim(char, 0.25)
			end
		end,
	}
end

-- ===== aim: the lock line =====

local aims: { [string]: any } = {}

function HellfireLash.aim(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local target: Model? = data.target
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		local w = whips[char] or makeWhip(char)
		w.mode = "trail"
	end
	local line = Common.part({ Material = Enum.Material.Neon, Color = CRIMSON, Transparency = 0.3 })
	Common.cleanup(line, data.aimTime + 1)
	local lock: Highlight? = nil
	if target then
		lock = LegendKit.tint(target, CRIMSON, 0.8, LAVA, data.aimTime + 0.2)
	else
		local g = Ground.find(data.at, Vector3.yAxis, 8)
		local p = if g then g.position else data.at
		local mark = LegendKit.ring(p + Vector3.new(0, 0.1, 0), 2.2, 0.25, CRIMSON, 0.3, 16)
		for _, m in ipairs(mark) do
			Common.cleanup(m, data.aimTime + 0.6)
		end
		task.delay(data.aimTime, function()
			Kit.fade(mark, 0.2)
		end)
	end
	local t0 = os.clock()
	Kit.every(function()
		if not line.Parent then
			return false
		end
		local t = os.clock() - t0
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local a = if root then root.Position + Vector3.new(0, 1, 0) else nil
		local b: Vector3? = data.at
		if target then
			local vr = target:FindFirstChild("HumanoidRootPart") :: BasePart?
			b = if vr then vr.Position else nil
		end
		if a and b then
			local k = math.clamp(t / 0.25, 0, 1)
			local e = a:Lerp(b, k)
			local l = (e - a).Magnitude
			local pulse = 0.5 + 0.5 * math.sin(t * 16)
			line.Size = Vector3.new(0.12 + 0.08 * pulse, 0.12 + 0.08 * pulse, math.max(l, 0.1))
			line.CFrame = CFrame.lookAt(a:Lerp(e, 0.5), e)
			line.Color = CRIMSON:Lerp(LAVA, pulse)
		end
		return t < data.aimTime + 0.1
	end)
	aims[key] = { line = line, lock = lock }
end

-- ===== crack =====

local function burnStreak(a: Vector3, b: Vector3, stay: number)
	local ga = Ground.find(a, Vector3.yAxis, 8)
	local gb = Ground.find(b, Vector3.yAxis, 8)
	local pa = (if ga then ga.position else a - Vector3.new(0, 3, 0)) + Vector3.new(0, 0.06, 0)
	local pb = (if gb then gb.position else b - Vector3.new(0, 3, 0)) + Vector3.new(0, 0.06, 0)
	local l = (pb - pa).Magnitude
	if l < 0.5 then
		return
	end
	local cf = CFrame.lookAt(pa:Lerp(pb, 0.5), pb)
	local scorch = Common.part({
		Material = Enum.Material.Slate,
		Color = SCORCH,
		Size = Vector3.new(1.6, 0.05, l),
		CFrame = cf,
	})
	local ember = Common.part({
		Material = Enum.Material.Neon,
		Color = LAVA,
		Size = Vector3.new(0.4, 0.07, l),
		CFrame = cf + Vector3.new(0, 0.01, 0),
	})
	Common.cleanup(scorch, stay + 2)
	Common.cleanup(ember, stay + 2)
	local fire = Common.emitter(ember, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(EMBER, CRIMSON),
		Size = Common.nseq({ { 0, 0.6 }, { 1, 0.1 } }),
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(2, 5),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(15, 15),
		Rate = math.clamp(l * 6, 10, 80),
	})
	task.delay(stay, function()
		fire.Enabled = false
		Common.tween(ember, 0.6, { Color = SCORCH })
		Kit.fade({ scorch, ember }, 1)
	end)
end

function HellfireLash.crack(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local a = aims[key]
	aims[key] = nil
	if a then
		Kit.fade(a.line, 0.1)
		if a.lock then
			a.lock:Destroy()
		end
	end
	local victim: Model? = data.victim
	local w = char and whips[char]
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp + s.AimTime)
	end
	local at: Vector3 = data.at
	if w then
		w.lash(function()
			local vr = victim and victim:FindFirstChild("UpperTorso") :: BasePart?
			return if vr then vr.Position else at
		end)
	end
	task.delay(0.12, function()
		LegendKit.sfx("LashCrack", at)
		local _, att = Common.anchor(CFrame.new(at), 1)
		Kit.starFlash(att, EMBER, 7, 2)
		Kit.sparks(att, 22, { color = LAVA, core = EMBER })
		Mesh.play("ShockRing", {
			cf = CFrame.new(at) * CFrame.Angles(math.rad(90), 0, 0),
			scale = 1,
			grow = 3,
			time = 0.3,
			color = EMBER,
			colorTo = CRIMSON,
			cut = false,
		})
		if LegendKit.isMine(char) then
			LegendKit.shake(0.5, 0.2)
		end
		if victim then
			Kit.hitOverlay(victim, LAVA, 0.4)
			if data.to then
				burnStreak(at, data.to, data.stay or 2.5)
			end
			-- (a launch that never comes: the target fell or left)
			task.delay(s.YankTime + s.LaunchDelay + 1, function()
				finish(char)
			end)
		else
			burnStreak(at - Vector3.new(1.5, 0, 1.5), at + Vector3.new(1.5, 0, 1.5), data.stay or 2.5)
			-- nothing caught: the whip comes back and crumbles
			task.delay(0.3, function()
				finish(char)
			end)
		end
	end)
end

-- ===== launch =====

function HellfireLash.launch(data)
	local s = cfg()
	local char: Model = data.caster
	local victim: Model? = data.victim
	local at: Vector3 = data.at
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp + s.AimTime + s.YankTime + s.LaunchDelay)
		local w = whips[char]
		if w then
			w.lash(function()
				return at
			end, "rip")
		end
	end
	LegendKit.sfx("LashCrack", at)
	LegendKit.sfx("LashFire", at)
	LegendKit.sfx("LashWhump", at)
	local g = Ground.find(at, Vector3.yAxis, 8)
	local floor = if g then g.position else at - Vector3.new(0, 3, 0)
	Mesh.play("FlameJet", {
		cf = Mesh.up(floor),
		scale = Vector3.new(4 / 2.2, 14 / 6, 4 / 2.2),
		grow = Vector3.new(1.2, 1.3, 1.2),
		time = 0.7,
		color = EMBER,
		colorTo = CRIMSON,
		hold = 0.3,
	})
	Mesh.play("ShockRing", {
		cf = Mesh.up(floor + Vector3.new(0, 0.2, 0)),
		scale = 2,
		grow = 4,
		time = 0.4,
		color = LAVA,
		colorTo = CRIMSON,
	})
	local _, att = Common.anchor(CFrame.new(at), 1.5)
	Kit.starFlash(att, EMBER, 10, 3)
	Kit.sparks(att, 30, { color = LAVA, core = EMBER })
	Kit.floorLight(floor, LAVA, 18, 4, 0.6)
	if victim then
		Kit.hitOverlay(victim, LAVA, 0.5)
		-- the thrown body trails fire
		local vr = victim:FindFirstChild("UpperTorso") :: BasePart?
		if vr then
			local e = Common.emitter(vr, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(EMBER, CRIMSON),
				Size = Common.nseq({ { 0, 1 }, { 1, 0.1 } }),
				Lifetime = NumberRange.new(0.3, 0.5),
				Speed = NumberRange.new(0, 2),
				Rate = 60,
			})
			task.delay(1.2, function()
				e.Enabled = false
				Common.cleanup(e, 1)
			end)
		end
	end
	if LegendKit.isMine(char) then
		LegendKit.shake(0.8, 0.3)
	end
	task.delay(0.3, function()
		finish(char)
	end)
end

return HellfireLash
