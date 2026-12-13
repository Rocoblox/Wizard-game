-- Chain Shock Bolt look (Epic wave 4, Bolt + Lightning + Water: "fast, dodgeable projectile, made of Chain Shock";
-- Shock, chains). Server: Forms/Bolt.luau with option Conduct (Forms/Conduct.luau, Shape "grow": from what it
-- strikes, lightning jumps body to body and every jump reaches farther and hits harder). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Chain Shock's palette and pieces (Fx/ChainShockKit.luau, the Rare's
-- link), its own shape: a fast knot of churning charged water with current crawling over it, and a chain that
-- SWELLS: a thin spark at the first jump, a thick, loud bolt at the last.
--
-- In plain words, phase by phase:
--   charge   (pose "ChainShockBolt": the right palm held up and back by the ear, the left arm out for aim) the
--            Rare's ball of charged water on the palm: droplets drawn in, current up the arm, snapping off the fingers.
--   release  (the right arm whipped forward, open-handed) an aqua star and an electric starburst at the palm, a cone
--            of spray, a crack.
--   flight   a churning knot of water with a white foam heart, an aqua glow, droplets raining off it, a white-aqua
--            streak behind it; current crawls over it and snaps off it every few frames.
--   impact   a star, an electric splash, a crown of water, a thin electric ring; on the ground a puddle and a wet
--            Lichtenberg burn; on a body the water bursts off it.
--   chain    (the new behaviour, the server's Conduct "grow") the lightning leaps on to the next body, then the next,
--            and each jump is BIGGER: a thicker, longer-lasting channel, a bigger star, more water thrown off the
--            body, a wider electric ring at their feet and a stronger shake, so you can see it swelling.
--   hit      the body flashes aqua (once a second at most), current crawls over it, droplets.
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), arc
-- (SpellStep from Forms/Conduct), hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)
local CK = require(script.Parent.ChainShockKit)

local ChainShockBolt = {}

local SIZE = 1.5 -- the flying knot (studs): big enough to read from the showcase camera

-- ===== charge =====

function ChainShockBolt.charge(data, windUp: number)
	return CK.palmCharge(data, windUp)
end

-- ===== release =====

function ChainShockBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 3.5, 2)
	Shock.spark(origin, 1.6, 2, el.Primary)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Water.drops(att, Kit.budget.count(10, budget.lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(14, 26),
	}, budget)
	CK.spark(origin, origin + dir * 2.5 + CK.randomUnit() * 0.6, 0.07, 4)
	Common.sound("BoltCast", origin)
	Common.sound("ZapStrike", origin)
end

-- ===== flight =====

function ChainShockBolt.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	return CK.ball(origin, dir, el, SIZE, budget)
end

function ChainShockBolt.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.spin = (entry.spin or 0) + dt * 12
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, entry.spin)
	CK.crackle(entry, pos, dir, SIZE)
end

function ChainShockBolt.stop(entry, _data)
	CK.stopBall(entry)
end

-- ===== impact =====

function ChainShockBolt.late(_entry, _data) end

function ChainShockBolt.impact(data, el, _entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then -- out of range: the knot breaks into spray
		Water.drops(point, 10, el, { SpreadAngle = Vector2.new(180, 180) }, budget)
		Shock.spark(point, 1.2, 2, el.Primary)
		return
	end
	Kit.starFlash(point + normal * 0.5, el.Primary, 4.5, 2)
	Shock.spark(point + normal * 0.4, 2, 2, el.Primary)
	task.delay(0.03, function()
		Shock.splash(point + normal * 0.8, 3.5, budget)
	end)
	Water.splash(point + normal * 0.7, 2, el, { Size = Common.nseq({ { 0, 2.6 }, { 1, 3.8 } }) }, budget)
	Kit.floorLight(point, el.Light, 12, 1.6, 0.4, { budget = budget })
	if data.victim then
		CK.wetBody(data.victim, el, budget, 1)
	else
		Water.crown(point, normal, 2.6, el, { time = 0.4 })
		Water.puddle(point, normal, 3.5, el, 2.5)
		Shock.burn(point, normal, 3, el, { life = 2.5 })
		CK.ringOut(point, normal, 0.4, 4, 0.25, el)
	end
	Common.sound("BoltImpact", point)
	Common.shake(0.15, 0.15, point, 30)
end

-- ===== the growing chain (SpellStep "arc", kind "grow") =====

function ChainShockBolt.arc(data)
	local s: number = data.scale or 1 -- Grow^(n-1): 1, 1.4, 1.96...
	local el = Common.element(data.spell)
	local a, b, budget = CK.arc(data, {
		width = math.clamp(0.5 * s, 0.4, 1.3),
		time = 0.2 + 0.07 * s,
		splash = math.clamp(0.7 + 0.25 * s, 0.7, 1.4),
	})
	if not a or not b or not budget then
		return
	end
	-- the bigger the jump, the bigger the moment where it lands
	Kit.starFlash(b, el.Primary, 2.5 + 1.5 * s, 2, { pop = false })
	Kit.floorLight(b, el.Light, 8 + 4 * s, 1 + 0.4 * s, 0.35, { budget = budget })
	local g, n = CK.ground(b, 6)
	CK.ringOut(g, n, 0.5, 2.5 + 2 * s, 0.22 + 0.04 * s, el)
	if s >= 1.3 then
		Shock.spark(b, 1.4 * s, 2, el.Primary) -- a starburst on the bigger ones
		-- a second fork beside the channel: the bigger jumps branch
		local mid = a:Lerp(b, 0.4 + math.random() * 0.3)
		Shock.fork(mid, mid + CK.randomUnit() * (1.5 + s), 0.3 * s, el.Primary, 0.2, 0.14)
	end
	Common.shake(0.08 + 0.06 * s, 0.15, b, 30 + 10 * s)
end

-- ===== a struck body =====

function ChainShockBolt.hit(point: Vector3, el, data)
	CK.hit(point, el, data)
end

return ChainShockBolt
