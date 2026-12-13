-- Crystal Shock Hook look (Epic wave 2, Frost + Hook + Lightning: "Grabs a target and pulls them to you, made of
-- Crystal Shock"; Slow, Shock). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the
-- caster) with option Crystals (Forms/ShockCrystals.luau, Shape "body": shock crystals grow out of the caught body;
-- anyone else who touches that body is shocked). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal
-- Shock's palette and pieces (Fx/CrystalShockKit.luau), its own shape: a three-pronged claw of real quartz ice on a
-- frozen line that crackles with current.
-- Readable from the showcase camera (pilot lesson): the claw is big, the line has a wide soft blue-white halo.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockHook": the right arm drawn back at the shoulder, palm forward, the left hand out)
--            a quartz point with two small crystals grows on the palm; current crawls up the forearm.
--   release  (the right arm whipped forward) a white and a gold star, sparks, a crack.
--   flight   the claw flies prongs first: three ice crystals splayed round a white-hot spark, current running up
--            inside them; behind it the line pays out from the palm, wobbling: a thin pale-ice thread inside a wide
--            soft blue-white halo, arcs running along it and glitter falling off it.
--   catch    on a body: a white + gold star, an electric ring, chips; the body flashes electric blue and crystals
--            grow out of its shoulders and back (the server's Crystals), current snapping out of them to arm's length
--            round it while it is dragged in and for a few seconds after. On a wall or the floor: a smaller burst.
--   pull     the line holds on while the victim is dragged in (they stop in front of the caster), then lets go and
--            snaps back into the palm with a spark.
--   hit      the body flashes electric blue with current crawling over it (once a second at most), ice chips.
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, crystals /
-- touch (SpellStep from Forms/ShockCrystals), hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local HookRig = require(script.Parent.HookRig)
local CSK = require(script.Parent.CrystalShockKit)

local CrystalShockHook = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC
local SEGS = 10 -- line segments
local THREAD = 0.32 -- the ice thread's thickness (review 2026-12-10: bigger, read at ~25 studs)
local HALO = 2.8 -- the line's soft halo width
local PRONG = 3.2 -- each claw crystal's length
-- the claw's three prongs, in the head's frame (-Z forward): splayed forward and out
local PRONGS = {
	Vector3.new(0, 0.55, -1),
	Vector3.new(0.5, -0.3, -1),
	Vector3.new(-0.5, -0.3, -1),
}

-- ===== charge =====

function CrystalShockHook.charge(data, windUp: number)
	return CSK.palmCharge(data, windUp, { length = 0.85, side = 2 })
end

-- ===== release =====

function CrystalShockHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, WHITE, 2.2, 2, { pop = false })
	Kit.starFlash(origin, el.Secondary, 3, 2)
	Kit.sparks(origin, 8, { el = el, core = WHITE, color = el.Secondary, dir = dir, spread = 30, budget = budget })
	Common.sound("HookCast", origin)
	Common.sound("ZapCharge", origin)
end

-- ===== flight: the claw on its line =====

type Rope = {
	segs: { BasePart },
	anchor: BasePart,
	atts: { Attachment },
	beams: { Beam },
	prongs: { any },
	budget: any,
}
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function CrystalShockHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head =
		Common.part({ Size = Vector3.one * 0.3, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(att, { -- the white-hot spark where the prongs meet
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 2.6 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.05, 0.07),
		Rate = 50,
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 90),
		LockedToPart = true,
	})
	Common.emitter(att, { -- a soft cold glow round the claw
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(5.5),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 25,
		Speed = NumberRange.new(0),
		LockedToPart = true,
		ZOffset = -1,
	})
	if lod > 0.3 then
		Common.light(head, el.Light, 16, 1.6)
	end
	local prongs = {}
	for i, d in ipairs(PRONGS) do
		local w = head.CFrame:VectorToWorldSpace(d.Unit)
		local c = CSK.crystal(origin, w, PRONG, 1.1)
		if c then
			Frost.flashIn(c)
			prongs[i] = c
		end
	end
	-- the line: ice thread segments, plus a soft blue-white halo of Beams between moving attachments
	local segs = {}
	for i = 1, SEGS do
		segs[i] = Common.part({
			Size = Vector3.new(THREAD, THREAD, 1),
			Color = WHITE:Lerp(ARC, 0.4),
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
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Color = Common.seq(WHITE, ARC)
		b.Transparency = NumberSequence.new(0.35)
		b.Enabled = false
		b.Parent = anchor
		beams[i] = b
	end
	for _, i in ipairs({ 4, 8 }) do -- glitter falling off the line
		Common.emitter(
			atts[i],
			Frost.glitterProps({
				Rate = 10 * math.max(lod, 0.4),
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, -6, 0),
				Lifetime = NumberRange.new(0.3, 0.5),
			})
		)
	end
	budget:take("emitters", 4)
	ropes[head] = { segs = segs, anchor = anchor, atts = atts, beams = beams, prongs = prongs, budget = budget }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local t = os.clock()
	local f = if facing.Magnitude > 1e-3 then facing.Unit else Vector3.zAxis
	head.CFrame = CFrame.lookAt(pos, pos + f)
	local r = ropes[head]
	if not r then
		return
	end
	for i, d in ipairs(PRONGS) do
		local c = r.prongs[i]
		if c and c.part.Parent then
			local w = head.CFrame:VectorToWorldSpace(d.Unit)
			c.setBase(Mesh.along(pos - f * 0.4, w, i * 2 + t * 3))
		end
	end
	local tip = HookRig.tip(entry)
	local len = (pos - tip).Magnitude
	local pts = HookRig.rope(tip, pos, SEGS, math.min(len * 0.035, 0.8), 2, t * 9, 0.3)
	for i = 1, SEGS + 1 do
		r.atts[i].WorldPosition = pts[i]
	end
	for i, s in ipairs(r.segs) do
		local a, b = pts[i], pts[i + 1]
		local l = (b - a).Magnitude
		if l > 0.05 and len > 1.5 then
			s.Transparency = 0.05
			s.Size = Vector3.new(THREAD, THREAD, l + THREAD)
			s.CFrame = CFrame.lookAt((a + b) / 2, b)
			r.beams[i].Enabled = true
		else
			s.Transparency = 1
			r.beams[i].Enabled = false
		end
	end
	-- current running along the line, and up inside a prong now and then
	if t >= (entry.nextArc or 0) and len > 2 then
		entry.nextArc = t + 0.05 + math.random() * 0.05
		local i = math.random(1, SEGS - 1)
		local a, b = pts[i], pts[math.min(i + 2, SEGS + 1)]
		Common.arc(a, b, WHITE, 0.07, 0.06, nil, 3)
		Common.arc(a, b, ARC, 0.22, 0.06, nil, 3)
		local c = r.prongs[math.random(1, #PRONGS)]
		if c and math.random() < 0.5 then
			CSK.current(c, nil, false)
		end
	end
end

function CrystalShockHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function CrystalShockHook.stop(entry, data)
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
			for _, c in pairs(r.prongs) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
			r.anchor:Destroy()
		end
		head:Destroy()
		-- the line snaps back into the palm with a spark
		Shock.spark(at, 1.4, 2, ARC)
		local _, att = Common.anchor(CFrame.new(at), 1)
		Frost.chips(att, 5, { Speed = NumberRange.new(3, 7) })
	end)
end

-- ===== the catch =====

function CrystalShockHook.late(entry, data)
	HookRig.late(entry, data)
end

function CrystalShockHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Shock.spark(point, 1.5, 2, ARC)
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		CSK.burst(point, normal, el, 0.9, budget)
		CSK.overlay(data.victim, el)
	else
		CSK.burst(point, normal, el, 0.6, budget)
	end
end

-- ===== the crystals on the caught body, a struck body =====

CrystalShockHook.crystals = CSK.field
CrystalShockHook.touch = CSK.touch

function CrystalShockHook.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockHook
