-- Frostbite Rain look (Epic wave 3, Frost + Shadow + Rain = a Rain made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Rain.luau (RainCast: the circle, the drop spots and timing) with option Ramp
-- (Forms/FrostbiteMist.rainDrop: each shard bites harder the longer the body has stood in the circle; SpellStep
-- "bite" carries that level). Colours: Config Elements.Frostbite; family pieces in Fx/FrostbiteKit.luau. Its own
-- shape (W-038): a ring of cold dark mist turning high over the circle (open in the middle, nobody hidden) dropping
-- shards of black ice, while the circle under it freezes over more and more.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteRain": both hands cupped high over the head, then flung apart and swept down) cold
--            darkness gathers between the raised hands, frost drawn in.
--   release  a cold star at the hands, a thin pale line shooting up into the sky.
--   warning  high over the circle a ring of dark mist forms and turns slowly, a pale frost rim on it, glints falling
--            out of it; on the ground a thin pale rune ring marks the circle and frost starts creeping over it.
--   drops    one by one, shards of dark ice drop out of the ring (a pale streak behind each, a wisp of dark mist)
--            and burst where they land: a cold star, dark mist, ice chips, a few frost needles springing up. Every
--            drop spreads the frost on the ground further: the longer the rain goes on, the worse the circle looks
--            (and the harder it bites whoever stays in it).
--   end      the ring drains away, the needles pop, the frost fades.
--   bite     whoever a shard bites crusts with frost needles, more the longer they stood in the circle.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Rain.luau Own), bite (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteRain = {}

local HIGH = 16 -- studs over the ground where the ring turns

local function overHead(char: Model?, spellId: string): Vector3?
	if not char then
		return nil
	end
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return rh.Position:Lerp(lh.Position, 0.5) + Vector3.new(0, 0.4, 0)
	end
	return Common.castPoint(char, spellId)
end

function FrostbiteRain.charge(data, windUp: number)
	return FK.charge(data, windUp, {
		size = 1.2,
		where = function()
			return overHead(data.caster, data.spell)
		end,
	})
end

-- a shard of dark ice dropping from `from` to `to` in `time` s; calls landed() when it lands
local function shard(from: Vector3, to: Vector3, time: number, el, lod: number, landed: () -> ())
	local dir = (to - from).Unit
	local c =
		Frost.crystal("CrystalShardC", CFrame.lookAt(from, from + dir) * CFrame.Angles(-math.pi / 2, 0, 0), 1.8, 1.1)
	if c then
		Frost.grow(c, { lavender = false })
		c.glow(0.5, el.Primary)
	end
	local holder = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(from), Transparency = 1 })
	Common.cleanup(holder, time + 1.2)
	local tr = Frost.trail(holder, 0.35, 0.18, 0.1)
	tr.Color = Common.seq(FK.WHITE, el.Secondary, el.Primary)
	local att = Instance.new("Attachment")
	att.Parent = holder
	local wisp = Common.emitter(
		att,
		FK.mist(el, {
			Rate = 30 * lod,
			Speed = NumberRange.new(0.2, 0.6),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 1.8 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	local t0 = os.clock()
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(time, 0.02), 0, 1)
		local p = from:Lerp(to, k * k)
		holder.CFrame = CFrame.new(p)
		if c and c.part.Parent then
			-- the shard points down along its fall (its tip leads)
			c.setBase(CFrame.lookAt(p - dir * 1.8, p) * CFrame.Angles(-math.pi / 2, 0, 0))
		end
		if k >= 1 then
			tr.Enabled = false
			wisp.Enabled = false
			if c then
				c.part:Destroy()
			end
			landed()
			return false
		end
		return true
	end)
end

function FrostbiteRain.cast(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning or spell.Warning
	local gap: number = data.gap or spell.DropGap
	local fall: number = data.fall or spell.FallTime or 0.3
	local drops: { Vector3 } = data.drops or {}
	local total = warning + #drops * gap + fall + 1
	local look = Kit.findGround(point + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local gp = if look then look.position else point
	local gn = if look then look.normal else Vector3.yAxis
	local center = gp + Vector3.new(0, HIGH, 0)
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(gp, mine)
	local lod = math.max(budget.lod, 0.4)

	-- release: a cold star at the hands, a thin pale line shooting up
	local from = overHead(caster, data.spell)
	if from then
		FK.star(from, el, 4, { pop = false })
		local _, a0 = Common.anchor(CFrame.new(from), 0.6)
		local p1, a1 = Common.anchor(CFrame.new(from + Vector3.new(0, 24, 0)), 0.6)
		Common.tween(p1, 0.18, { CFrame = CFrame.new(from + Vector3.new(0, 32, 0)) })
		local beams = Kit.beam(a0, a1, { el = el, color = el.Secondary, core = FK.WHITE, width = 0.2, halo = 3 })
		Kit.fade(beams, 0.25, { delay = 0.1 })
	end
	Common.sound("RainWarn", gp)
	Common.sound("CloudCast", gp)

	-- the ring: dark mist on the rim of a flat disc high over the circle (open in the middle: nobody is hidden)
	local ring = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, r * 1.7, r * 1.7),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	})
	Common.cleanup(ring, total + 3)
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			ring,
			FK.mist(el, {
				Shape = Enum.ParticleEmitterShape.Cylinder,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Rate = r * 3 * lod,
				Speed = NumberRange.new(0.3, 1),
				Size = Common.nseq({ { 0, 2.4 }, { 0.5, 3.4 }, { 1, 4 } }),
				RotSpeed = NumberRange.new(-30, 30),
				Lifetime = NumberRange.new(1, 1.4),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			ring,
			FK.rim(el, {
				Shape = Enum.ParticleEmitterShape.Cylinder,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Rate = r * 1.6 * lod,
				Speed = NumberRange.new(0.3, 0.8),
				Acceleration = Vector3.new(0, -1, 0),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 2.4 } }),
				Lifetime = NumberRange.new(0.8, 1.1),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			ring,
			FK.glints(el, {
				Shape = Enum.ParticleEmitterShape.Cylinder,
				Rate = r * 3 * lod,
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, -10, 0),
				Lifetime = NumberRange.new(0.8, 1.2),
			})
		)
	)
	budget:take("emitters", #list)
	local light = if budget:take("lights", 1) >= 1 then Common.light(ring, el.Light, r * 1.6, 0.9) else nil
	-- the ring turns (its emitters with it), so the mist swirls
	local t0 = os.clock()
	local over = false
	Kit.every(function()
		if over or not ring.Parent then
			return false
		end
		ring.CFrame = CFrame.new(center) * CFrame.Angles(0, (os.clock() - t0) * 0.7, math.pi / 2)
		return true
	end)

	-- the circle on the ground: a thin pale rune ring, frost creeping over it
	local rune = Kit.groundMark("rune", gp, gn, r * 2, { el = el, color = el.Secondary, life = total })
	Frost.frostSheet(gp, gn, r * 0.8, total + 1, el)

	-- the drops (timed like the server: warning, then one every gap, each falling for fall s)
	local needles = {}
	for i, at in ipairs(drops) do
		task.delay(warning + (i - 1) * gap, function()
			local g = Kit.findGround(at + Vector3.new(0, 3, 0), Vector3.yAxis, 10)
			local land = if g then g.position else at
			local ln = if g then g.normal else Vector3.yAxis
			local a = math.random() * math.pi * 2
			local top = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.75
			shard(top, land + ln * 0.3, math.max(fall, 0.15), el, Kit.budget.lod(land, mine), function()
				local b = Kit.budget.new(land, mine)
				FK.burst(land, ln, el, b, { size = 0.8, chips = 2, ring = false })
				Common.sound("ShardImpact", land)
				Common.shake(if mine then 0.2 else 0.08, 0.12, land, 40)
				-- the circle freezes over more with every drop
				local k = i / math.max(#drops, 1)
				Frost.frostSheet(gp, gn, r * (0.8 + 1.3 * k), 2 + (#drops - i) * gap, el)
				if b.lod >= 0.5 then
					table.insert(
						needles,
						FK.needles(land, 1 + math.floor(k * 2), el, { radius = 1.2, size = 0.7 + k * 0.6 })
					)
				end
			end)
		end)
	end

	-- the end: the ring drains away, the needles pop
	task.delay(total, function()
		over = true
		for _, e in ipairs(list) do
			e.Enabled = false
		end
		if light then
			Kit.fade(light, 0.6)
		end
		if rune then
			rune:stop()
		end
		for _, h in ipairs(needles) do
			h.stop(0.02)
		end
	end)
end

FrostbiteRain.bite = FK.bite

function FrostbiteRain.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FrostbiteRain
