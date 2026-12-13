-- Firestorm Hook look (Epic wave 1, Fire + Wind + Hook = a Hook made of Firestorm, Wizard Combo Spells §6; Knockback +
-- Burn). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option
-- Splatter: the catch bursts in a gust of fire wind that blows those right next to the victim outward,
-- Forms/Splatter.luau). Colours: Config Elements.Firestorm; shared family pieces in Fx/FirestormKit.luau. Reads as
-- Firestorm but is its own spell (W-038): a spinning lasso of fire wind on a whipping rope of flame. Big and bright
-- enough to read from the showcase camera (review 2026-12-10): a white-hot rope core in a wide orange glow.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormHook": the right hand whirling a loop overhead, the left arm out for balance) a small
--            fire whirl spins up on the right palm, ash and embers drawn in.
--   release  (the arm whips forward) a 2-frame orange star, a cone of flame thrown forward, a puff of ash.
--   flight   a spinning lasso of fire wind (two flame loops turning round a white-hot heart) flies out, flame
--            licking off it; behind it a rope of flame pays out from the palm, writhing in a corkscrew, sparks and
--            flame licks shed along it.
--   catch    on a body: the lasso snaps tight with a hard star and the fire wind bursts off the victim: a skirt of
--            flame and ash blown outward over the floor, a ring of air, crescents (the server's Splatter: those
--            next to the victim are blown away); the body flashes. On a wall or the floor: a fire burst, empty.
--   pull     the lasso holds on while the rope drags the victim in (it stops in front of the caster), the rope
--            shortening; then it lets go and whips back into the palm in a puff of flame and ash.
--   hit      flames and a wind streak rip past the body; it flashes deep orange.
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormHook = {}

local SEGS = 14
local LOOP = 2.6 -- studs across, the lasso

function FirestormHook.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, { size = 1.1 })
end

function FirestormHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 4, 2, { core = el.Core })
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Kit.flipBurst(att, "FireBurstHD", 3, {
		Color = Common.seq(el.Secondary, el.Primary),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(25, 25),
		Speed = NumberRange.new(12, 18),
		Drag = 6,
		Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
	}, { budget = budget })
	Common.burst(att, 2, FK.ash({ Speed = NumberRange.new(3, 6), Lifetime = NumberRange.new(0.4, 0.6) }))
	Common.sound("HookCast", origin)
	Common.sound("GustCast", origin)
end

-- ===== flight: the lasso on its rope of flame =====

type Rope = {
	core: { BasePart },
	halo: { BasePart },
	loops: { { part: BasePart, spin: number, scale: number } },
	lickAtt: Attachment,
	licks: ParticleEmitter,
	budget: any,
}
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function FirestormHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.7,
		Color = el.Core,
		Material = Enum.Material.Neon,
		CFrame = CFrame.lookAt(origin, origin + dir),
	})
	local loops = {}
	for _, spec in ipairs({ { el.Primary, 1, 14, 0.2 }, { el.Secondary, 0.75, -19, 0.35 } }) do
		local name = if Mesh.has("LassoLoop") then "LassoLoop" else "RingThin"
		local p = Mesh.clone(name, { Material = Enum.Material.Neon, Color = spec[1], Transparency = spec[4] })
		if p then
			local tpl = p.Size
			local s = LOOP * spec[2] / math.max(tpl.X, 0.1)
			p.Size = Vector3.new(tpl.X * s, math.max(tpl.Y * s, 0.25), tpl.Z * s)
			table.insert(loops, { part = p, spin = spec[3], scale = spec[2] })
		end
	end
	local core, halo = {}, {}
	for i = 1, SEGS do
		core[i] = Common.part({ Size = Vector3.new(0.24, 0.24, 1), Color = el.Secondary, Transparency = 1 })
		halo[i] = Common.part({ Size = Vector3.new(0.7, 0.7, 1), Color = el.Primary, Transparency = 1 })
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 50,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.4 } }),
			Lifetime = NumberRange.new(0.15, 0.25),
			LightEmission = 0.45,
		})
	)
	local _, lickAtt = Common.anchor(CFrame.new(origin), 6)
	local licks = Common.emitter(
		lickAtt,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 0,
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 0.9 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.45,
		})
	)
	ropes[heart] = { core = core, halo = halo, loops = loops, lickAtt = lickAtt, licks = licks, budget = budget }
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
	-- the lasso: two loops turning round the flight line, tilted like a thrown loop
	for _, l in ipairs(r.loops) do
		l.part.CFrame = Mesh.along(pos, facing, t * l.spin) * CFrame.Angles(0.35, 0, 0)
	end
	-- the rope of flame from the palm to the lasso, writhing in a corkscrew
	local tip = HookRig.tip(entry)
	local back = pos - facing * LOOP * 0.45
	local len = (back - tip).Magnitude
	local n = math.clamp(math.ceil(len / 2.5), 1, SEGS)
	local pts = HookRig.rope(tip, back, n, math.min(len * 0.05, 1), 2, t * 12, 1)
	for i = 1, SEGS do
		local c, h = r.core[i], r.halo[i]
		if i <= n then
			local a, b = pts[i], pts[i + 1]
			local d = (b - a).Magnitude
			if d > 0.05 then
				local cf = CFrame.lookAt((a + b) / 2, b)
				local flick = 0.85 + math.random() * 0.3
				c.Size = Vector3.new(0.24 * flick, 0.24 * flick, d + 0.15)
				c.CFrame = cf
				c.Transparency = 0.05
				h.Size = Vector3.new(0.75 * flick, 0.75 * flick, d + 0.4)
				h.CFrame = cf
				h.Transparency = 0.62
			end
		else
			c.Transparency = 1
			h.Transparency = 1
		end
	end
	-- flame licks shed along the rope
	if n > 1 and r.lickAtt.Parent then
		r.lickAtt.WorldPosition = pts[math.random(1, n)]
		r.licks:Emit(if r.budget.lod >= 0.5 then 2 else 1)
	end
end

function FirestormHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function FirestormHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local heart = entry.core
		local r = ropes[heart]
		ropes[heart] = nil
		local at = HookRig.tip(entry)
		if r then
			for i = 1, SEGS do
				r.core[i]:Destroy()
				r.halo[i]:Destroy()
			end
			for _, l in ipairs(r.loops) do
				Kit.fade(l.part, 0.12, { thin = "XZ" })
			end
		end
		heart:Destroy()
		-- whips back into the palm in a puff of flame and ash
		local el = Common.element(data.spell)
		Kit.starFlash(at, el.Primary, 2, 2, { pop = false, streak = false })
		local _, att = Common.anchor(CFrame.new(at), 1.2)
		Common.burst(att, 2, FK.ash({ Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(0.4, 0.6) }))
	end)
end

-- ===== the catch =====

function FirestormHook.late(entry, data)
	HookRig.late(entry, data)
end

function FirestormHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, el.Primary, 2.5, 2, { pop = false, streak = false })
		return
	end
	Kit.starFlash(point, el.Primary, 5, 2, { core = el.Core })
	Kit.flipBurst(point, "FireBurstHD", 5, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1.8 }, { 1, 4 } }),
		Speed = NumberRange.new(6, 12),
		Acceleration = Vector3.new(0, 6, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
	}, { budget = budget })
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		-- the gust: fire wind bursting off the victim and blowing those next to them outward (server Splatter)
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 7
		local g = Ground.find(point, Vector3.yAxis, 8)
		local floor = if g then g.position else point - Vector3.new(0, 3, 0)
		local up = if g then g.normal else Vector3.yAxis
		FK.blowOut(floor, up, radius, el, budget, { time = 0.25, star = 5, crescents = 4 })
		Common.sound("OrbImpact", point)
	else
		Ground.scorch(point, normal, 3, 2.5, 0.4)
		Kit.sparks(point, 14, { el = el, dir = normal, spread = 60, speed = { 20, 40 }, gravity = 40, budget = budget })
	end
end

-- ===== a struck body (the caught one, and those the gust blows away) =====

function FirestormHook.hit(point: Vector3, el, data)
	FK.hit(point, el, data, 0.9)
end

return FirestormHook
