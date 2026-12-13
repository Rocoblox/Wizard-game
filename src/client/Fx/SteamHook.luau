-- Steam Hook look (Epic wave 1, Fire + Frost + Hook: "Grabs a target and pulls them to you, made of Steam"; Burn,
-- Blind). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option
-- Splatter: when it catches, the steam knot bursts and scalds those right next to the victim, Forms/Splatter.luau).
-- Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe (Fx/SteamKit.luau), its own
-- shape: a knot of pressurised steam with a white-hot heart flung on a hissing rope of steam (a hot white thread
-- inside a soft white halo, vapour boiling off it), that bursts like a valve on whoever it catches.
-- Readable from the showcase camera (pilot lesson): the head is big and bright, the rope has a wide soft halo.
-- Review 2026-12-10: the cast threw a big white cloud over the targets. Steam must be see-through and never hide
-- players: the knot is a white-hot heart in a big orange heat glow with only a thin vapour skin, and the catch is a
-- small burst (star, heat flash, a ring of hissing jets) instead of a cloud.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamHook": the right arm drawn back at the shoulder, palm forward, the left hand feeding frost
--            into it) fire in the right palm, frost from the left fingers, a knot of steam swelling and hissing.
--   release  (the right arm whipped forward) a 2-frame star, a cone of vapour, a hiss.
--   flight   the knot flies head first: a white-hot heart glowing orange through a dense ball of rolling vapour, jets
--            spitting off it; behind it the rope pays out from the palm, wobbling: a hot white thread in a wide soft
--            halo with vapour boiling off along it and droplets falling.
--   catch    on a body: the knot bursts like a valve: a white star and heat flash, a puff of steam, a ring of jets
--            hissing out round the victim (the server's Splatter: those next to them are scalded), the ground wet;
--            the body flashes the heat orange. On a wall or the floor: a smaller burst, and the rope comes back.
--   pull     the rope holds on while the victim is dragged in (they stop in front of the caster), then lets go and
--            snaps back into the palm in a puff of steam.
--   hit      steam bursting off the body, which flashes the heat orange (once a second at most).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local HookRig = require(script.Parent.HookRig)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SteamKit)

local SteamHook = {}

local SEGS = 10 -- rope segments
local THREAD = 0.2 -- the hot thread's thickness
local HALO = 1.8 -- the rope's soft halo width
local HEAD = 1.1 -- the white-hot heart's size

-- ===== charge =====

function SteamHook.charge(data, windUp: number)
	return SK.palmCharge(data, windUp, { size = 0.9, whistle = 8 })
end

-- ===== release =====

function SteamHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Kit.starFlash(origin, el.Light, 2.6, 2)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		SK.vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(12, 20),
			Drag = 5,
			Size = Common.nseq({ { 0, 0.7 }, { 1, 1.8 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
		})
	)
	Common.sound("HookCast", origin)
	Common.sound("CloudCast", origin)
end

-- ===== flight: the knot on its rope =====

type Rope = { segs: { BasePart }, anchor: BasePart, atts: { Attachment }, beams: { Beam }, budget: any }
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function SteamHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head = Common.part({ -- the white-hot heart (Neon, small: the vapour carries the body)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * HEAD,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.15,
	})
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter( -- a thin skin of rolling vapour round it (the heat glow carries the size)
		att,
		SK.vapour(el, {
			LockedToPart = true,
			Rate = 26,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.25 }, { 0.7, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-160, 160),
			Lifetime = NumberRange.new(0.25, 0.35),
		})
	)
	SK.heatGlow(att, el, 4, 22, true)
	Common.emitter(att, SK.droplets(el, { Rate = 20 * lod }))
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1)
	end
	-- the rope: hot thread segments, plus a soft white halo of Beams between moving attachments
	local segs = {}
	for i = 1, SEGS do
		segs[i] = Common.part({
			Size = Vector3.new(THREAD, THREAD, 1),
			Color = el.Light,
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
		b.LightEmission = 0.5
		b.LightInfluence = 0.2
		b.Color = Common.seq(el.Core, el.Secondary)
		b.Transparency = NumberSequence.new(0.55)
		b.Enabled = false
		b.Parent = anchor
		beams[i] = b
	end
	-- vapour boiling off the rope at three points along it
	for _, i in ipairs({ 3, 6, 9 }) do
		Common.emitter(
			atts[i],
			SK.vapour(el, {
				Rate = 6 * math.max(lod, 0.4),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 1.5 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
	end
	budget:take("emitters", 6)
	ropes[head] = { segs = segs, anchor = anchor, atts = atts, beams = beams, budget = budget }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local t = os.clock()
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	head.Size = Vector3.one * HEAD * (1 + math.sin(t * 35) * 0.1)
	local r = ropes[head]
	if not r then
		return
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
			s.Transparency = 0.15
			s.Size = Vector3.new(THREAD, THREAD, l + THREAD)
			s.CFrame = CFrame.lookAt((a + b) / 2, b)
			r.beams[i].Enabled = true
		else
			s.Transparency = 1
			r.beams[i].Enabled = false
		end
	end
	-- a jet hissing off the knot now and then
	if t >= (entry.nextJet or 0) then
		entry.nextJet = t + 0.14 + math.random() * 0.06
		local out = (SK.randomUnit() - facing * 0.5).Unit
		SK.jet(pos, out, entry.el, 0.6, r.budget.lod)
	end
end

function SteamHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function SteamHook.stop(entry, data)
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
		end
		head:Destroy()
		-- the rope snaps back into the palm in a puff of steam
		Kit.flipBurst(
			at,
			"SmokeRoll",
			3,
			SK.vapour(entry.el, {
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 1.6 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
			})
		)
	end)
end

-- ===== the catch =====

function SteamHook.late(entry, data)
	HookRig.late(entry, data)
end

function SteamHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.flipBurst(
			point,
			"SmokeRoll",
			3,
			SK.vapour(el, {
				Speed = NumberRange.new(2, 4),
				SpreadAngle = Vector2.new(180, 180),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
			}),
			{ budget = budget }
		)
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	local ground = FR.ground(point, 8)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		-- the valve bursts: the server's Splatter scalds those right next to the victim
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 6
		SK.pop(point, normal, el, math.min(radius, 4), budget) -- small on screen: the jets show the reach
		local ring = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 3
		local a0 = math.random() * math.pi * 2
		for i = 1, ring do
			local a = a0 + i / ring * math.pi * 2
			SK.jet(ground + Vector3.yAxis * 1, Vector3.new(math.cos(a), 0.15, math.sin(a)).Unit, el, 1.3, budget.lod)
		end
		Kit.floorLight(ground, el.Light, radius * 2, 1.4, 0.5, { budget = budget })
		FR.overlay(data.victim, el.Primary)
		Common.sound("OrbImpact", point)
	else
		-- a wall or the floor: a smaller burst
		SK.pop(point + normal * 0.5, normal, el, 3.5, budget)
	end
end

-- ===== a struck body (the caught one, and those the burst scalds) =====

function SteamHook.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamHook
