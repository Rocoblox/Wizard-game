-- Glacier Rain look (Epic wave 3, Frost + Earth + Rain: "falls on the aimed spot after a warning, made of Glacier";
-- Launch, Slow). Server: Forms/Rain.luau with option Seek (Forms/SeekRain.luau): "RainCast" (drops = {}) is the
-- warning, each icicle comes as SpellStep "strike" (some hunt the body nearest their spot inside the circle), then
-- "fade". Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's palette and pieces
-- (Fx/GlacierKit.luau), its own shape: the only one of the family that comes from the SKY. Giant icicles of glacier
-- ice crash down out of a freezing haze, drive into the ground, and the ground answers each with a ring of spikes.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierRain": both hands raised high in front, palms up) a chunk of glacier ice forms over the
--            raised hands, cold motes drawn in, mist sinking off it, stones circling it.
--   release  (both arms flung up, then swept down at the circle) a star at the hands, ice chips and speed streaks
--            shot straight up into the sky.
--   warning  (Warning s, dodgeable) a thin freezing haze gathers high over the circle (see-through, never a white
--            mass), snow glitter drifts down out of it, a frost rune marks the circle's edge and frost spreads over
--            the ground under it, a cold light grows.
--   strikes  one after another a giant icicle (~8 studs) plunges tip first out of the haze in a tenth of a second
--            and drives into the ground: a white ground flash, a star, and a ring of glacier spikes bursts up round
--            it, rock and dirt thrown up, dust; an icicle that hunts a body (the new behaviour) lands right on them
--            with an extra bright star. Each stands ~0.9 s, then heats and bursts.
--   end      the haze thins away, the frost fades.
--   hit      ice chips and frost burst off the body; it flashes glacier blue (once a second).
--
-- Interface: charge (Charge.luau OWN), cast (Fx/Rain.luau Own), strike / fade (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GlacierKit)

local GlacierRain = {}

local SKY = 24 -- studs over the ground the haze hangs and the icicles drop from
local ICICLE = 8 -- studs, each icicle
local DROP = 0.1 -- seconds an icicle takes to come down
local HOLD = 0.9 -- seconds each landing stands

-- ===== charge =====

function GlacierRain.charge(data, windUp: number)
	return GK.heldCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return GK.overHands(ch, data.spell)
		end,
		size = 1.6,
		from = 0.3,
		stones = 3,
	})
end

-- ===== the warning: a freezing haze over the circle =====

local circles: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function GlacierRain.cast(data)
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
		old.stop()
	end

	-- release: ice chips and streaks shot up from the hands
	local from = GK.overHands(caster, data.spell)
	if from then
		Kit.starFlash(from, el.Core, 4, 2, { pop = false })
		local _, att = Common.anchor(Mesh.up(from, Vector3.yAxis), 2)
		Frost.chips(att, Kit.budget.count(14, budget.lod), {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(8, 8),
			Speed = NumberRange.new(40, 55),
			Acceleration = Vector3.zero,
			Lifetime = NumberRange.new(0.4, 0.55),
		})
		Frost.streaks(from, 5, { dir = Vector3.yAxis, spread = 8, budget = budget })
		Common.sound("ShardCast", from)
	end
	Common.sound("RainWarn", gp)

	-- the ground: a frost rune at the edge for the warning, frost spreading under the whole rain
	Kit.groundMark("rune", gp, gn, r * 2 + 1, { el = el, life = warning + 0.2 })
	Kit.groundMark("frost", gp, gn, r * 2, { el = el, life = total + 1.2, budget = budget })
	local light = Kit.floorLight(gp, el.Light, r * 1.6, 1.5, 0.6, { grow = warning, budget = budget })

	-- the haze: a thin freezing mist high over the circle (see-through), snow glitter drifting down out of it
	local sky = Common.part({
		Size = Vector3.new(r * 1.8, 3, r * 1.8),
		CFrame = CFrame.new(gp + Vector3.new(0, SKY, 0)),
		Transparency = 1,
	})
	Common.cleanup(sky, total + 3)
	local haze = Common.emitter(
		sky,
		Frost.mist({
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 4 }, { 1, 7 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 0.8, 0.8 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.zero,
			Lifetime = NumberRange.new(1.6, 2.2),
			Rate = math.max(budget:take("particles", 30) / total, 4),
		})
	)
	local snow = Common.emitter(
		sky,
		Frost.glitterProps({
			Rate = 24 * math.max(budget.lod, 0.4),
			EmissionDirection = Enum.NormalId.Bottom,
			Speed = NumberRange.new(6, 10),
			SpreadAngle = Vector2.new(10, 10),
			Acceleration = Vector3.new(0, -4, 0),
			Lifetime = NumberRange.new(2, 2.6),
			Size = Common.nseq({ { 0, 0 }, { 0.2, 0.3 }, { 1, 0.15 } }),
		})
	)
	local function stop()
		haze.Enabled = false
		snow.Enabled = false
		Kit.popLight(light, true)
	end
	circles[caster] = { stop = stop, ground = gp }
	task.delay(total + 1.5, function() -- safety: the fade never came
		local c = circles[caster]
		if c and c.stop == stop then
			GlacierRain.fade({ caster = caster, spell = data.spell })
		end
	end)
end

-- ===== an icicle crashing down =====

function GlacierRain.strike(data)
	local el = Common.element(data.spell)
	local gp, gn = FR.ground(data.point, 10)
	local radius: number = data.radius or 3.5
	local mine = Kit.isMine(data.caster, nil)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(gp, mine)

	-- the icicle: tip first (its Y axis points down), from the haze into the ground
	local down = -gn
	local tilt = Frost.outDir(gn, math.random() * 6.28) * 0.1
	local fall = (down + tilt).Unit
	local top0 = gp - fall * (SKY + ICICLE)
	local top1 = gp - fall * (ICICLE - 1.6) -- the last 1.6 studs drive into the ground
	local icicle = GK.spike("CrystalSpireB", Mesh.along(top0, fall, math.random() * 6), ICICLE, 1.2)
	local made = {}
	if icicle then
		table.insert(made, icicle)
		local streak = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(top0, gp) })
		Frost.trail(streak, 1.2, 0.12, 0.3)
		Common.cleanup(streak, 0.6)
		Kit.every(function(_dt, t)
			if not icicle.part.Parent then
				return false
			end
			local k = math.min(t / DROP, 1)
			local top = top0:Lerp(top1, k * k)
			icicle.setBase(Mesh.along(top, fall, 0))
			streak.CFrame = CFrame.lookAt(top + fall * ICICLE, top + fall * (ICICLE + 1))
			return k < 1
		end)
	end

	-- the landing
	task.delay(DROP, function()
		Frost.groundFlash(gp, gn, radius * 1.4)
		Kit.starFlash(gp + gn * 2, el.Core, if data.seeking then 8 else 5, 2)
		if data.seeking then -- it hunted a body: an extra white flash right on them
			Kit.starFlash(gp + gn * 4, GK.WHITE, 6, 3, { pop = false })
		end
		Frost.shatter(gp + gn * 0.8, gn, if budget.lod >= 0.5 then 3 else 2, 0.6, 18)
		-- a ring of glacier spikes bursting up round it
		local n = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 3
		local a0 = math.random() * math.pi * 2
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2
			local out = Frost.outDir(gn, a)
			local g, sn = Frost.groundUnder(gp + out * radius * 0.65 + gn * 4, nil, 10)
			local e = math.rad(55 + math.random() * 15)
			local c = GK.spike(
				if i % 2 == 0 then "CrystalShardC" else "CrystalSpireB",
				Mesh.along(g - sn * 0.5, (out * math.cos(e) + sn * math.sin(e)).Unit, math.random() * 6.28),
				2.8 + math.random() * 1.4,
				if i % 2 == 0 then 1.3 else 0.95
			)
			if c then
				table.insert(made, c)
			end
		end
		GK.foot(gp, gn, 1.4, el, budget)
		Kit.floorLight(gp, el.Light, 10, 1.6, 0.4, { budget = budget })
		Common.sound("ShardImpact", gp)
		if data.index == 1 or data.last then
			Common.sound("PillarRise", gp)
		end
		Common.shake(if mine then 0.3 else 0.12, 0.2, gp, 40)
		GK.release(made, HOLD, el, gp, mine)
		-- (struck bodies are drawn by BodyHit -> GlacierRain.hit)
	end)
end

-- ===== the end =====

function GlacierRain.fade(data)
	local c = circles[data.caster]
	if not c then
		return
	end
	circles[data.caster] = nil
	c.stop()
	Frost.puff(c.ground + Vector3.new(0, 1, 0), 3, 2.5, nil, {
		Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0.8 }, { 1, 1 } }),
	})
end

-- ===== a struck body =====

function GlacierRain.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierRain
