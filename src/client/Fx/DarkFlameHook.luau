-- Dark Flame Hook look (Epic wave 2, Fire + Shadow + Hook = a Hook made of Dark Flame, Wizard Combo Spells §6; Long
-- Burn). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option
-- Splatter: when the claw catches, its black fire bursts off the victim and catches the bodies right next to them,
-- Forms/Splatter.luau). Colours: Config Elements.DarkFlame; family pieces in Fx/DarkFlameKit.luau. Its own shape
-- (W-038): a black claw (Blender "HookHead") burning with black fire, on a rope of black fire with a pale-violet
-- core, big and bright enough to read from the showcase camera (review 2026-12-10).
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameHook": the right hand drawn back over the shoulder like a spear-thrower, the left arm
--            pointing at the target) black fire catches in the right palm.
--   release  (the arm whips forward) a 2-frame violet star, a cone of black fire thrown forward.
--   flight   the black claw with a thin violet rim, wrapped in black fire on violet, flies out; behind it a rope of
--            black fire pays out from the palm: a thin pale-violet core in a violet glow, writhing, black flame licks
--            and violet sparks shed along it.
--   catch    on a body: a hard violet star, the claw clenches, and black fire bursts off the victim in a ring
--            (the server's Splatter: those right next to the victim catch alight too); the body flashes violet. On a
--            wall or the floor: a small black-fire burst, empty.
--   pull     the claw holds on while the rope drags the victim in (it stops in front of the caster), then it lets
--            go and the rope whips back into the palm in a puff of black smoke.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameHook = {}

local SEGS = 14
local CLAW = 2 -- HookHead scale (big enough to read at ~25 studs)

function DarkFlameHook.charge(data, windUp: number)
	return DK.charge(data, windUp, {
		size = 1,
		where = function()
			return FR.palm(data.caster, data.spell, 0.4)
		end,
	})
end

function DarkFlameHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 4, 2, { core = el.Core })
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	DK.flipBurst(
		att,
		DK.FLAME,
		3,
		DK.black(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(12, 18),
			Drag = 6,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
		}),
		{ budget = budget }
	)
	DK.flipBurst(
		att,
		DK.FLAME,
		3,
		DK.violet(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(12, 18),
			Drag = 6,
			Size = Common.nseq({ { 0, 1.3 }, { 1, 3 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
		}),
		{ budget = budget }
	)
	Common.sound("HookCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight: the claw on its rope of black fire =====

type Rope = {
	core: { BasePart },
	halo: { BasePart },
	claw: BasePart?,
	rim: BasePart?,
	clawSize: Vector3?,
	lickAtt: Attachment,
	licks: ParticleEmitter,
	sparks: ParticleEmitter,
	budget: any,
	clench: number?,
}
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

local function claw(el): (BasePart?, BasePart?, Vector3?)
	local body = Mesh.clone("HookHead", { Material = Enum.Material.SmoothPlastic, Color = el.Dark, Transparency = 0 })
	if not body then
		return nil, nil, nil
	end
	body.Size *= CLAW
	local rim = Mesh.clone("HookHead", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.55 })
	if rim then
		rim.Size = body.Size * 1.1
	end
	return body, rim, body.Size
end

function DarkFlameHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.5,
		Color = el.Core,
		Material = Enum.Material.Neon,
		CFrame = CFrame.lookAt(origin, origin + dir),
	})
	local body, rim, size = claw(el)
	local core, halo = {}, {}
	for i = 1, SEGS do
		core[i] = Common.part({
			Size = Vector3.new(0.22, 0.22, 1),
			Color = el.Core,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
		halo[i] = Common.part({
			Size = Vector3.new(0.8, 0.8, 1),
			Color = el.Primary,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	-- the claw burns: violet fire round it, black fire over it
	Common.emitter(
		att,
		DK.violet(el, {
			Rate = 50,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 1.8 }, { 1, 0.4 } }),
			Lifetime = NumberRange.new(0.15, 0.25),
		})
	)
	Common.emitter(
		att,
		DK.black(el, {
			Rate = 45,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.3 } }),
			Lifetime = NumberRange.new(0.15, 0.25),
			ZOffset = 0.3,
		})
	)
	local _, lickAtt = Common.anchor(CFrame.new(origin), 6)
	local licks = Common.emitter(
		lickAtt,
		DK.black(el, {
			Rate = 0,
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
		})
	)
	local sparks = Common.emitter(
		lickAtt,
		DK.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
			Rate = 0,
			Speed = NumberRange.new(3, 8),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 2,
			Lifetime = NumberRange.new(0.15, 0.3),
		})
	)
	ropes[heart] = {
		core = core,
		halo = halo,
		claw = body,
		rim = rim,
		clawSize = size,
		lickAtt = lickAtt,
		licks = licks,
		sparks = sparks,
		budget = budget,
	}
	return heart
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local heart = entry.core
	heart.CFrame = CFrame.lookAt(pos, pos + facing)
	local r = ropes[heart]
	if not r then
		return
	end
	local t = os.clock()
	-- the claw points along the flight (HookHead's tip along its -Z), clenching a little once it has caught
	if r.claw and r.clawSize then
		local k = if r.clench then math.clamp((t - r.clench) / 0.08, 0, 1) else 0
		local s = r.clawSize * Vector3.new(1 - 0.3 * k, 1, 1)
		local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.1)
		r.claw.Size = s
		r.claw.CFrame = cf
		if r.rim then
			r.rim.Size = s * 1.1
			r.rim.CFrame = cf
		end
	end
	-- the rope of black fire from the palm to the claw, writhing
	local tip = HookRig.tip(entry)
	local back = pos - facing * CLAW * 0.6
	local len = (back - tip).Magnitude
	local n = math.clamp(math.ceil(len / 2.5), 1, SEGS)
	local pts = HookRig.rope(tip, back, n, math.min(len * 0.05, 1.1), 2.5, t * 10, 0.5)
	for i = 1, SEGS do
		local c, h = r.core[i], r.halo[i]
		if i <= n then
			local a, b = pts[i], pts[i + 1]
			local d = (b - a).Magnitude
			if d > 0.05 then
				local cf = CFrame.lookAt((a + b) / 2, b)
				local flick = 0.85 + math.random() * 0.3
				c.Size = Vector3.new(0.22 * flick, 0.22 * flick, d + 0.15)
				c.CFrame = cf
				c.Transparency = 0.05
				h.Size = Vector3.new(0.8 * flick, 0.8 * flick, d + 0.4)
				h.CFrame = cf
				h.Transparency = 0.7
			end
		else
			c.Transparency = 1
			h.Transparency = 1
		end
	end
	if n > 1 and r.lickAtt.Parent then
		r.lickAtt.WorldPosition = pts[math.random(1, n)]
		r.licks:Emit(if r.budget.lod >= 0.5 then 2 else 1)
		if math.random() < 0.5 then
			r.sparks:Emit(1)
		end
	end
end

function DarkFlameHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function DarkFlameHook.stop(entry, data)
	local r = ropes[entry.core]
	if r and data.victim then
		r.clench = os.clock()
	end
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local heart = entry.core
		local rope = ropes[heart]
		ropes[heart] = nil
		local at = HookRig.tip(entry)
		if rope then
			for i = 1, SEGS do
				rope.core[i]:Destroy()
				rope.halo[i]:Destroy()
			end
			for _, p in ipairs({ rope.claw, rope.rim }) do
				if p then
					Kit.fade(p, 0.12, { thin = "XZ" })
				end
			end
			rope.licks.Enabled = false
		end
		heart:Destroy()
		-- whips back into the palm in a puff of black smoke
		local el = Common.element(data.spell)
		Kit.starFlash(at, el.Primary, 2, 2, { pop = false, streak = false })
		DK.flipBurst(
			at,
			"SmokeRoll",
			2,
			DK.smoke(el, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
				Lifetime = NumberRange.new(0.5, 0.7),
			})
		)
	end)
end

-- ===== the catch =====

function DarkFlameHook.late(entry, data)
	local r = entry and ropes[entry.core]
	if r and data.victim and not r.clench then
		r.clench = os.clock()
	end
	HookRig.late(entry, data)
end

function DarkFlameHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	if data.fizzle then
		Kit.starFlash(point, el.Primary, 2.5, 2, { pop = false, streak = false })
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	if data.victim then
		if entry then
			DarkFlameHook.late(entry, data)
		end
		Kit.starFlash(point, el.Primary, 5, 2, { core = el.Core })
		-- the black fire bursts off the victim in a ring (the server's Splatter catches those next to them)
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 6
		local g = Ground.find(point, Vector3.yAxis, 8)
		local floor = if g then g.position else point - Vector3.new(0, 3, 0)
		local up = if g then g.normal else Vector3.yAxis
		local jobs = {}
		local count = if budget.lod >= 0.75 then 10 else 6
		for i = 1, count do
			local a = i / count * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local p = floor + up * 1.5 + out * 0.8
			table.insert(jobs, { at = CFrame.lookAt(p, p + out + up * 0.2), n = 1 })
		end
		local roll = {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(12, 8),
			Speed = NumberRange.new(radius * 1.5, radius * 1.9),
			Drag = 3.5,
			Acceleration = Vector3.new(0, 5, 0),
			Lifetime = NumberRange.new(0.4, 0.55),
		}
		local v = table.clone(roll)
		v.Size = Common.nseq({ { 0, 1.3 }, { 0.5, 2.4 }, { 1, 1 } })
		local b = table.clone(roll)
		b.Size = Common.nseq({ { 0, 1 }, { 0.5, 1.9 }, { 1, 0.8 } })
		b.ZOffset = 0.3
		local b2 = Kit.budget.new(point, mine)
		Kit.emitMany(DK.violet(el, v), jobs, { budget = b2, lanes = 2 })
		Kit.emitMany(DK.black(el, b), jobs, { budget = b2, lanes = 2 })
		DK.burst(point, Vector3.yAxis, el, budget, { size = 0.8, victim = data.victim })
		Common.sound("FlameCast", point)
	else
		DK.burst(point, normal, el, budget, { size = 0.6, ring = false })
		Ground.scorch(point, normal, 3, 2.5, 0.4)
	end
end

-- ===== a struck body (the caught one, and those the fire spreads to) =====

function DarkFlameHook.hit(point: Vector3, el, data)
	DK.hit(point, el, data, 0.9)
end

return DarkFlameHook
