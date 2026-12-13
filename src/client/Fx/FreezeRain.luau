-- Freeze Rain look (Epic wave 3, Frost + Water + Rain: "falls on the aimed spot after a warning, made of Freeze";
-- Freeze). Server: Forms/Rain.luau with option Seek (Forms/SeekRain.luau): "RainCast" (drops = {}) is the warning,
-- each icicle comes as SpellStep "strike" (some drop right onto a body inside the circle), then "fade". Epic waves
-- brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's palette and recipe (Fx/FreezeKit.luau), its own shape: a
-- thin freezing cloud over the circle (see-through, never a white mass) spearing icicles down one after another.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeRain": both hands raised high, palms up) a ball of water over the raised hands, frost
--            needles crystallising round it.
--   release  (flung up) a star at the hands and a jet of freezing spray thrown straight up.
--   warning  (Warning s, dodgeable) a thin cold cloud gathers over the circle (see-through frost mist, sleet glitter
--            drifting down out of it), a pale ring of frost marks the edge, frost creeps over the ground inside.
--   strikes  one after another an icicle spears down out of the cloud (a tenth of a second, a bright streak behind
--            it) and smashes into the ground: a star, a freezing splash, a short crystal cluster where it struck,
--            frost; an icicle that hunts a body (the new behaviour) has an extra white flash and a ring.
--   end      the cloud thins away; the last crystals crack and pop.
--   hit      freezing spray off the body; it flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--
-- Interface: charge (Charge.luau OWN), cast (Fx/Rain.luau Own), strike / fade (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FreezeKit)

local FreezeRain = {}

local CLOUD = 15 -- studs over the ground, the cloud

local function overHands(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.3)
	local l = FR.leftPalm(char, 0.3)
	if r and l then
		return (r + l) * 0.5 + Vector3.new(0, 0.9, 0)
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function FreezeRain.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return overHands(ch, data.spell)
		end,
		r1 = 1.4,
	})
end

-- ===== the warning: the freezing cloud =====

local circles: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function FreezeRain.cast(data)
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
		FreezeRain.fade({ caster = caster, spell = data.spell })
	end

	-- release: a jet of freezing spray thrown straight up from the hands
	local from = overHands(caster, data.spell)
	if from then
		Kit.starFlash(from, el.Core, 4, 2, { pop = false })
		local _, att = Common.anchor(Mesh.up(from, Vector3.yAxis, 0), 2.5)
		Common.burst(
			att,
			Kit.budget.count(14, budget.lod),
			FK.iceStreak(el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(5, 5),
				Speed = NumberRange.new(55, 70),
				Drag = 0,
				Lifetime = NumberRange.new(0.35, 0.5),
			})
		)
		Common.sound("SplashCast", from)
	end
	Common.sound("RainWarn", gp)

	-- the cloud: a flat slab over the circle, see-through frost mist, sleet glitter drifting down
	local cloud = Common.part({
		Size = Vector3.new(r * 1.9, 1.5, r * 1.9),
		CFrame = CFrame.new(gp + Vector3.new(0, CLOUD, 0)),
		Transparency = 1,
	})
	Common.cleanup(cloud, total + 3)
	local mist = Common.emitter(
		cloud,
		FK.coldMist(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 10 * math.max(budget.lod, 0.5),
			Orientation = Enum.ParticleOrientation.FacingCamera,
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 5 }, { 1, 8 } }),
			Color = Common.seq(el.Secondary, el.Light),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.68 }, { 0.7, 0.72 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1.6, 2.2),
			RotSpeed = NumberRange.new(-15, 15),
		})
	)
	local sleet = Common.emitter(cloud, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2 }, { 1, 2 } }),
		Color = Common.seq(FK.WHITE, el.Secondary),
		LightEmission = 0.8,
		Rate = 30 * budget.lod,
		EmissionDirection = Enum.NormalId.Bottom,
		Speed = NumberRange.new(30, 40),
		SpreadAngle = Vector2.new(5, 5),
		Size = NumberSequence.new(0.08),
		Lifetime = NumberRange.new(0.35, 0.45),
	})
	budget:take("emitters", 2)
	local light = Kit.floorLight(gp, el.Light, r * 1.5, 1.4, 0.6, { grow = warning, budget = budget })
	-- the ground: a pale frost ring marking the edge, frost creeping over the inside
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.55 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(gp + gn * 0.08, gn)
		Common.cleanup(ring, total + 1)
	end
	for i = 1, 4 do
		task.delay((i - 1) / 4 * warning, function()
			local a = math.random() * math.pi * 2
			local p = gp + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.5 * math.random()
			Kit.groundMark("frost", p, gn, r * 0.9, { el = el, life = total + 0.5, budget = budget })
		end)
	end
	circles[caster] = { cloud = cloud, mist = mist, sleet = sleet, light = light, ring = ring, crystals = {} }
	task.delay(total + 1.5, function() -- safety: the fade never came
		local c = circles[caster]
		if c and c.cloud == cloud then
			FreezeRain.fade({ caster = caster, spell = data.spell })
		end
	end)
end

-- ===== an icicle spearing down =====

function FreezeRain.strike(data)
	local el = Common.element(data.spell)
	local gp, gn = FR.ground(data.point, 10)
	local mine = Kit.isMine(data.caster, nil)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(gp, mine)
	local c = circles[data.caster]
	-- the icicle: an IceLance falling from the cloud in a tenth of a second, a bright streak behind it
	local top = gp + Vector3.new((math.random() - 0.5) * 2, CLOUD - 1, (math.random() - 0.5) * 2)
	local spear = Mesh.clone("IceLance", { Material = Enum.Material.Ice, Color = FK.ICE, Reflectance = 0.2 })
	local fall = 0.1
	if spear then
		local s = spear.Size
		spear.Size = s * (3.2 / s.Y)
		local down = (gp - top).Unit
		spear.CFrame = Mesh.along(top, -down, 0)
		local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(top, gp) })
		Frost.trail(holder, 0.5, 0.12, 0.1)
		local t0 = os.clock()
		Kit.every(function()
			local k = math.clamp((os.clock() - t0) / fall, 0, 1)
			local p = top:Lerp(gp + gn * 1.2, k)
			spear.CFrame = Mesh.along(p, -down, 0)
			holder.CFrame = CFrame.lookAt(p, gp)
			if k >= 1 then
				spear:Destroy()
				Common.cleanup(holder, 0.2)
				return false
			end
			return true
		end)
	end
	task.delay(fall, function()
		if data.seeking then -- it hunted a body: an extra white flash and a ring
			Kit.starFlash(gp + gn * 2, el.Core, 6, 3)
			Mesh.play("RingThin", {
				cf = Mesh.up(gp + gn * 0.15, gn),
				scale = Vector3.new(0.6, 0.6, 0.6),
				grow = Vector3.new(3.5, 0.3, 3.5),
				time = 0.25,
				hold = 0,
				color = FK.FROST,
				alpha = { 0.2, 1 },
			})
		else
			Kit.starFlash(gp + gn * 1.2, el.Core, 4, 2, { pop = false })
		end
		Water.splash(gp + gn * 0.8, 2, el, { Size = Common.nseq({ { 0, 1.6 }, { 1, 3 } }) }, budget)
		local _, att = Common.anchor(Mesh.up(gp + gn * 0.4, gn, 0), 1.5)
		Frost.chips(att, budget:take("particles", 12), {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
		})
		-- a short crystal cluster where it struck (pops at the end)
		for i = 1, (if budget.lod >= 0.5 then 3 else 1) do
			local out = Frost.outDir(gn, i / 3 * math.pi * 2 + math.random())
			local cr = Frost.crystal(
				if i == 1 then "CrystalSpireB" else "CrystalShardC",
				Mesh.along(gp + out * (if i == 1 then 0 else 0.7) - gn * 0.2, (gn * 1.6 + out * 0.5).Unit, i),
				if i == 1 then 1.8 else 1.1,
				if i == 1 then 0.6 else 1.2
			)
			if cr then
				Frost.grow(cr)
				if c then
					table.insert(c.crystals, cr)
				else
					task.delay(1.2, function()
						Frost.popInOrder({ cr }, 0, el, budget)
					end)
				end
			end
		end
		Kit.floorLight(gp, el.Light, 9, 1.4, 0.35, { budget = budget })
		Common.sound("ShardImpact", gp)
		Common.shake(if mine then 0.25 else 0.1, 0.15, gp, 40)
	end)
	-- (struck bodies are drawn by BodyHit -> FreezeRain.hit)
end

-- ===== the end =====

function FreezeRain.fade(data)
	local c = circles[data.caster]
	if not c then
		return
	end
	circles[data.caster] = nil
	local el = Common.element(data.spell)
	c.mist.Enabled = false
	c.sleet.Enabled = false
	Kit.popLight(c.light, true)
	if c.ring then
		Kit.fade(c.ring, 0.4, { thin = "XZ" })
	end
	task.delay(0.5, function()
		Frost.popInOrder(c.crystals, 0.03, el, Kit.budget.new(c.cloud.Position, Kit.isMine(data.caster)))
	end)
end

-- ===== a struck body =====

function FreezeRain.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeRain
