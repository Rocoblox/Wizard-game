-- Frostbite Hook look (Epic wave 3, Frost + Shadow + Hook = a Hook made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6) + Forms/Reel.luau (the victim is reeled in SLOWLY and
-- stops in front of the caster; SpellStep "reelEnd") with option Bite (Forms/FrostbiteMist.reelBite: while dragged,
-- the cold line bites it every Bite.Every s, harder each time; SpellStep "bite"). Colours: Config
-- Elements.Frostbite; family pieces in Fx/FrostbiteKit.luau. Its own shape (W-038): a claw of black ice (Blender
-- "HookHead", dark, a thin pale ice rim) on a line of cold darkness with a pale ice core, big and bright enough to read
-- from the showcase camera.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteHook": the right hand drawn back by the ear, fingers hooked like a claw, the left arm
--            reaching toward the target) cold darkness gathers in the right palm, frost drawn in.
--   release  (the arm whips forward) a cold star, a cone of dark mist thrown forward.
--   flight   the dark ice claw, frost glints and dark mist streaming off it, flies out; behind it the line pays out
--            from the palm: a thin pale ice core in a cold blue glow, writhing, wisps of dark mist peeling off it.
--   catch    on a body: a hard cold star, the claw clenches, ice chips and dark mist burst off the victim; it
--            flashes cold indigo. On a wall or the floor: a small cold burst, frost on the surface.
--   reel     the line goes taut and slowly hauls the victim in; dark mist pours off the dragged body and its feet
--            leave frost on the floor. Every bite (server level) runs a flash of frost down the line and crusts
--            more needles on the body: the longer it drags, the worse it looks.
--   end      (SpellStep "reelEnd") the line shatters from the body back to the hand into ice chips and a puff of
--            dark mist; the claw cracks apart.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, bite /
-- reelEnd (SpellStep), hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteHook = {}

local SEGS = 14
local CLAW = 2 -- HookHead scale (big enough to read at ~25 studs)
local ICE_DARK = Color3.fromRGB(18, 24, 44) -- black ice

function FrostbiteHook.charge(data, windUp: number)
	return FK.charge(data, windUp, {
		size = 0.9,
		where = function()
			return Void.palm(data.caster, 0.35, data.spell)
		end,
	})
end

function FrostbiteHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	FK.star(origin, el, 4)
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Kit.flipBurst(
		att,
		"SmokeRoll",
		3,
		FK.mist(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(10, 16),
			Drag = 6,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		}),
		{ budget = budget }
	)
	FK.streaks(origin, 8, { el = el, dir = dir, spread = 30, speed = { 25, 45 }, budget = budget })
	Common.sound("HookCast", origin)
end

-- ===== flight: the claw on its line =====

type Rope = {
	core: { BasePart },
	halo: { BasePart },
	claw: BasePart?,
	rim: BasePart?,
	clawSize: Vector3?,
	lickAtt: Attachment,
	licks: ParticleEmitter,
	glints: ParticleEmitter,
	budget: any,
	clench: number?,
	frostAt: number?, -- when the last bite's frost ran down the line
	el: any,
}
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any
-- the live rope per caster (so "bite" and "reelEnd" find it)
local byCaster: { [Instance]: BasePart } = setmetatable({}, { __mode = "k" }) :: any
-- server word that the reel ended, per caster
local reelDone: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function claw(el): (BasePart?, BasePart?, Vector3?)
	local body = Mesh.clone("HookHead", { Material = Enum.Material.SmoothPlastic, Color = ICE_DARK, Transparency = 0 })
	if not body then
		return nil, nil, nil
	end
	body.Size *= CLAW
	local rim = Mesh.clone("HookHead", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.55 })
	if rim then
		rim.Size = body.Size * 1.08
	end
	return body, rim, body.Size
end

function FrostbiteHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.45,
		Color = el.Secondary,
		Material = Enum.Material.Neon,
		CFrame = CFrame.lookAt(origin, origin + dir),
	})
	local body, rim, size = claw(el)
	local core, halo = {}, {}
	for i = 1, SEGS do
		core[i] = Common.part({
			Size = Vector3.new(0.2, 0.2, 1),
			Color = el.Core,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
		halo[i] = Common.part({
			Size = Vector3.new(1.05, 1.05, 1),
			Color = el.Secondary:Lerp(el.Primary, 0.5),
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	-- the claw trails cold: dark mist and frost glints streaming off it, a pale glow round it
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(3),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 24,
		ZOffset = -0.5,
	})
	Common.emitter(
		att,
		FK.mist(el, {
			Rate = 35,
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.2 } }),
			Lifetime = NumberRange.new(0.25, 0.4),
		})
	)
	Common.emitter(att, FK.glints(el, { Rate = 25 * budget.lod, Speed = NumberRange.new(1, 3) }))
	local _, lickAtt = Common.anchor(CFrame.new(origin), 8)
	local licks = Common.emitter(
		lickAtt,
		FK.mist(el, {
			Rate = 0,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -2, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 1.8 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	local glints = Common.emitter(lickAtt, FK.glints(el, { Rate = 0, Speed = NumberRange.new(0.5, 2) }))
	local rope: Rope = {
		core = core,
		halo = halo,
		claw = body,
		rim = rim,
		clawSize = size,
		lickAtt = lickAtt,
		licks = licks,
		glints = glints,
		budget = budget,
		el = el,
	}
	ropes[heart] = rope
	if data and data.caster then
		byCaster[data.caster] = heart
	end
	return heart
end

local function draw(entry, pos: Vector3, facing: Vector3, taut: boolean?)
	local heart = entry.core
	heart.CFrame = CFrame.lookAt(pos, pos + facing)
	local r = ropes[heart]
	if not r then
		return
	end
	local t = os.clock()
	if r.claw and r.clawSize then
		local k = if r.clench then math.clamp((t - r.clench) / 0.08, 0, 1) else 0
		local s = r.clawSize * Vector3.new(1 - 0.3 * k, 1, 1)
		local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.1)
		r.claw.Size = s
		r.claw.CFrame = cf
		if r.rim then
			r.rim.Size = s * 1.08
			r.rim.CFrame = cf
		end
	end
	-- the line from the palm to the claw: writhing in flight, nearly straight once it is hauling
	local tip = HookRig.tip(entry)
	local back = pos - facing * CLAW * 0.6
	local len = (back - tip).Magnitude
	local n = math.clamp(math.ceil(len / 2.5), 1, SEGS)
	local amp = if taut then math.min(len * 0.012, 0.25) else math.min(len * 0.05, 1)
	local pts = HookRig.rope(tip, back, n, amp, 2.5, t * 8, 0.4)
	-- a bite's frost runs down the line from the body to the hand (0.25 s)
	local fk = if r.frostAt then math.clamp((t - r.frostAt) / 0.25, 0, 1) else 1
	for i = 1, SEGS do
		local c, h = r.core[i], r.halo[i]
		if i <= n then
			local a, b = pts[i], pts[i + 1]
			local d = (b - a).Magnitude
			if d > 0.05 then
				local cf = CFrame.lookAt((a + b) / 2, b)
				local flick = 0.85 + math.random() * 0.3
				-- the frost flash: segment i lights white when the wave (from the claw end) passes it
				local along = 1 - (i - 0.5) / n
				local lit = fk < 1 and math.abs(along - fk) < 0.2
				-- (review: the line read faint from the showcase camera: a thicker white core, a brighter halo)
				c.Size = Vector3.new(0.32 * flick, 0.32 * flick, d + 0.15)
				c.CFrame = cf
				c.Transparency = 0
				c.Color = FK.WHITE
				h.Size = Vector3.new((if lit then 1.5 else 1.05) * flick, (if lit then 1.5 else 1.05) * flick, d + 0.4)
				h.CFrame = cf
				h.Transparency = if lit then 0.35 else 0.55
				h.Color = if lit then r.el.Secondary else r.el.Secondary:Lerp(r.el.Primary, 0.5)
			end
		else
			c.Transparency = 1
			h.Transparency = 1
		end
	end
	if n > 1 and r.lickAtt.Parent then
		r.lickAtt.WorldPosition = pts[math.random(1, n)]
		r.licks:Emit(if r.budget.lod >= 0.5 then 1 else 0)
		if math.random() < 0.6 then
			r.glints:Emit(1)
		end
	end
end

function FrostbiteHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir, false)
end

-- the line shatters from the body back to the hand; the claw cracks apart
local function shatter(entry, at: Vector3)
	local heart = entry.core
	local rope = ropes[heart]
	ropes[heart] = nil
	local el = rope and rope.el or Common.element(entry.spell)
	local tip = HookRig.tip(entry)
	if rope then
		local n = 0
		for i = 1, SEGS do
			local c, h = rope.core[i], rope.halo[i]
			if c.Transparency < 1 then
				n += 1
				task.delay((SEGS - i) * 0.012, function()
					if rope.budget.lod >= 0.5 and n % 2 == 0 then
						Frost.shatter(c.Position, Vector3.yAxis, 1, 0.25, 8)
					end
					c:Destroy()
					h:Destroy()
				end)
			else
				c:Destroy()
				h:Destroy()
			end
		end
		for _, p in ipairs({ rope.claw, rope.rim }) do
			if p then
				Kit.fade(p, 0.12, { thin = "XZ" })
			end
		end
		rope.licks.Enabled = false
		rope.glints.Enabled = false
	end
	FK.star(at, el, 3, { pop = false, streak = false })
	Frost.shatter(at, Vector3.yAxis, 3, 0.4, 12)
	Kit.flipBurst(
		tip,
		"SmokeRoll",
		2,
		FK.mist(el, {
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Common.sound("ShardImpact", at)
	heart:Destroy()
end

function FrostbiteHook.stop(entry, data)
	local r = ropes[entry.core]
	if r and data.victim then
		r.clench = os.clock()
	end
	local spell = Common.Config.Spells.List[data.spell]
	local maxHold = (spell.Reel and spell.Reel.Time or 1) + 0.4
	entry.victim = entry.victim or data.victim
	local caster = entry.caster
	local start = os.clock()
	local pos: Vector3 = data.point
	local nextFrost = 0
	local finished = false
	local function finish()
		if not finished then
			finished = true
			if caster and byCaster[caster] == entry.core then
				byCaster[caster] = nil
			end
			shatter(entry, pos)
		end
	end
	Kit.every(function(dt)
		if finished then
			return false
		end
		local t = os.clock() - start
		local tip = HookRig.tip(entry)
		local victim = entry.victim
		local vRoot = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		local ended = caster and reelDone[caster]
		if vRoot and t < maxHold and not (ended and ended >= start) then
			pos = vRoot.Position + (tip - vRoot.Position).Unit * 0.9
			-- dark mist pouring off the dragged body, frost left under its feet
			nextFrost -= dt
			if nextFrost <= 0 and r then
				nextFrost = 0.12
				local g = Kit.findGround(vRoot.Position, Vector3.yAxis, 5)
				if g then
					Frost.frostSheet(g.position, g.normal, 3, 1.6, r.el)
				end
				if r.budget.lod >= 0.5 then
					Kit.flipBurst(
						vRoot.Position,
						"SmokeRoll",
						1,
						FK.mist(r.el, {
							Speed = NumberRange.new(0.5, 1.5),
							Acceleration = Vector3.new(0, -2, 0),
							Size = Common.nseq({ { 0, 1.6 }, { 1, 3 } }),
							Lifetime = NumberRange.new(0.5, 0.7),
						})
					)
				end
			end
			local facing = pos - tip
			draw(entry, pos, if facing.Magnitude > 0.1 then facing.Unit else entry.dir, true)
		elseif not vRoot then
			-- a miss: the claw stays bitten into the surface a beat, then the line snaps
			local facing = pos - tip
			draw(entry, pos, if facing.Magnitude > 0.1 then facing.Unit else entry.dir, true)
			if t > 0.3 then
				finish()
				return false
			end
		else
			finish()
			return false
		end
		if t > maxHold + 1 then
			finish()
			return false
		end
		return true
	end)
end

function FrostbiteHook.late(entry, data)
	local r = entry and ropes[entry.core]
	if r and data.victim and not r.clench then
		r.clench = os.clock()
	end
	HookRig.late(entry, data)
end

function FrostbiteHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	if data.fizzle then
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false, streak = false })
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	if data.victim then
		if entry then
			FrostbiteHook.late(entry, data)
		end
		FK.burst(point, Vector3.yAxis, el, budget, { size = 0.9, victim = data.victim, chips = 4, ring = false })
		Common.sound("ShardImpact", point)
	else
		FK.burst(point, normal, el, budget, { size = 0.6, ring = false, chips = 2 })
	end
end

-- ===== the bites while it drags, the end of the reel (SpellStep) =====

function FrostbiteHook.bite(data)
	local heart = data.caster and byCaster[data.caster]
	local r = heart and ropes[heart]
	if r then
		r.frostAt = os.clock()
		local h = (data.hits or {})[1]
		if h and h.victim and r.budget.lod >= 0.5 then
			local vr = h.victim:FindFirstChild("HumanoidRootPart") :: BasePart?
			if vr then
				FK.streaks(vr.Position, 4 + math.min(h.level or 1, 5), {
					el = r.el,
					spread = 180,
					speed = { 10, 22 },
					lod = r.budget.lod,
				})
			end
		end
	end
	FK.bite(data)
end

function FrostbiteHook.reelEnd(data)
	if typeof(data.caster) == "Instance" then
		reelDone[data.caster] = os.clock()
	end
end

function FrostbiteHook.hit(point: Vector3, el, data)
	FK.hit(point, el, data, 0.9)
end

return FrostbiteHook
