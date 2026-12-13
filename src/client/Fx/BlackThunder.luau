-- Black Thunder look (Rare, Lightning + Shadow: "a dark mark appears, then lightning strikes it after a delay",
-- Wizard Combo Spells §4 row 17; Shock, Blind). Server: Forms/Mark.luau (SpellFx "SpellStep" fx "BlackThunder":
-- mark, strike). Phase C/E look rules; colours: Config Elements.BlackThunder (violet rim, pale cold-violet arcs,
-- near-black channel). Lightning turned inside out: the channel is BLACK with a cold violet rim, and only a hair of
-- white-hot core for the first two frames (look rule 1 kept: the white core still leads the hit).
--
-- In plain words, phase by phase:
--   charge   (pose "BlackThunder": the right arm raised high, palm up, a knot of darkness in it, the left hand
--            low and clawed) a void knot (Fx/Void) grows on the palm, violet arcs snapping off it, dark smoke.
--   mark     the hand drives down at the spot: a black streak from the palm to the ground. A torn ring of void opens
--            there (Blender VoidRift) over a dark stain; violet static crawls over the mark and a thin violet ring
--            shrinks toward its middle for the whole delay (a countdown); a dark cloud gathers high above it with
--            violet sheet lightning; in the last moment leaders feel their way down and a streamer reaches up.
--   strike   a short world dim; the black channel cracks down at full length (re-striking twice, thinning),
--            violet glow round it, a hair of white core for 2 frames; at the ground a 3-frame violet star, an
--            electric starburst, a burst of darkness (Void.burst), splinters of void, a jagged ring with a dark
--            band, violet sparks, and a Lichtenberg burn that stays. Bodies hit flash violet with current over them.
--
-- Interface: BlackThunder.charge(data, windUp) (Fx/Charge.luau OWN), BlackThunder.mark / strike (SpellStep).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Void = require(script.Parent.Void)

local BlackThunder = {}

local HIGH = 30 -- studs above the mark where the dark cloud gathers

local function randomFlat(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- a black bolt: near-black channel, violet rim copy, optional white hair core for the first frames
local function blackBolt(a: Vector3, b: Vector3, width: number, life: number, el, core: boolean?)
	Shock.fork(a, b, width, el.Dark, 0, life)
	Shock.fork(a, b, width * 2, el.Primary, 0.5, life * 0.85)
	if core then
		Shock.fork(a, b, width * 0.3, el.Core, 0, 0.04)
	end
end

-- ===== charge: a knot of darkness on the palm =====

function BlackThunder.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local knot = Void.knot(p0, 0.3, { suck = true, lod = lod, violet = 1 })
	local t0 = os.clock()
	local done = false
	Kit.starFlash(p0, el.Primary, 1.6, 2, { pop = false, streak = false })
	Common.sound("ZapCharge", p0)
	local nextArc = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		knot:set(p, 0.3 + 0.9 * e)
		if t >= nextArc then
			nextArc = t + 0.06 - 0.025 * k
			local d = Shock.randomUnit()
			local len = 0.6 + 1.4 * e + math.random() * 0.5
			Shock.fork(p, p + d * len, 0.12 + 0.06 * e, el.Dark, 0, 0.06)
			Shock.fork(p, p + d * len * 0.9, 0.25 + 0.1 * e, el.Primary, 0.5, 0.05)
			if math.random() < 0.5 then
				Shock.armArc(char, "Right")
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			knot:stop(cancelled)
			if cancelled then
				Common.sound("CastFizzle", p0)
			end
		end,
	}
end

-- ===== mark: the dark mark and the countdown =====

function BlackThunder.mark(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local delay: number = data.delay or 1.1
	local radius: number = data.radius or 6.5
	local budget = Kit.budget.new(point, Kit.isMine(caster))
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.from

	-- the hand drives down: a black streak from the palm to the spot
	Kit.starFlash(from, el.Primary, 3.5, 2)
	local pts = Shock.kinks(from, point + normal * 0.3, 5, 0.12)
	for i = 2, #pts do
		blackBolt(pts[i - 1], pts[i], 0.35, 0.12, el)
	end
	Common.sound("ZapStrike", from)
	Kit.starFlash(point + normal * 0.5, el.Primary, 4, 2, { pop = false })

	-- the mark: a torn ring of void over a dark stain
	Void.rift(point, normal, radius * 2, { life = delay + 0.3, spin = 0.8, grow = { 0.5, 1 } })
	Void.stain(point, normal, radius * 1.6, delay + 2)
	-- the countdown: a thin violet ring shrinking toward the middle
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.1, normal),
		scale = Vector3.new(radius, 2.5, radius),
		grow = Vector3.new(0.08, 1, 0.08),
		growEase = "in",
		time = delay,
		hold = 0.85,
		color = el.Primary,
		alpha = { 0.25, 0.6 },
		dark = el.Dark,
	})
	-- the dark cloud gathering high above
	local sky = point + Vector3.new(0, HIGH, 0)
	local cloud = Common.part({
		Size = Vector3.new(radius * 2, 2, radius * 2),
		CFrame = CFrame.new(sky),
		Transparency = 1,
	})
	Common.cleanup(cloud, delay + 2.5)
	local smoke = Common.emitter(
		cloud,
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.MID),
			Shape = Enum.ParticleEmitterShape.Box,
			Size = Common.nseq({ { 0, radius * 0.9 }, { 1, radius * 1.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.25 }, { 0.8, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = if budget.lod >= 0.5 then 16 else 7,
		})
	)
	budget:take("emitters", 1)

	local nextStatic, nextFlicker = 0, 0
	Kit.every(function(_dt, t)
		if t >= delay then
			smoke.Enabled = false
			return false
		end
		local k = t / delay
		-- violet static crawling over the mark, faster as it nears
		if t >= nextStatic then
			nextStatic = t + 0.09 - 0.05 * k
			local s = point + randomFlat() * math.random() * radius * 0.9 + normal * 0.12
			Common.arc(s, s + randomFlat() * (0.8 + math.random() * 1.4), el.Secondary, 0.06, 0.07, nil, 3)
			if math.random() < 0.4 then
				Common.arc(s, s + randomFlat() * 1.2, el.Dark, 0.12, 0.07, nil, 3)
			end
		end
		-- sheet lightning crawling through the dark cloud
		if t >= nextFlicker then
			nextFlicker = t + 0.12 + math.random() * 0.18 - 0.08 * k
			local a = sky + randomFlat() * radius * math.random() + Vector3.new(0, math.random(), 0)
			Shock.fork(a, a + randomFlat() * (3 + math.random() * 4), 0.3, el.Primary, 0.3, 0.08, true)
		end
		return true
	end)
	-- the last moment: leaders feeling their way down, a streamer reaching up from the mark
	task.delay(math.max(delay - 0.24, 0), function()
		local p = sky + randomFlat() * 1.5
		for i = 1, 3 do
			task.delay((i - 1) * 0.06, function()
				local q = p:Lerp(point, 0.24) + randomFlat() * 1.4
				blackBolt(p, q, 0.18, 0.08, el)
				p = q
			end)
		end
		task.delay(0.14, function()
			Shock.fork(point, point + normal * 2.5 + randomFlat() * 0.5, 0.15, el.Secondary, 0.3, 0.08)
		end)
	end)
end

-- ===== strike: the black bolt =====

function BlackThunder.strike(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 6.5
	local mine = Kit.isMine(caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local top = point + Vector3.new(0, HIGH, 0) + randomFlat() * 2
	local gp = point + normal * 0.2

	Kit.stage({ from = point, hold = 0.15, worldOnly = true, tint = el.Primary, world = 0.5, desaturate = 0.2 })
	-- the channel: black, violet-rimmed, re-striking twice down new paths, thinner each time
	for s = 0, 2 do
		task.delay(s * 0.06, function()
			local pts = Shock.kinks(top, gp, 7, 0.16)
			local w = 1.1 * (1 - 0.3 * s)
			for i = 2, #pts do
				blackBolt(pts[i - 1], pts[i], w, 0.3 - s * 0.06, el, s == 0)
			end
			Shock.glowPath(pts, 1.5 * (1 - 0.3 * s), 0.35, el.Primary, 0.75)
			if s == 0 and budget.lod >= 0.5 then
				for _ = 1, 2 do
					local from = pts[math.random(2, math.max(2, #pts - 1))]
					local to = from + randomFlat() * (3 + math.random() * 4) - Vector3.new(0, 3 + math.random() * 4, 0)
					blackBolt(from, to, 0.35, 0.14, el)
				end
			end
		end)
	end
	Kit.starFlash(point + normal * 1.2, el.Primary, 11, 3, { core = el.Core })
	Shock.spark(point + normal, 3.4, 3, el.Primary)
	Common.sound("ZapStrike", point)
	Common.sound("SlamImpact", point)
	Common.shake(if mine then 0.45 else 0.18, 0.25, point, 50)
	for _, h in ipairs(data.hits or {}) do
		if h.outcome == "hit" then
			Shock.hit(h.victim, el, { color = el.Primary })
		end
	end
	task.delay(0.035, function()
		Void.burst(point + normal * 0.8, { size = 1.4, normal = normal, budget = budget })
	end)
	task.delay(0.06, function()
		Shock.ring(point, normal, 0.6, radius * 1.4, 0.32, { color = el.Secondary, rim = el.Primary, dark = el.Dark })
		Void.shards(point + normal * 0.5, normal, if budget.lod >= 0.5 then 6 else 3, { up = 10 })
		Kit.sparks(point + normal * 0.5, 24, {
			color = el.Secondary,
			dir = normal,
			spread = 80,
			speed = { 35, 70 },
			life = { 0.18, 0.4 },
			gravity = 50,
			budget = budget,
		})
	end)
	Shock.burn(point, normal, 5.5, el, { cracks = true })
	Kit.floorLight(point, el.Light, 14, 1.6, 0.4, { budget = budget })
end

return BlackThunder
