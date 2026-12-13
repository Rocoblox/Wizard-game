-- Freeze Hook look (Epic wave 3, Frost + Water + Hook: "grabs a target and pulls them to you, made of Freeze";
-- Freeze). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6) + option IceDrag (Forms/IceDrag.luau): the catch
-- freezes the body, so it is dragged in crystals and all, to a stop in front of the caster; the sliding frozen body bowls
-- into anyone in its way (SpellStep "bump"). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's
-- palette and recipe (Fx/FreezeKit.luau), its own shape: a knot of freezing water whose front has frozen into a fan
-- of ice prongs, flung on a rope of freezing water. Readable from the showcase camera (pilot lesson): the head is big
-- and bright, the rope has a wide soft halo.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeHook": the right arm drawn back, palm forward) a ball of water in the palm, frost needles
--            crystallising round it.
--   release  (the arm whipped forward) a 2-frame star, a spray of drops and freezing streaks.
--   flight   the head flies prongs first: a fan of clear ice prongs (IceSpikeCluster) on a churning knot of water,
--            a freezing-blue glow; behind it the rope pays out from the palm, wobbling: a bright thread inside a wide
--            soft halo, frost glitter and drops falling off it.
--   catch    on a body: a star, the water crashes over it and it freezes (the Freeze crystals grow over it); on a wall or the
--            floor: a freezing splash, the rope returns.
--   drag     the rope holds while the frozen body is dragged in over the floor: ice chips and frost spray scraped
--            up behind it, a white frost scar left along its path. Anyone it bowls into gets a star and a burst of
--            chips (and freezes). Then the rope lets go and snaps back into the palm.
--   hit      freezing spray off the body; it flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, bump
-- (SpellStep), hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FreezeKit)

local FreezeHook = {}

local SEGS = 10 -- rope segments
local THREAD = 0.22 -- the bright thread's thickness
local HALO = 1.8 -- the rope's soft halo width
local PRONGS = 2.4 -- studs long, the fan of ice prongs

-- ===== charge =====

function FreezeHook.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return FR.palm(ch, data.spell, 0.5)
		end,
		r1 = 1,
	})
end

-- ===== release =====

function FreezeHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Core, 2.8, 2)
	Water.drops(att, Kit.budget.count(10, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(20, 20),
		Speed = NumberRange.new(14, 26),
	})
	Common.burst(
		att,
		Kit.budget.count(8, lod),
		FK.iceStreak(el, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(18, 18) })
	)
	Common.sound("HookCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight: the head on its rope =====

type Rope = {
	segs: { BasePart },
	anchor: BasePart,
	atts: { Attachment },
	beams: { Beam },
	prongs: BasePart?,
}
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function FreezeHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head = Common.part({ -- the white heart of the water knot (small Neon: the spray carries the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.8,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.15,
	})
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter( -- churning water round it
		att,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.4,
			Rate = 24,
			Speed = NumberRange.new(0.3, 1),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
		})
	)
	Common.emitter(att, { -- the freezing-blue glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = NumberSequence.new(4),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.5,
	})
	Common.emitter(att, Frost.glitterProps({ Rate = 18 * lod, Speed = NumberRange.new(0.5, 2) }))
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1)
	end
	-- the fan of clear ice prongs frozen out of its front
	local prongs = Mesh.clone(if Mesh.has("IceSpikeCluster") then "IceSpikeCluster" else "IceCluster", {
		Material = Enum.Material.Ice,
		Color = FK.FROST:Lerp(FK.ICE, 0.4),
		Transparency = 0.1,
		Reflectance = 0.2,
	})
	if prongs then
		local s = prongs.Size
		prongs.Size = s * (PRONGS / s.Y)
		prongs.CFrame = Mesh.along(origin, dir, 0)
	end
	-- the rope: bright thread segments, plus a soft freezing-blue halo of Beams between moving attachments
	local segs = {}
	for i = 1, SEGS do
		segs[i] = Common.part({
			Size = Vector3.new(THREAD, THREAD, 1),
			Color = el.Secondary,
			Transparency = 1,
		})
	end
	local anchor = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin) })
	local atts, beams = {}, {}
	for i = 1, SEGS + 1 do
		local a = Instance.new("Attachment")
		a.Parent = anchor
		atts[i] = a
	end
	for i = 1, SEGS do
		local b = Instance.new("Beam")
		b.Attachment0 = atts[i]
		b.Attachment1 = atts[i + 1]
		b.FaceCamera = true
		b.Segments = 1
		b.Width0, b.Width1 = HALO, HALO
		b.Texture = Common.Tex.Glow
		b.TextureMode = Enum.TextureMode.Stretch
		b.LightEmission = 0.6
		b.LightInfluence = 0.2
		b.Color = Common.seq(el.Light, el.Primary)
		b.Transparency = NumberSequence.new(0.5)
		b.Enabled = false
		b.Parent = anchor
		beams[i] = b
	end
	-- frost glitter and drops falling off the rope at three points
	for _, i in ipairs({ 3, 6, 9 }) do
		Common.emitter(atts[i], {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.5,
			Rate = 8 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -FK.G, 0),
			Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	end
	if lod >= 0.5 then
		Common.emitter(atts[5], Frost.glitterProps({ Rate = 10, Speed = NumberRange.new(0.3, 1.2) }))
	end
	budget:take("emitters", 7)
	ropes[head] = { segs = segs, anchor = anchor, atts = atts, beams = beams, prongs = prongs }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local t = os.clock()
	head.CFrame = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, t * 10)
	local r = ropes[head]
	if not r then
		return
	end
	if r.prongs then
		r.prongs.CFrame = Mesh.along(pos - facing * 0.3, facing, t * 4)
	end
	local tip = HookRig.tip(entry)
	local len = (pos - tip).Magnitude
	local pts = HookRig.rope(tip, pos, SEGS, math.min(len * 0.04, 0.9), 2, t * 9, 0.35)
	for i = 1, SEGS + 1 do
		r.atts[i].WorldPosition = pts[i]
	end
	for i, s in ipairs(r.segs) do
		local a, b = pts[i], pts[i + 1]
		local l = (b - a).Magnitude
		if l > 0.05 and len > 1.5 then
			s.Transparency = 0.1
			s.Size = Vector3.new(THREAD, THREAD, l + THREAD)
			s.CFrame = CFrame.lookAt((a + b) / 2, b)
			r.beams[i].Enabled = true
		else
			s.Transparency = 1
			r.beams[i].Enabled = false
		end
	end
end

function FreezeHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function FreezeHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local head = entry.core
		local r = ropes[head]
		ropes[head] = nil
		local at = HookRig.tip(entry)
		if r then
			for _, s in ipairs(r.segs) do
				s:Destroy()
			end
			r.anchor:Destroy()
			if r.prongs then
				Kit.removeInOrder({ r.prongs }, 0, "ice", { el = entry.el, color = FK.ICE, core = FK.FROST })
			end
		end
		head:Destroy()
		-- the rope snaps back into the palm in a spray of drops and frost
		Water.drops(at, 8, entry.el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(3, 8) })
		Frost.puff(at, 1, 1.2, nil)
	end)
end

-- ===== the catch and the drag =====

function FreezeHook.late(entry, data)
	HookRig.late(entry, data)
end

-- while the frozen body is dragged in: chips and frost spray scraped up behind it, a frost scar along its path
local function scrape(victim: Model, el, mine: boolean, time: number)
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local last = root.Position
	local t0 = os.clock()
	local nextMark = 0
	Kit.every(function()
		if not root.Parent or os.clock() - t0 > time then
			return false
		end
		local now = root.Position
		local moved = Vector3.new(now.X - last.X, 0, now.Z - last.Z)
		if moved.Magnitude > 0.6 then
			local back = -moved.Unit
			local feet = FR.ground(now, 8)
			local _, att =
				Common.anchor(CFrame.lookAt(feet + Vector3.yAxis * 0.4, feet + back + Vector3.yAxis * 0.6), 1.5)
			Frost.chips(att, Kit.budget.count(5, Kit.budget.lod(now, mine)), {
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(6, 12),
			})
			if os.clock() >= nextMark then
				nextMark = os.clock() + 0.12
				Kit.groundMark("frost", feet, Vector3.yAxis, 3, { el = el, life = 2.5 })
				Water.splash(feet + Vector3.yAxis * 0.5, 1, el, { Size = NumberSequence.new(2.2) })
			end
			last = now
		end
		return true
	end)
end

function FreezeHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	if data.fizzle then
		Water.drops(point, 10, el, { SpreadAngle = Vector2.new(180, 180) }, budget)
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		-- the water crashes over the body and freezes it (the crystals come with the Freeze status)
		Kit.starFlash(point, el.Core, 5, 2)
		Water.splash(point, 3, el, { Size = Common.nseq({ { 0, 2.4 }, { 1, 4 } }) }, budget)
		local ground, up = FR.ground(point, 8)
		Water.crown(ground, up, 4.5, el, { time = 0.35, tall = 1.1 })
		Frost.groundFlash(ground, up, 5)
		FR.overlay(data.victim, FK.OVERLAY)
		local _, spell = Common.element(data.spell)
		local kb = spell and spell.Knockback
		scrape(data.victim, el, mine, (kb and kb.PushTime or 1) + 0.2)
		Common.sound("ShardImpact", point)
	else
		FK.freezeSplash(point, normal, el, 0.8, budget)
	end
end

-- ===== the sliding frozen body bowls into someone (Forms/IceDrag.luau, SpellStep "bump") =====

function FreezeHook.bump(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	Kit.starFlash(point, FK.WHITE, 4, 2)
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Frost.chips(att, budget:take("particles", 16), { SpreadAngle = Vector2.new(180, 180) })
	Frost.streaks(point, 8, { spread = 180, budget = budget })
	Common.sound("ShardImpact", point)
	Common.shake(0.15, 0.15, point, 25)
	if el then
		Frost.puff(point, 2, 1.6, budget)
	end
end

-- ===== a struck body (the caught one, and those the frozen body bowls into) =====

function FreezeHook.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeHook
