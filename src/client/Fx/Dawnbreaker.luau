-- Dawnbreaker look (Legendary A3, Angel, great bow, zone denial; vault Wizard Legendary Abilities.md "Batch 2",
-- W-070). Server: Forms/Dawnbreaker.luau decides every hit; this only draws. OwnSteps: this module draws the charge
-- and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch2.py (asset VfxKitDawn). Colours: dawn orange-gold, white, warm gold.
--
-- charge : warm dawn light; thin light lines streak into the left hand and the bow draws itself there; wings made
--          of thin light lines, a sun disc turning behind the head
-- draw   : an orange-gold circle at the target (the DawnSigil turning, its edge pulsing; it stays while the rain
--          lasts); the bow raised at the sky, a glowing string drawn back to the cheek with a light arrow nocked
-- loose  : a volley of light arrows streaks up into the sky; the rain begins: arrows falling into the circle, each
--          landing with a flash and staying stuck in the ground, glowing; a warm light over the circle
-- tick   : bodies stung by the rain flash gold; the last tick ends the circle and the stuck arrows fade

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Dawn

local Dawnbreaker = { OwnSteps = true }

local WHITE = Color3.fromRGB(255, 252, 240)
local GOLD = Color3.fromRGB(255, 206, 110)
local DAWN = Color3.fromRGB(255, 150, 60)
local PALE = Color3.fromRGB(245, 228, 190)

local BOW = {
	{ name = "DawnBow", off = Vector3.new(0, 0, 0.1841), props = { Material = Enum.Material.Metal, Color = PALE } },
	{ name = "DawnEdge", off = Vector3.new(0, 0, 0.1), props = { Material = Enum.Material.Neon, Color = DAWN } },
}
local STRING_TOP = Vector3.new(0, 3.45, 0.32)
local STRING_BOTTOM = Vector3.new(0, -3.45, 0.32)
local ARROW = Vector3.new(0.28, 3.22, 0.32) -- DawnArrow's kit size (long along Y, the head at +Y)
local COLORS = { shard = GOLD, core = WHITE }
local RAIN_SCALE = 1.7 -- the falling arrows (about 5.5 studs long)

local function cfg()
	return Config.Spells.List.Dawnbreaker
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local function arrow(scale: number, color: Color3?): BasePart
	return LegendKit.meshPart("DawnArrow", {
		Material = Enum.Material.Neon,
		Color = color or GOLD,
		Size = ARROW * scale,
	})
end

-- a thin glowing bar from a to b
local function bar(p: BasePart, a: Vector3, b: Vector3)
	local d = b - a
	p.Size = Vector3.new(0.06, 0.06, math.max(d.Magnitude, 0.01))
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- ===== the bow (left hand), its string and nocked arrow, the wings and the sun disc =====

local bows: { [Instance]: any } = {}
local bodies: { [Instance]: any } = {}

local function makeBow(char: Model)
	if bows[char] then
		return bows[char]
	end
	local h = LegendKit.weapon(char, BOW, {
		scale = Clip.SCALE,
		hand = "LeftHand",
		gripCh = "lgrip",
		turnCh = "lturn",
		grip = 0,
		turn = 180,
		colors = COLORS,
		onFrame = function(w, t)
			local e = w.byName.DawnEdge
			if e then
				e.part.Color = DAWN:Lerp(GOLD, 0.5 + 0.5 * math.sin(t * 6))
			end
		end,
	})
	bows[char] = h
	-- the string (two glowing bars meeting at the draw point) and the nocked arrow
	local s1 = Common.part({ Material = Enum.Material.Neon, Color = WHITE, Size = Vector3.one * 0.06 })
	local s2 = Common.part({ Material = Enum.Material.Neon, Color = WHITE, Size = Vector3.one * 0.06 })
	local nock = arrow(Clip.SCALE)
	nock.Transparency = 1
	for _, p in ipairs({ s1, s2, nock }) do
		Common.cleanup(p, 12)
	end
	h.extra = { s1, s2, nock }
	h.stopString = LegendKit.follow(char, function(frames, ch)
		if not h.alive then
			return
		end
		local bow = h.byName.DawnBow
		if not bow then
			return
		end
		local origin = bow.part.CFrame * CFrame.new(-bow.off)
		local top = origin * (STRING_TOP * Clip.SCALE)
		local bottom = origin * (STRING_BOTTOM * Clip.SCALE)
		local mid = (top + bottom) / 2
		local draw = if frames then ch("draw") else 0
		local rh = LegendKit.partFrame(frames, char, "RightHand")
		local at = if rh and draw > 0.01 then mid:Lerp(rh.Position, draw) else mid
		bar(s1, top, at)
		bar(s2, at, bottom)
		if draw > 0.1 and (origin.Position - at).Magnitude > 0.3 then
			-- the arrow's tail on the string, pointing out past the bow
			local d = (origin.Position - at).Unit
			local len = ARROW.Y * Clip.SCALE
			local c = at + d * len / 2
			nock.CFrame = CFrame.lookAt(c, c + d) * CFrame.Angles(-math.pi / 2, 0, 0)
			nock.Transparency = 0
		else
			nock.Transparency = 1
		end
	end)
	return h
end

local function removeBow(char: Instance, style: string)
	local h = bows[char]
	bows[char] = nil
	if h then
		if h.stopString then
			h.stopString()
		end
		Kit.fade(h.extra or {}, 0.2)
		h:remove(style)
	end
end

local function makeBody(char: Model)
	if bodies[char] then
		return
	end
	local wingProps = { Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.1 }
	bodies[char] = LegendKit.body(char, {
		{
			name = "DawnWingL",
			off = Vector3.new(-3.1522, 0.6008, 0.8572),
			at = "back",
			side = -1,
			scale = 0.9,
			spread = 0.3,
			props = wingProps,
		},
		{
			name = "DawnWingR",
			off = Vector3.new(3.1522, 0.6008, 0.8572),
			at = "back",
			side = 1,
			scale = 0.9,
			spread = 0.3,
			props = wingProps,
		},
		{
			name = "DawnSun",
			off = Vector3.new(0, 0.35, 0.85),
			at = "head",
			scale = 1.15,
			spin = 0.5,
			rest = CFrame.Angles(math.rad(90), 0, 0),
			props = { Material = Enum.Material.Neon, Color = DAWN, Transparency = 0.05 },
		},
	}, { life = 12 })
	table.insert(bodies[char].extra, LegendKit.tint(char, GOLD, 0.88, GOLD, 12))
end

local function removeBody(char: Instance)
	local h = bodies[char]
	bodies[char] = nil
	if h then
		h:remove("shatter", COLORS)
	end
end

-- ===== charge =====

function Dawnbreaker.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = LegendKit.isMine(char)
	local lod = if root then Kit.budget.lod(root.Position, mine) else 1
	if root then
		Kit.floorLight(root.Position - Vector3.new(0, 2.5, 0), DAWN, 14, 2, windUp + 1)
		-- thin light lines streaking in to the left hand
		local n = math.floor(12 * math.clamp(lod, 0.3, 1))
		for i = 1, n do
			local line = Common.part({ Material = Enum.Material.Neon, Color = if i % 2 == 0 then GOLD else DAWN })
			local a = math.random() * math.pi * 2
			local e = (math.random() - 0.3) * 1.2
			local from = Vector3.new(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
				* (7 + math.random() * 3)
			local t0 = windUp * 0.5 * math.random()
			local t1 = t0 + windUp * 0.35
			Common.cleanup(line, windUp + 0.5)
			Kit.every(function(_dt, t)
				if not line.Parent then
					return false
				end
				local hd = char:FindFirstChild("LeftHand") :: BasePart?
				local target = if hd then hd.Position else root.Position
				local k = math.clamp((t - t0) / (t1 - t0), 0, 1)
				local head = target + from * (1 - k) ^ 2
				local tail = target + from * math.min(1, (1 - k) ^ 2 + 0.25)
				bar(line, tail, head)
				line.Transparency = if t < t0 then 1 else 0.1
				if k >= 1 then
					line:Destroy()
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
		makeBow(char)
		makeBody(char)
		local h = char:FindFirstChild("LeftHand") :: BasePart?
		if h then
			local _, a = Common.anchor(CFrame.new(h.Position), 1.5)
			Kit.starFlash(a, GOLD, 9, 2)
			Kit.sparks(a, 20, { color = DAWN, core = WHITE })
			LegendKit.sfx("DawnCreak", h)
		end
	end
	task.delay(windUp * 0.65, form)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				removeBow(char, "fade")
				removeBody(char)
				LegendKit.endAnim(char, 0.25)
			else
				form()
			end
		end,
	}
end

-- ===== draw: the circle, the bow drawn at the sky =====

local circles: { [string]: any } = {}
local stuck: { [string]: { BasePart } } = {}

function Dawnbreaker.draw(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local drawTime: number = data.drawTime
	local rainTime: number = data.rainTime
	local mine = LegendKit.isMine(char)
	circles[key] = LegendKit.circle(point, normal, r, {
		sigil = "DawnSigil",
		color = DAWN,
		core = GOLD,
		dark = Color3.fromRGB(40, 22, 8),
		life = drawTime + rainTime + 0.4,
		every = 0.5,
		spin = 0.3,
	})
	stuck[key] = {}
	if char then
		LegendKit.startAnim(char, clip(), s.WindUp)
		makeBow(char)
		makeBody(char)
		LegendKit.sfx("DawnCreak", char:FindFirstChild("HumanoidRootPart") or point, drawTime * 0.3)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and mine then
			local f = Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z)
			if f.Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
			end
			local total = drawTime + 0.6
			LegendKit.cinematic("DawnCam", total + 1.2, function(t)
				local k = if t < total then math.clamp(t / 0.5, 0, 1) else 1 - math.clamp((t - total) / 1.2, 0, 1)
				k = k * k * (3 - 2 * k)
				return CFrame.new(2 * k, 1 * k, 8 * k)
			end)
		end
	end
end

-- ===== loose: the volley up, then the rain =====

local function rainArrow(key: string, point: Vector3, r: number, untilT: number, stay: number)
	local ang = math.random() * math.pi * 2
	local d = math.sqrt(math.random()) * r * 0.97
	local land = point + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
	local slant = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.5
	local dir = (Vector3.new(0, -1, 0) + slant).Unit
	local from = land - dir * 45
	local a = arrow(RAIN_SCALE, if math.random() < 0.5 then GOLD else WHITE)
	local fall = 0.38
	Common.cleanup(a, untilT + stay + 2)
	-- a streak of light behind each falling arrow, so the rain reads from far away
	local streak = Common.part({ Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.35 })
	Common.cleanup(streak, fall + 0.3)
	Kit.every(function(_dt, t)
		if not a.Parent then
			return false
		end
		local k = math.clamp(t / fall, 0, 1)
		local tip = from:Lerp(land, k)
		local c = tip - dir * ARROW.Y * RAIN_SCALE / 2
		a.CFrame = CFrame.lookAt(c, c + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		local tail = tip - dir * (ARROW.Y * RAIN_SCALE + 9)
		bar(streak, tail, tip - dir * ARROW.Y * RAIN_SCALE)
		streak.Size = Vector3.new(0.14, 0.14, streak.Size.Z)
		if k >= 1 then
			streak:Destroy()
			-- stuck in the ground a third of the way, glowing; a small flash
			local sunk = land + dir * 1.4
			local c2 = sunk - dir * ARROW.Y * RAIN_SCALE / 2
			a.CFrame = CFrame.lookAt(c2, c2 + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
			a.Color = DAWN
			local _, at = Common.anchor(CFrame.new(land + Vector3.new(0, 0.3, 0)), 0.6)
			Common.burst(at, 4, {
				Texture = Common.Tex.Sparkle,
				Color = ColorSequence.new(WHITE, GOLD),
				Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.25, 0.4),
				Speed = NumberRange.new(4, 9),
				SpreadAngle = Vector2.new(60, 60),
			})
			local list = stuck[key]
			if list then
				table.insert(list, a)
			else
				Kit.fade(a, 0.5)
			end
			return false
		end
		return true
	end)
end

function Dawnbreaker.loose(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.ground
	local r: number = data.radius
	local rainTime: number = data.rainTime
	local stay: number = data.stay or 2
	local start: Vector3 = data.start
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	LegendKit.sfx("DawnVolley", start)
	-- the volley streaking up from the bow
	local bowPos = start
	local b = char and bows[char]
	if b and b.byName.DawnBow then
		bowPos = b.byName.DawnBow.part.Position
	end
	local nUp = math.floor(18 * math.clamp(lod, 0.3, 1))
	for i = 1, nUp do
		local a = arrow(1, if i % 3 == 0 then WHITE else GOLD)
		local toward = (point - bowPos) * Vector3.new(1, 0, 1)
		local dir = (Vector3.new(0, 2.2, 0) + toward.Unit * 0.6 + Vector3.new(
			math.random() - 0.5,
			0,
			math.random() - 0.5
		) * 0.5).Unit
		local delay = i * 0.012
		Common.cleanup(a, 1.2)
		a.Transparency = 1
		Kit.every(function(_dt, t)
			if not a.Parent then
				return false
			end
			local k = (t - delay) / 0.7
			if k < 0 then
				return true
			end
			local c = bowPos + dir * (4 + 90 * k)
			a.CFrame = CFrame.lookAt(c, c + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
			a.Transparency = math.clamp(k * 1.3, 0, 1)
			if k >= 1 then
				a:Destroy()
				return false
			end
			return true
		end)
	end
	local _, at = Common.anchor(CFrame.new(bowPos), 1)
	Kit.starFlash(at, GOLD, 8, 2)
	-- the rain
	local untilT = rainTime
	Kit.floorLight(point, DAWN, r * 2.2, 3, rainTime + 0.6)
	local rate = 22 * math.clamp(lod, 0.3, 1)
	local acc = 0
	local nextSound = 0.35
	Kit.every(function(dt, t)
		if t > untilT then
			return false
		end
		if t > 0.35 then
			acc += dt * rate
			while acc >= 1 do
				acc -= 1
				rainArrow(key, point, r, untilT - t, stay)
			end
		end
		if t >= nextSound then
			nextSound = t + 0.9
			LegendKit.sfx("DawnRain", point)
		end
		return true
	end)
	if char then
		task.delay(0.5, function()
			removeBow(char, "shatter")
			removeBody(char)
			LegendKit.aura(char, GOLD, DAWN, 3)
		end)
	end
end

function Dawnbreaker.tick(data)
	local key = LegendKit.key(data)
	for _, victim in ipairs(data.victims or {}) do
		local vRoot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vRoot then
			Kit.hitOverlay(victim, GOLD, 0.25)
			local _, at = Common.anchor(CFrame.new(vRoot.Position + Vector3.new(0, 1, 0)), 0.8)
			Kit.sparks(at, 8, { color = GOLD, core = WHITE })
		end
	end
	if #(data.victims or {}) > 0 then
		LegendKit.sfx("DawnThud", data.ground)
	end
	if data.last then
		local c = circles[key]
		circles[key] = nil
		if c then
			c:finish(0.5)
		end
		local list = stuck[key] or {}
		stuck[key] = nil
		local stay = cfg().LeftoverStay
		for i, a in ipairs(list) do
			if a.Parent then
				Common.tween(a, stay * 0.8, { Color = GOLD })
				Kit.fade(a, 0.4, { delay = stay * (0.5 + 0.5 * i / math.max(#list, 1)) })
			end
		end
	end
end

return Dawnbreaker
