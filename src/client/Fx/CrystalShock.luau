-- Crystal Shock look (Rare reaction Frost + Lightning, Wizard Combo Spells §4 row 8: "ice crystals pop up and shock
-- anyone who touches them"). Source "RightHand", pose "CrystalShock". Server: Forms/IceField.luau (Field
-- "Crystals"), which sends SpellStep cast / burst / touch to this module. Colours: Elements.CrystalShock (ice cyan
-- body, pale electric gold current, cold storm-blue dark).
--
--   charge  a small quartz cluster (Blender ShockCrystal) grows on the open palm out of frost motes; blue-white
--           current crawls up the forearm and snaps between the crystal's points.
--   release frame one: a gold star at the palm and three crystal seeds streak to the spot (white-hot heads, cyan
--           trails). The warning: a thin frost rune marks the area, frost veins spread at every crystal's foot and
--           little arcs crackle over the ground where each crystal will stand (so it can be dodged).
--   burst   f0 the ground flashes white, a big gold star and a jagged electric ring race out; f1-f3 the quartz
--           clusters punch up one after another (overexposed white, settling to cyan ice), mist at their feet,
--           ice chips and gold streak sparks thrown off, a short floor light. Bodies caught get the electric-blue
--           overlay with current crawling over them.
--   stand   for the whole Duration the crystals hum: current runs up inside them and arcs leap crystal to crystal
--           and down into the ground every ~0.2 s; faint gold glints. A crystal touched lashes a bolt into the
--           body (touch). The ground under them: frost plus a dark Lichtenberg burn.
--   end     one last discharge (every crystal arcs to the ground at once), then they heat up white and pop one by
--           one in the order they rose (mist, chips); the frost and the burn fade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local CrystalShock = {}

local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC -- the blue-white of the current
-- the hit overlay: a saturated electric blue (a pale fill reads as a white ghost: review 2026-12-10)
local OVERLAY = Color3.fromRGB(70, 160, 255)

type Field = {
	crystals: { any },
	spots: { Vector3 },
	alive: boolean,
	point: Vector3,
	normal: Vector3,
	el: any,
	mine: boolean,
}
local fields: { [Instance]: Field } = {} -- caster -> the standing field (one per caster: the cooldown is longer)
local lastOverlay: { [Instance]: number } = {}

-- the overlay at most once a second per body (lingering effects must not keep bodies lit)
local function overlay(victim: Model?, el)
	if not victim then
		return
	end
	local t = os.clock()
	if t - (lastOverlay[victim] or -9) < 1 then
		return
	end
	lastOverlay[victim] = t
	Shock.hit(victim, el, { color = OVERLAY, time = 0.4, arcs = 4 })
end

-- ===== charge =====

function CrystalShock.charge(data, windUp: number)
	local char: Model = data.caster
	local handle = Frost.palmCharge(data, windUp, {
		pieces = {
			{ name = "ShockCrystal", rel = CFrame.new(0, -0.15, 0), length = 0.95, wide = 1 },
		},
		formAt = 0.3,
		grow = function(k: number)
			return 0.55 + 0.45 * k
		end,
		motes = 22,
	})
	if not handle then
		return nil
	end
	-- current crawling up the forearm and snapping between the crystal's points
	local done = false
	local t0 = os.clock()
	local nextArc = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent or Common.cancelledSince(char, t0) then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.09 + math.random() * 0.1
			local c = handle.crystals[1]
			if c and c.part.Parent and t > windUp * 0.3 then
				local base = c.part.Position
				local tip = c.tip()
				local a = base + Shock.randomUnit() * 0.45
				Common.arc(a, tip + Shock.randomUnit() * 0.3, WHITE, 0.04, 0.06, nil, 3)
				Common.arc(a, tip, ARC, 0.1, 0.05, nil, 3)
			end
			if math.random() < 0.45 then
				Shock.armArc(char)
			end
		end
		return t < windUp + 0.05
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			handle.stop(cancelled)
		end,
	}
end

-- ===== release + warning =====

-- a seed flying from the palm to a crystal's spot: a white-hot head with a cyan trail and a gold glint
local function seed(from: Vector3, to: Vector3, time: number, el)
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(from) })
	Common.cleanup(holder, time + 0.6)
	local tr = Frost.trail(holder, 0.32, 0.14, 0)
	local headAtt = Instance.new("Attachment")
	headAtt.Parent = holder
	local head = Common.emitter(headAtt, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.9 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.06, 0.08),
		Rate = 60,
		Speed = NumberRange.new(0),
		LockedToPart = true,
	})
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, (to - from).Magnitude * 0.18 + 1, 0)
	Kit.every(function(_dt, t)
		if not holder.Parent then
			return false
		end
		local k = math.min(t / time, 1)
		local a = from:Lerp(mid, k)
		local b = mid:Lerp(to, k)
		holder.CFrame = CFrame.new(a:Lerp(b, k))
		if k >= 1 then
			tr.Enabled = false
			head.Enabled = false
			return false
		end
		return true
	end)
end

-- data: caster, spell, origin, point, normal, warning, duration, crystals (foot points), seq
function CrystalShock.cast(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local spots: { Vector3 } = data.crystals or { point }
	local warning: number = data.warning or 0.45
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(point, mine)
	local _, spell = Common.element(data.spell)
	local radius: number = spell.Radius or 8

	-- the release at the palm
	local palm = (caster and Frost.palm(caster, data.spell)) or data.origin
	if palm then
		Kit.starFlash(palm, el.Secondary, 3, 2, { pop = false })
		Kit.sparks(palm, 10, { el = el, dir = (point - palm).Unit, spread = 25, budget = budget, size = 0.14 })
		local flight = math.min(warning * 0.55, 0.28)
		for i = 1, math.min(3, #spots) do
			seed(palm, spots[i] + normal * 0.3, flight * (0.85 + i * 0.07), el)
		end
	end
	Common.sound("ZapCharge", point)

	-- the warning on the ground: a rune at the area's edge, frost veins and crackle at every spot
	Kit.groundMark("rune", point, normal, radius * 2 + 1, { el = el, life = warning + 0.15 })
	for i, s in ipairs(spots) do
		task.delay(0.04 * (i - 1), function()
			Kit.groundMark("frost", s, normal, 3.2, { el = el, life = warning + (data.duration or 4) + 0.5 })
		end)
	end
	local stopAt = os.clock() + warning
	local nextCrackle = 0
	Kit.every(function(_dt, t)
		if os.clock() >= stopAt then
			return false
		end
		if t >= nextCrackle then
			nextCrackle = t + 0.07
			local s = spots[math.random(1, #spots)]
			local a = s + Frost.outDir(normal, math.random() * 6.28) * (0.3 + math.random() * 0.9) + normal * 0.1
			local b = s + Frost.outDir(normal, math.random() * 6.28) * (0.3 + math.random() * 0.9) + normal * 0.1
			Common.arc(a, b, ARC, 0.08, 0.05, nil, 3)
		end
		return true
	end)
	Common.sound("PillarWarn", point)
end

-- ===== the burst =====

-- every crystal's shape: a lean out of the cluster's middle, a size, a roll
local function crystalAt(spot: Vector3, center: Vector3, normal: Vector3, main: boolean)
	local away = spot - center
	away = Vector3.new(away.X, 0, away.Z)
	local lean = if away.Magnitude > 0.5 then away.Unit * 0.35 else Frost.outDir(normal, math.random() * 6.28) * 0.15
	local dir = (normal + lean + Shock.randomUnit() * 0.08).Unit
	local length = if main then 4.4 + math.random() * 0.6 else 3 + math.random() * 1.3
	return Frost.crystal("ShockCrystal", Mesh.along(spot - normal * 0.3, dir, math.random() * 6.28), length, 1)
end

-- the current inside the field: arcs crystal to crystal, up a crystal, down into the ground
local function hum(f: Field)
	local nextArc = 0
	local nextGlint = 0
	Kit.every(function(_dt, t)
		if not f.alive then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.16 + math.random() * 0.12
			local list = f.crystals
			if #list > 0 then
				local a = list[math.random(1, #list)]
				if a.part.Parent then
					local r = math.random()
					if r < 0.45 and #list > 1 then -- a leap to a neighbour
						local b = list[math.random(1, #list)]
						if b ~= a and b.part.Parent then
							local pa = a.part.Position:Lerp(a.tip(), 0.5 + math.random() * 0.4)
							local pb = b.part.Position:Lerp(b.tip(), 0.5 + math.random() * 0.4)
							if (pa - pb).Magnitude < 14 then
								Shock.bolt(pa, pb, 0.35, 0.12, false, ARC)
							end
						end
					elseif r < 0.75 then -- current running up inside it
						local tip = a.tip()
						local foot = a.part.Position - (tip - a.part.Position) * 0.6
						Common.arc(foot, tip, WHITE, 0.05, 0.08, nil, 4)
						Common.arc(foot, tip, ARC, 0.14, 0.07, nil, 4)
					else -- down into the ground
						local tip = a.tip()
						local g = a.part.Position + Frost.outDir(f.normal, math.random() * 6.28) * 2 - f.normal * 1.5
						Common.arc(tip, g, ARC, 0.1, 0.08, nil, 4)
					end
				end
			end
		end
		if t >= nextGlint then
			nextGlint = t + 0.35
			local c = f.crystals[math.random(1, math.max(#f.crystals, 1))]
			if c and c.part.Parent then
				Kit.starFlash(c.tip(), f.el.Secondary, 1.2, 2, { pop = false, streak = false })
			end
		end
		return true
	end)
end

-- data: caster, spell, point, crystals, victims
function CrystalShock.burst(data)
	local el = Common.element(data.spell)
	local _, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local spots: { Vector3 } = data.crystals or { point }
	local g = Kit.findGround(point, Vector3.yAxis, 8)
	local normal = if g then g.normal else Vector3.yAxis
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(point, mine)
	local duration: number = spell.Duration or 4
	local radius: number = spell.Radius or 8

	local old = caster and fields[caster]
	if old then
		old.alive = false
	end
	local f: Field = {
		crystals = {},
		spots = spots,
		alive = true,
		point = point,
		normal = normal,
		el = el,
		mine = mine,
	}
	if caster then
		fields[caster] = f
	end

	-- f0: white ground flash, a big gold star, the electric ring, the floor light
	Frost.groundFlash(point, normal, radius * 1.4)
	Kit.starFlash(point + normal * 2.5, el.Secondary, 13, 3)
	Shock.ring(point, normal, 1.5, radius + 3, 0.28, { color = el.Secondary })
	Kit.floorLight(point, el.Light, radius * 1.3, 2, 0.7, { budget = budget })
	Common.sound("ShardImpact", point)
	Common.sound("ZapStrike", point)
	Common.shake(0.35, 0.22, point, 45)

	-- f1-f3: the clusters punch up, two or three per frame
	local tips: { Vector3 } = {}
	for i, s in ipairs(spots) do
		Kit.afterFrames(1 + math.floor((i - 1) / 3), function()
			if not f.alive then
				return
			end
			local c = crystalAt(s, point, normal, i == 1)
			if c then
				Frost.grow(c)
				table.insert(f.crystals, c)
				table.insert(tips, c.tip())
				Frost.puff(s + normal * 0.6, 2, 1.1, budget)
				Kit.starFlash(c.tip(), WHITE, 2.4, 2, { pop = false, streak = false })
			end
		end)
	end
	-- f3: gold streak sparks off the tips, ice chips off the feet, a jolt of current through every crystal
	Kit.afterFrames(4, function()
		local calls = {}
		for i, tp in ipairs(tips) do
			calls[i] = function()
				Kit.sparks(tp, 6, { el = el, core = WHITE, color = el.Secondary, gravity = 30, budget = budget })
			end
		end
		Kit.spread(calls, 3)
		local _, att = Common.anchor(Mesh.up(point + normal * 0.6, normal), 2)
		Frost.chips(att, budget:take("particles", 22), {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(8, 18),
		})
		Shock.splash(point + normal * 1.5, 7, budget, 2)
		for _, c in ipairs(f.crystals) do
			local tip = c.tip()
			Common.arc(c.part.Position, tip, WHITE, 0.08, 0.1, nil, 4)
		end
	end)
	-- the leftovers: a dark Lichtenberg burn under the frost, mist hanging at the feet
	task.delay(0.05, function()
		Shock.burn(point, normal, radius * 1.4, el, { life = duration + 2 })
		Frost.frostSheet(point, normal, radius * 2.1, duration + 1.8, el)
	end)
	local _, mistAtt = Common.anchor(Mesh.up(point + normal * 0.4, normal), duration + 2)
	mistAtt.Parent.Size = Vector3.new(radius * 1.6, 0.5, radius * 1.6)
	local mist = Common.emitter(
		mistAtt.Parent,
		Frost.mist({
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.8),
			Lifetime = NumberRange.new(1, 1.6),
			Rate = math.max(budget:take("particles", 30) / duration, 1),
		})
	)

	-- bodies caught in the burst
	for _, victim in ipairs(data.victims or {}) do
		overlay(victim, el)
	end

	-- the stand: the field hums until the end
	task.delay(0.12, function()
		hum(f)
	end)

	-- the end: a last discharge to the ground, heat up, pop in order
	task.delay(math.max(duration - 0.25, 0.1), function()
		if not f.alive and fields[caster :: any] ~= f then
			return
		end
		for _, c in ipairs(f.crystals) do
			if c.part.Parent then
				local tip = c.tip()
				Shock.bolt(tip, c.part.Position - normal * 1.2, 0.3, 0.14, false, ARC)
			end
		end
		Common.sound("ZapStrike", point)
	end)
	task.delay(duration, function()
		f.alive = false
		if caster and fields[caster] == f then
			fields[caster] = nil
		end
		mist.Enabled = false
		local endBudget = Kit.budget.new(point, mine)
		Frost.popInOrder(f.crystals, 0.035, el, endBudget)
		Common.sound("WallBreak", point)
		task.delay(3, function()
			for _, c in ipairs(f.crystals) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
		end)
	end)
end

-- data: caster, spell, point, crystal (foot), victim, outcome
function CrystalShock.touch(data)
	local el = Common.element(data.spell)
	local victim: Model? = data.victim
	local foot: Vector3 = data.crystal or data.point
	local vRoot = victim and Targets.root(victim)
	if not vRoot then
		return
	end
	-- the bolt leaps from the crystal (its tip if we still have it) into the body
	local from = foot + Vector3.new(0, 2.5, 0)
	local f = data.caster and fields[data.caster]
	if f then
		local best, bd = nil, math.huge
		for _, c in ipairs(f.crystals) do
			local d = (c.part.Position - foot).Magnitude
			if c.part.Parent and d < bd then
				best, bd = c, d
			end
		end
		if best then
			from = best.part.Position:Lerp(best.tip(), 0.75)
		end
	end
	local to = vRoot.Position
	if data.outcome == "hit" then
		Shock.bolt(from, to, 0.5, 0.16, false, ARC)
		Shock.spark(to, 2.6, 2, ARC)
		Kit.sparks(to, 12, { el = el, core = WHITE, color = el.Secondary, budget = Kit.budget.new(to, false) })
		overlay(victim, el)
		Common.sound("ZapStrike", to)
	else -- shielded or deflected: a short fizzle at the crystal only
		Common.arc(from, from + Shock.randomUnit() * 1.5, ARC, 0.08, 0.08, nil, 3)
	end
end

return CrystalShock
