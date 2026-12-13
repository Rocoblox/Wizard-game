-- Glacier Hook look (Epic wave 3, Frost + Earth + Hook: "grabs a target and pulls them to you, made of Glacier";
-- Launch, Slow). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option
-- Splatter: where it catches, glacier spikes burst up round the victim and throw up those right next to them,
-- Forms/Splatter.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's palette and pieces
-- (Fx/GlacierKit.luau), its own shape: a three-pronged claw of glacier ice on a frozen line that makes the ground
-- erupt UNDER the body it catches.
-- Readable from the showcase camera (pilot lesson): the claw is big, with a soft pale glow; the line is a bright
-- thread inside a wide soft halo.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierHook": the right arm drawn back at the shoulder, palm forward) a shard of glacier ice forms
--            in the palm and grows, cold motes drawn in, a cold breath sinking off the hand.
--   release  (the arm whipped forward) a 2-frame star, a spray of ice chips, a frost puff.
--   flight   the claw flies prongs first: three blue-white glacier spikes splayed round a knot of ice, a pale glow
--            round it; behind it the frozen line pays out from the palm, wobbling: a bright thread in a wide soft
--            halo, ice chips falling off it.
--   catch    on a body: a star; glacier spikes burst out of the ground right under and round the victim (one tearing
--            up under them, a ring of smaller ones at the Splatter reach: those next to them are thrown up), rock and
--            dirt thrown up, frost spreading; the body flashes glacier blue. On a wall or the floor: it shatters.
--   pull     the line holds while the victim is dragged out of the ice to the caster, then lets go and snaps back
--            into the palm in a spray of ice chips. The spikes stand ~1 s, then burst.
--   hit      ice chips and frost burst off the body; it flashes glacier blue (once a second at most).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local HookRig = require(script.Parent.HookRig)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GlacierKit)

local GlacierHook = {}

local SEGS = 10 -- line segments
local THREAD = 0.2 -- the bright thread's thickness
local HALO = 1.8 -- the line's soft halo width
local PRONG = 2.2 -- studs, each prong of the claw
local HOLD = 1 -- seconds the spikes round the catch stand

-- ===== charge =====

function GlacierHook.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, { len = 1.3 })
end

-- ===== release =====

function GlacierHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Core, 2.8, 2)
	Frost.chips(att, Kit.budget.count(12, lod), {
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(12, 22),
	})
	Frost.puff(origin + dir * 0.5, 2, 0.8, nil)
	Common.sound("HookCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight: the claw on its line =====

type Rope = {
	segs: { BasePart },
	anchor: BasePart,
	atts: { Attachment },
	beams: { Beam },
	claw: { { c: any, rel: CFrame } },
}
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function GlacierHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head =
		Common.part({ Size = Vector3.one * 0.4, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	-- the claw: a knot of ice with three glacier prongs splayed forward (head frame: -Z = forward)
	local claw = {}
	local knot = Frost.crystal("IceChunk", CFrame.new(origin), 1.1, 1)
	if knot then
		Frost.flashIn(knot)
		table.insert(claw, { c = knot, rel = CFrame.new(0, 0, 0.2) * CFrame.Angles(math.pi / 2, 0, 0) })
	end
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		local splay = Vector3.new(math.cos(a) * 0.45, math.sin(a) * 0.45, -1).Unit
		local prong = Frost.crystal(if i == 2 then "CrystalSpireB" else "GlacierSpike", CFrame.new(origin), PRONG, 0.6)
		if prong then
			Frost.flashIn(prong)
			table.insert(claw, { c = prong, rel = Mesh.along(Vector3.new(0, 0, -0.1), splay, a) })
		end
	end
	task.delay(0.26, function()
		for _, p in ipairs(claw) do
			GK.settle(p.c)
		end
	end)
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(att, { -- a pale soft glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 18,
		Color = Common.seq(el.Secondary, el.Light),
		LightEmission = 0.7,
		Size = NumberSequence.new(4.2),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.5,
	})
	Common.emitter(att, { -- chips shed
		Texture = Common.Tex.Shard,
		Color = Common.seq(Frost.EDGE, Frost.ICE),
		LightEmission = 0.5,
		Rate = 20 * lod,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -24, 0),
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.1 } }),
		Rotation = NumberRange.new(0, 360),
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1)
	end
	-- the line: bright thread segments, plus a soft pale-blue halo of Beams between moving attachments
	local segs = {}
	for i = 1, SEGS do
		segs[i] = Common.part({
			Size = Vector3.new(THREAD, THREAD, 1),
			Color = el.Secondary,
			Material = Enum.Material.Neon,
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
		b.Color = Common.seq(el.Secondary, el.Primary)
		b.Transparency = NumberSequence.new(0.55)
		b.Enabled = false
		b.Parent = anchor
		beams[i] = b
	end
	-- ice chips falling off the line at three points along it
	for _, i in ipairs({ 3, 6, 9 }) do
		Common.emitter(atts[i], {
			Texture = Common.Tex.Shard,
			Color = Common.seq(Frost.EDGE, Frost.ICE),
			LightEmission = 0.5,
			Rate = 8 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -20, 0),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0.08 } }),
			Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	end
	budget:take("emitters", 5)
	ropes[head] = { segs = segs, anchor = anchor, atts = atts, beams = beams, claw = claw }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local t = os.clock()
	local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, t * 3)
	head.CFrame = cf
	local r = ropes[head]
	if not r then
		return
	end
	for _, p in ipairs(r.claw) do
		if p.c.part.Parent then
			p.c.setBase(cf * p.rel)
		end
	end
	local tip = HookRig.tip(entry)
	local len = (pos - tip).Magnitude
	local pts = HookRig.rope(tip, pos, SEGS, math.min(len * 0.035, 0.8), 2, t * 8, 0.3)
	for i = 1, SEGS + 1 do
		r.atts[i].WorldPosition = pts[i]
	end
	for i, s in ipairs(r.segs) do
		local a, b = pts[i], pts[i + 1]
		local l = (b - a).Magnitude
		if l > 0.05 and len > 1.5 then
			s.Transparency = 0.15
			s.Size = Vector3.new(THREAD, THREAD, l + THREAD)
			s.CFrame = CFrame.lookAt((a + b) / 2, b)
			r.beams[i].Enabled = true
		else
			s.Transparency = 1
			r.beams[i].Enabled = false
		end
	end
end

function GlacierHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function GlacierHook.stop(entry, data)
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
			for _, p in ipairs(r.claw) do
				p.c.part:Destroy()
			end
			r.anchor:Destroy()
		end
		head:Destroy()
		-- the line snaps back into the palm in a spray of ice chips
		local _, att = Common.anchor(CFrame.new(at), 1.2)
		Frost.chips(att, 8, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(3, 8) })
	end)
end

-- ===== the catch =====

function GlacierHook.late(entry, data)
	HookRig.late(entry, data)
end

function GlacierHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	if data.fizzle then
		Frost.shatter(point, normal, 3, 0.4, 14)
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	if not data.victim then
		-- a wall or the floor: the claw shatters
		Kit.starFlash(point + normal * 0.5, el.Core, 3, 2)
		Frost.shatter(point + normal * 0.4, normal, 4, 0.5, 16)
		Frost.puff(point + normal * 0.5, 2, 1.2, budget)
		return
	end
	if entry then
		HookRig.late(entry, data)
	end
	local ground, up = FR.ground(point, 8)
	local _, spell = Common.element(data.spell)
	local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 6
	-- glacier spikes burst out of the ground right under the victim, and a ring of smaller ones round them
	Frost.groundFlash(ground, up, 6)
	Kit.starFlash(ground + up * 2, el.Core, 6, 2)
	local made = {}
	local under = GK.cluster(ground, up, { el = el, budget = budget, len = 5.5, n = 3, size = 1.3 })
	for _, c in ipairs(under) do
		table.insert(made, c)
	end
	Kit.afterFrames(2, function()
		local n = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 3
		local a0 = math.random() * math.pi * 2
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2
			local out = Frost.outDir(up, a)
			local g, gn = Frost.groundUnder(ground + out * radius * 0.7 + up * 4, nil, 10)
			local e = math.rad(58 + math.random() * 14)
			local c = GK.spike(
				if i % 2 == 0 then "CrystalShardC" else "CrystalSpireB",
				Mesh.along(g - gn * 0.5, (out * math.cos(e) + gn * math.sin(e)).Unit, math.random() * 6.28),
				2.6 + math.random() * 1.2,
				if i % 2 == 0 then 1.3 else 0.9
			)
			if c then
				table.insert(made, c)
			end
		end
	end)
	Kit.groundMark("frost", ground, up, radius * 2, { el = el, life = HOLD + 2, budget = budget })
	Kit.floorLight(ground, el.Light, radius * 2, 1.4, 0.5, { budget = budget })
	FR.overlay(data.victim, el.Primary)
	Common.sound("PillarRise", point)
	GK.release(made, HOLD, el, ground, mine)
end

-- ===== a struck body (the caught one, and those the spikes throw up) =====

function GlacierHook.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierHook
