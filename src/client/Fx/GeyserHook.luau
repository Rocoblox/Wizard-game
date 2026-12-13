-- Geyser Hook look (Epic wave 2, Fire + Water + Hook: "grabs a target and pulls them to you, made of Geyser"; Launch,
-- Burn). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option Splatter:
-- where it catches, boiling water bursts up round the victim and throws up those right next to them,
-- Forms/Splatter.luau). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe
-- (Fx/GeyserKit.luau), its own shape: a knot of boiling water with a white foam heart flung on a rope of water (a
-- bright white thread inside a wide water-blue halo, droplets falling off it), that wakes the ground under its catch.
-- Readable from the showcase camera (pilot lesson): the knot is big and bright, the rope has a wide soft halo.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserHook": the right arm drawn back at the shoulder, palm forward) a ball of water drawn up off
--            the floor into the palm, boiling, thin steam curling off, the heat glowing orange in it.
--   release  (the right arm whipped forward) a 2-frame star, a spray of droplets, a splash.
--   flight   the knot flies head first: a white foam heart in tumbling spray, a water-blue glow and orange heat in
--            it; behind it the rope pays out from the palm, wobbling: a bright thread in a wide soft halo, droplets
--            raining off it, thin steam at a few points.
--   catch    on a body: a star; boiling water bursts up out of the ground under and round the victim (a spout under
--            them, a ring of smaller spouts at the Splatter reach: those next to them are thrown up), a foam ring,
--            the ground soaked; the body flashes hot-water blue. On a wall or the floor: a splash, the rope returns.
--   pull     the rope holds while the victim is dragged in (they stop in front of the caster), then lets go and
--            snaps back into the palm in a spray of droplets.
--   hit      scalding water and steam off the body; it flashes hot-water blue (once a second at most).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local HookRig = require(script.Parent.HookRig)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GeyserKit)

local GeyserHook = {}

local SEGS = 10 -- rope segments
local THREAD = 0.22 -- the bright thread's thickness
local HALO = 1.9 -- the rope's soft halo width
local HEAD = 1 -- the white foam heart's size

-- ===== charge =====

function GeyserHook.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, { r1 = 1, wet = 3 })
end

-- ===== release =====

function GeyserHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Core, 2.8, 2)
	Water.drops(att, Kit.budget.count(12, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(20, 20),
		Speed = NumberRange.new(14, 26),
	})
	Water.splash(origin, 1, el, { Size = NumberSequence.new(2.4), Lifetime = NumberRange.new(0.25, 0.35) })
	Common.sound("HookCast", origin)
	Common.sound("SplashCast", origin)
end

-- ===== flight: the knot on its rope =====

type Rope = { segs: { BasePart }, anchor: BasePart, atts: { Attachment }, beams: { Beam }, budget: any }
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function GeyserHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head = Common.part({ -- the white foam heart (small Neon: the spray carries the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * HEAD,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.1,
	})
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter( -- tumbling spray round it
		att,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.4,
			Rate = 26,
			Speed = NumberRange.new(0.3, 1),
			Size = Common.nseq({ { 0, 1.8 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 0.7, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.24),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
		})
	)
	Common.emitter(att, { -- the water-blue glow carrying its size on the dark floor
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
	Common.emitter(att, GK.heatGlow({ LockedToPart = true, Rate = 14, Size = NumberSequence.new(1.8) }))
	Common.emitter(att, { -- droplets shed
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		Rate = 24 * lod,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -GK.G, 0),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.12 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1)
	end
	-- the rope: bright thread segments, plus a soft water-blue halo of Beams between moving attachments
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
	-- droplets raining off the rope at three points along it, and a thin breath of steam
	for _, i in ipairs({ 3, 6, 9 }) do
		Common.emitter(atts[i], {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.5,
			Rate = 10 * math.max(lod, 0.4),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -GK.G, 0),
			Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	end
	if lod >= 0.5 then
		Common.emitter(
			atts[5],
			GK.steam(el, {
				Rate = 5,
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 0.6 }, { 1, 1.6 } }),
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
	head.CFrame = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, t * 10)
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

function GeyserHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function GeyserHook.stop(entry, data)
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
		-- the rope snaps back into the palm in a spray of droplets
		Water.drops(at, 8, entry.el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(3, 8) })
	end)
end

-- ===== the catch =====

function GeyserHook.late(entry, data)
	HookRig.late(entry, data)
end

function GeyserHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Water.drops(point, 10, el, { SpreadAngle = Vector2.new(180, 180) }, budget)
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	local ground, up = FR.ground(point, 8)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 6
		-- boiling water bursts up under the victim, and in a ring round them (the server's Splatter reach)
		GK.spout(ground, up, el, 9, budget, { width = 2.2 })
		local rb = Kit.budget.new(ground, Kit.isMine(data.caster, data.victim))
		local speed = GK.v0(7)
		local rise = speed / GK.G
		local jobs, foams = {}, {}
		local n = if rb.lod >= 1 then 6 elseif rb.lod >= 0.5 then 4 else 3
		local a0 = math.random() * math.pi * 2
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2
			local p = ground + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.7
			local cf = GK.upFrame(p + up * 0.3, up)
			table.insert(jobs, { at = cf, n = 10 })
			table.insert(foams, { at = cf, n = 2 })
		end
		task.delay(0.06, function()
			Kit.emitMany(
				GK.waterStreak(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(6, 6),
					Speed = NumberRange.new(speed * 0.75, speed),
					Thick = 0.16,
					Lifetime = NumberRange.new(rise * 1.2, rise * 1.7),
				}),
				jobs,
				{ budget = rb, lanes = 2 }
			)
			Kit.emitMany(
				GK.foamGlow(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(3, 3),
					Speed = NumberRange.new(speed * 0.8, speed),
					Size = Common.nseq({ { 0, 1.4 }, { 1, 2 } }),
					Lifetime = NumberRange.new(rise * 0.9, rise * 1.05),
				}),
				foams,
				{ budget = rb, lanes = 2 }
			)
			Water.foamRing(ground, up, 1, radius, 0.45, el, 0.15)
		end)
		Water.wetGround(ground, up, radius * 1.6, 3, el)
		Kit.floorLight(ground, el.Light, radius * 2, 1.4, 0.5, { budget = budget })
		FR.overlay(data.victim, el.Primary)
		Common.sound("PillarRise", point)
	else
		-- a wall or the floor: a splash
		GK.splash(point + normal * 0.4, normal, el, 0.8, budget)
	end
end

-- ===== a struck body (the caught one, and those the burst throws up) =====

function GeyserHook.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserHook
