-- Zap look (Lightning alone, Source "RightHand", pose "Zap": the open hand raised to the sky, then chopped down at
-- the target). Phase C rebuild (2026-12-10) to the reel bar (Docs/VfxReference/fighter_breakdown.md section 3,
-- "single punch hit": slash, flash, crackle, sparks, tether).
--
--   charge   current is born in the raised palm (Shock.palm): a 2-frame spark, a white-hot point in a blue-white
--            halo, sparks sucked in, arcs crawling up the forearm and snapping off the fingers, a gold glint at
--            the end. A modest light only.
--   release  frame one: a gold star at the palm and a thin gold crescent along the chop; the bolt cracks from
--            palm to target at full length at once - a white-hot jagged chain inside a blue-white copy - and
--            re-strikes twice with a new shape, thinner each time; forks split off it.
--   hit      a 3-frame star and a 3D electric starburst, then (35 ms) the electric splash, (60 ms) gold streak
--            sparks with gravity, a thin jagged shock ring, a short floor light, a dark puff. A struck body flashes
--            storm-yellow with current crawling over it and the channel stays on it for 0.4 s. On
--            the ground: a Lichtenberg burn that glows, cools gold -> ember and stays dark, a few stones kicked up.
--
-- Called by Fx/init.luau (ZapCharge -> Zap.charge(data) without windUp: nothing, the palm is drawn by
-- Charge.luau's OWN table: Zap.charge(data, windUp) -> handle), ZapStrike -> Zap.strike, BodyHit -> Zap.hitBody.

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local Zap = {}

-- Zap-Form spells with their own look (Phase E Rares): spell id -> module in Fx with strike(data). Freeze (Frost +
-- Water) is drawn by Fx/FreezeBlock.luau (Fx/Freeze.luau is the Freeze status look).
local ZapOwn: { [string]: string } = {
	Freeze = "FreezeBlock",
}

-- The palm charge. Charge.luau calls this with windUp (returns the handle); the old "ZapCharge" message calls it
-- without, and then nothing is drawn (the charge is already there).
function Zap.charge(data, windUp: number?)
	if not windUp then
		return nil
	end
	return Shock.palm(data.caster, data.spell, windUp, { scale = 1 })
end

function Zap.strike(data)
	local own = ZapOwn[data.spell]
	if own then
		require(script.Parent[own]).strike(data)
		return
	end
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local from: Vector3 = data.from
	local tip = caster and Common.castPoint(caster, data.spell)
	if tip then
		from = tip
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local victim: Model? = data.victim
	local mine = Kit.isMine(caster, victim)
	local budget = Kit.budget.new(point, mine)
	local dir = point - from
	local dist = dir.Magnitude
	local aim = if dist > 1e-3 then dir.Unit else Vector3.zAxis

	-- 1. the release at the palm: a gold star and a thin crescent along the chop (slash 35 ms before the flash)
	Kit.starFlash(from, el.Primary, 3.5, 2, { pop = false })
	local side = aim:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	-- the crescent stands upright in the plane of the chop (face normal = sideways), bulging toward the target
	Kit.slash(CFrame.fromMatrix(from + aim * 1.2, aim:Cross(side), side, -aim), {
		el = el,
		size = 4,
		time = 0.14,
		hold = 0.2,
		sweep = 0.6,
	})

	-- 2. the bolt: full length on frame one, then it STAYS for 0.4 s: re-striking down new paths inside a bright
	--    glow sheath that follows the palm and the body, then an afterglow (playtest: a 1-2 frame bolt read as nothing)
	local pts = Shock.channel(from, point, {
		width = 0.75,
		time = 0.4,
		sheath = 1.3,
		afterglow = 0.3,
		seg = 6,
		jit = 0.14,
		ends = function()
			local p = (caster and Common.castPoint(caster, data.spell)) or from
			local torso = victim and Shock.torsoOf(victim)
			return p, if torso then torso.Position else point
		end,
	})
	if #pts >= 3 then -- forks splitting off the first stroke
		for _ = 1, 3 do
			local at = pts[math.random(2, #pts - 1)]
			local out = (aim * 0.5 + Shock.randomUnit()).Unit
			Shock.fork(at, at + out * (2 + math.random() * 3), 0.25, Color3.new(1, 1, 1), 0.1, 0.18)
		end
	end

	-- 3. the hit: peak in 1-2 frames
	local hitAt = point + normal * 0.3
	Kit.starFlash(hitAt, el.Primary, 7, 3)
	Shock.spark(hitAt, 3.2, 2)
	Kit.floorLight(point, el.Light, 10, 1.6, 0.3, { budget = budget })
	Shock.ring(point + normal * 0.1, normal, 0.6, 5, 0.24, { dark = el.Dark })
	task.delay(0.035, function()
		Shock.splash(hitAt, 4.5, budget)
	end)
	task.delay(0.06, function()
		Kit.sparks(hitAt, 30, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 35, 75 },
			life = { 0.15, 0.4 },
			gravity = 60,
			drag = 5,
			budget = budget,
		})
	end)
	task.delay(0.08, function() -- the dark neighbour: a puff of storm-dark smoke
		if budget.lod >= 0.5 then
			Kit.flipBurst(hitAt, "SmokeRoll", 3, {
				Color = ColorSequence.new(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3.2 } }),
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 3, 0),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			}, { budget = budget })
		end
	end)

	-- 4. a struck body: storm-yellow overlay, current crawling over it, a thin tether flickering back to the palm
	if victim then
		Shock.hit(victim, el, { time = 0.4 })
	elseif normal.Y > 0.6 then
		-- 5. the ground: a burn and a few stones kicked up
		Shock.burn(point, normal, 5, el, { cool = 1.6, cracks = true, life = 4.5 })
		local look = Ground.find(point, normal, 3)
		if look then
			Mesh.throwRocks(look.position, look.normal, 1.5, look, math.max(2, math.floor(4 * budget.lod)), 0.7)
		end
	end

	Common.sound("ZapStrike", point)
	Common.shake(0.35, 0.18, point, 40)
end

-- BodyHit: the strike already drew the body's overlay and crawl (Zap.strike); nothing more here.
function Zap.hitBody(_point: Vector3, _el) end

return Zap
