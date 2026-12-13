-- Chain Shock Slam look (Epic wave 4, Lightning + Slam + Water: "ground pound around you, made of Chain Shock"; Shock,
-- chains). Server: Forms/Slam.luau with option Conduct (Forms/Conduct.luau, Shape "loop": a moment after the blow the
-- current runs out of the caster's feet, round every body inside the circle, nearest first, and back into him, Laps
-- times). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Chain Shock's palette and pieces
-- (Fx/ChainShockKit.luau), its own shape: the floor round the caster floods with charged water and the current
-- races out through it; then a closed circuit of lightning loops through everyone near him.
--
-- In plain words, phase by phase:
--   charge   (pose "ChainShockSlam": a hop, both open palms raised high) water wells up out of the floor round the
--            feet, a wet sheen spreading, droplets leaping, arcs skittering over it faster and faster.
--   impact   both palms hit the floor: a star at the feet, a short world dim (0.12 s, world only), a sheet of water
--            bursting out (a crown at the feet, splashes in a ring, a foam ring racing to the edge) with a jagged
--            electric ring racing over it, forks of lightning running out along the floor, a puddle and a wet burn.
--   loop     (the new behaviour) a spark at the caster's feet; the current leaps out of them to the nearest body,
--            on body to body (water bursting off each), and the last arc leaps back down into the caster's feet:
--            a closed loop. Then the loop runs again (lap 2), a little brighter.
--   hit      the body flashes aqua (once a second at most), current crawls over it, droplets.
--
-- Interface: charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the same
-- handle), impact(data) (Fx/Slam.luau Own), loop / arc (SpellStep from Forms/Conduct), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)
local CK = require(script.Parent.ChainShockKit)

local ChainShockSlam = {}

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge =====

function ChainShockSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local feet = CK.ground(root.Position, 8)
	local a0 = math.random() * math.pi * 2
	local inner = CK.groundCharge(data, wu, {
		points = function()
			local pts = {}
			for i = 1, 6 do
				local a = a0 + i / 6 * math.pi * 2
				table.insert(pts, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * (1.8 + (i % 2) * 1.2))
			end
			return pts
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		lightRange = 12,
		sheen = 7,
	})
	local handle = { t0 = os.clock() }
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		if inner then
			inner.stop(cancelled)
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact =====

function ChainShockSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a star at the feet, a short dim, the water bursting out with the current racing over it
	Kit.starFlash(center + n * 0.8, CK.WHITE, 3.5, 2, { pop = false })
	Kit.starFlash(center + n * 1, el.Primary, 6.5, 3)
	Kit.stage({ from = center, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 1.1, 2, 0.6, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("SplashCast", center)
	Common.sound("ZapStrike", center)
	Common.shake(0.45, 0.3, center, 50)
	Water.crown(center, n, 4.5, el, { time = 0.45 })
	CK.ringOut(center, n, 1.5, r, 0.32, el)
	task.delay(0.06, function()
		Water.foamRing(center, n, 2, r * 0.75, 0.5, el, 0.3)
	end)
	-- splashes thrown up in a ring as the sheet runs out
	local splashes = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 3
	local a0 = math.random() * math.pi * 2
	for i = 1, splashes do
		local a = a0 + i / splashes * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		task.delay(0.03 + 0.03 * (i % 3), function()
			local p = center + out * r * (0.45 + math.random() * 0.15)
			Water.splash(p + n * 0.8, 1, el, { Size = Common.nseq({ { 0, 2.4 }, { 1, 3.4 } }) }, budget)
		end)
	end
	-- forks of lightning racing out along the wet floor
	local forks = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 2
	for i = 1, forks do
		local a = a0 + (i + 0.5) / forks * math.pi * 2 + (math.random() - 0.5) * 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		task.delay(0.02 * i, function()
			Shock.fork(
				center + n * 0.2,
				center + out * r * (0.7 + math.random() * 0.25) + n * 0.2,
				0.22,
				CK.ARC,
				0,
				0.14,
				true
			)
		end)
	end
	-- the leftovers: a puddle over a wet Lichtenberg burn
	task.delay(0.04, function()
		Water.puddle(center, n, r * 0.55, el, 3.5)
		Shock.burn(center, n, r * 0.6, el, { life = 3.5 })
	end)
	Kit.afterFrames(2, function()
		Water.drops(center + n, 18, el, { Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(70, 70) }, budget)
		Shock.splash(center + n * 1.2, 6, budget, 2)
	end)
end

-- ===== the loop (SpellStep) =====

-- a lap starts: a spark at the caster's feet, arcs up his legs (the current leaving him)
function ChainShockSlam.loop(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local at = if root then root.Position else data.center
	local feet, n = CK.ground(at, 8)
	local lap: number = data.lap or 1
	Shock.spark(feet + n * 0.6, 1.4 + 0.3 * lap, 2, el.Primary)
	Kit.starFlash(feet + n * 0.5, el.Primary, 3 + lap, 2, { pop = false })
	for _ = 1, 3 do
		CK.spark(feet + n * 0.2 + CK.randomUnit() * 0.8, at + CK.randomUnit() * 1.2, 0.07, 4)
	end
	Water.foamRing(feet, n, 0.8, 3.5, 0.35, el, 0.25)
end

-- one link of the loop: out of the caster's feet, body to body, and (kind "close") back into his feet
function ChainShockSlam.arc(data)
	local el = Common.element(data.spell)
	local lap: number = data.lap or 1
	local first = data.fromBody == data.caster
	local close = data.kind == "close"
	local a, b, budget = CK.arc(data, {
		width = 0.6 + 0.1 * lap,
		time = 0.22,
		fromFeet = first,
		toFeet = close,
		splash = 0.8,
	})
	if not a or not b or not budget then
		return
	end
	if close then -- the loop closes: the current sinks back into the caster's feet
		local g, n = CK.ground(b, 4)
		Shock.spark(g + n * 0.5, 1.6, 2, el.Primary)
		CK.ringOut(g, n, 0.5, 3, 0.22, el)
		Water.splash(g + n * 0.6, 1, el, nil, budget)
	elseif first then
		Water.splash(a + Vector3.new(0, 0.4, 0), 1, el, { Size = NumberSequence.new(2) }, budget)
	end
end

-- ===== a struck body =====

function ChainShockSlam.hit(point: Vector3, el, data)
	CK.hit(point, el, data)
end

return ChainShockSlam
