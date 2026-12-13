-- Geyser Rain look (Epic wave 2, Fire + Water + Rain: "falls on the aimed spot after a warning, made of Geyser";
-- Launch, Burn). Server: Forms/Rain.luau with option Seek (Forms/SeekRain.luau): "RainCast" (drops = {}) is the
-- warning, each geyser comes as SpellStep "strike" (some burst up right under a body inside the circle), then "fade".
-- Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe (Fx/GeyserKit.luau), its own
-- shape: not a cloud raining down (Steam Rain), the aimed ground itself boiling and geysers bursting up out of it one
-- after another, their boiling water raining back down over the circle.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserRain": both hands raised high in front, palms up) a ball of boiling water gathering over
--            the raised hands, steam curling off, the heat glowing orange in it.
--   release  (both arms fling it up, then sweep down at the circle) a star at the hands, a spout of water thrown
--            straight up into the sky.
--   warning  (Warning s, dodgeable) the whole circle starts to boil: wet dark ground, a foam ring marking its edge,
--            orange cracks glowing, bubbles, water spitting up higher and faster, thin hissing steam.
--   strikes  one after another a geyser bursts up out of the circle: a star, a spout of real water particles thrown
--            up and raining back down, a foam ring at its foot, the ground soaked; a geyser that hunts a body (the
--            new behaviour) bursts right under them with an extra white flash.
--   end      the boiling stops, a last thin steam lifts off the wet circle.
--   hit      scalding water and steam off the body; it flashes hot-water blue (once a second).
--
-- Interface: charge (Charge.luau OWN), cast (Fx/Rain.luau Own), strike / fade (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GeyserKit)

local GeyserRain = {}

-- the point over the raised hands
local function overHands(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.3)
	local l = FR.leftPalm(char, 0.3)
	if r and l then
		return (r + l) * 0.5 + Vector3.new(0, 0.9, 0)
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function GeyserRain.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return overHands(ch, data.spell)
		end,
		r1 = 1.4,
		leap = false,
		wet = 0,
	})
end

-- ===== the warning: the circle boils =====

local circles: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function GeyserRain.cast(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning or spell.Warning
	local total = warning + spell.Drops * (data.gap or spell.DropGap) + 0.6
	local gp, gn = FR.ground(point, 12)
	local budget = Kit.budget.new(gp, Kit.isMine(caster))
	local old = circles[caster]
	if old then
		old.boil.stop()
	end

	-- release: a spout of water thrown straight up from the hands
	local from = overHands(caster, data.spell)
	if from then
		Kit.starFlash(from, el.Core, 4, 2, { pop = false })
		local _, att = Common.anchor(GK.upFrame(from, Vector3.yAxis), 2.5)
		Common.burst(
			att,
			Kit.budget.count(14, budget.lod),
			GK.waterStreak(el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(4, 4),
				Speed = NumberRange.new(55, 70),
				Acceleration = Vector3.zero,
				Thick = 0.2,
				Lifetime = NumberRange.new(0.4, 0.55),
			})
		)
		Common.sound("SplashCast", from)
	end
	Common.sound("RainWarn", gp)

	-- the circle boils for the whole rain (the warning first, then under the strikes)
	local boil = GK.boil(gp, gn, el, r, total, budget)
	local light = Kit.floorLight(gp, el.Light, r * 1.6, 1.6, 0.6, { grow = warning, budget = budget })
	circles[caster] = { boil = boil, light = light, ground = gp }
	task.delay(total + 1.5, function() -- safety: the fade never came
		local c = circles[caster]
		if c and c.boil == boil then
			GeyserRain.fade({ caster = caster, spell = data.spell })
		end
	end)
end

-- ===== a geyser bursting up =====

function GeyserRain.strike(data)
	local el = Common.element(data.spell)
	local gp, gn = FR.ground(data.point, 10)
	local radius: number = data.radius or 3.5
	local mine = Kit.isMine(data.caster, nil)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(gp, mine)
	if data.seeking then -- it hunted a body: an extra white flash right under them
		Kit.starFlash(gp + gn * 2, el.Core, 7, 3)
	end
	GK.spout(gp, gn, el, 14, budget, { width = 2.6, steam = data.index == 1 or data.last })
	Water.foamRing(gp, gn, 0.8, radius * 1.1, 0.45, el, 0.15)
	Water.wetGround(gp, gn, radius * 1.6, 3, el)
	Kit.floorLight(gp, el.Light, 10, 1.6, 0.4, { budget = budget })
	Common.sound("PillarRise", gp)
	if data.index == 1 or data.last then
		Common.sound("SplashCast", gp)
	end
	Common.shake(if mine then 0.3 else 0.12, 0.2, gp, 40)
	-- (struck bodies are drawn by BodyHit -> GeyserRain.hit)
end

-- ===== the end =====

function GeyserRain.fade(data)
	local c = circles[data.caster]
	if not c then
		return
	end
	circles[data.caster] = nil
	c.boil.stop()
	Kit.popLight(c.light, true)
	local el = Common.element(data.spell)
	Kit.flipBurst(
		c.ground + Vector3.new(0, 1, 0),
		"SmokeRoll",
		4,
		GK.steam(el, {
			Shape = Enum.ParticleEmitterShape.Sphere,
			Speed = NumberRange.new(3, 6),
			SpreadAngle = Vector2.new(180, 10),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Lifetime = NumberRange.new(1, 1.4),
		})
	)
end

-- ===== a struck body =====

function GeyserRain.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserRain
