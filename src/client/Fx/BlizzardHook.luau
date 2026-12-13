-- Blizzard Hook look (Epic wave 3, Frost + Hook + Wind: "Grabs a target and pulls them to you, made of Blizzard";
-- Strong Slow). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster) with
-- option Whiteout (the caught body is wrapped in its own small snowstorm for Whiteout.Time s that keeps slowing it
-- and whoever comes within Whiteout.Radius of it, Forms/Whiteout.luau). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Blizzard's palette and pieces (Fx/BlizzardKit.luau); its own shape: a
-- bright knot of wind-packed snow flung on a rope of whirling wind, and a little storm that clings to whoever it
-- catches. Readable from the showcase camera (pilot lesson): a big bright head, a rope with a wide soft halo.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardHook": the right arm drawn back at the shoulder, palm forward, the left hand circling
--            over it) a knot of snow whirled together in the right palm.
--   release  (the right arm whipped forward) a white star, a gust of driven snow.
--   flight   the head flies first: a white core in a pale blue glow with a wind ribbon spinning round it and snow
--            streaming off it; behind it the rope pays out from the palm, corkscrewing: a white thread in a wide
--            soft ice-blue halo with flakes blown off it.
--   catch    on a body: a white star, a gust ring round the victim, and the whiteout starts: a small whirl of
--            driving snow and wind ribbons round the body that goes wherever the body goes for Whiteout.Time s,
--            thin enough that the body always shows; anyone stepping into it flashes ice blue too.
--            On a wall or the floor: a puff of snow, and the rope comes back.
--   pull     the rope holds on while the victim is dragged in, then snaps back into the palm in a puff of snow.
--   hit      the body flashes ice blue (once a second), snow bursts off it, a crescent of wind past it.
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local HookRig = require(script.Parent.HookRig)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local BK = require(script.Parent.BlizzardKit)

local BlizzardHook = {}

local SEGS = 10 -- rope segments
local THREAD = 0.2 -- the white thread's thickness
local HALO = 1.8 -- the rope's soft halo width
local HEAD = 1.1 -- the head's size

-- ===== charge =====

function BlizzardHook.charge(data, windUp: number)
	return BK.palmCharge(data, windUp, { size = 0.9 })
end

-- ===== release =====

function BlizzardHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 2.6, 2, { pop = false })
	BK.gust(origin, dir, el, 0.8, budget)
	Common.sound("HookCast", origin)
	Common.sound("GustCast", origin)
end

-- ===== flight: the head on its rope =====

type Rope = { segs: { BasePart }, anchor: BasePart, atts: { Attachment }, beams: { Beam }, budget: any, swirl: any }
local ropes: { [BasePart]: Rope } = setmetatable({}, { __mode = "k" }) :: any

function BlizzardHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head = Common.part({ -- the bright core (Neon, small: the glow and the snow carry the size)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * HEAD,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = el.Core,
		Transparency = 0.1,
	})
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 3.4 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
		Rate = 40,
		LockedToPart = true,
	})
	local back = Instance.new("Attachment")
	back.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1))
	back.Parent = head
	Common.emitter(
		back,
		BK.snow(el, {
			Rate = 50 * math.max(lod, 0.4),
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(8, 18),
			Drag = 3,
		})
	)
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1)
	end
	-- the rope: white thread segments, plus a soft ice-blue halo of Beams between moving attachments
	local segs = {}
	for i = 1, SEGS do
		segs[i] = Common.part({
			Size = Vector3.new(THREAD, THREAD, 1),
			Color = el.Core,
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
		b.LightInfluence = 0.1
		b.Color = Common.seq(el.Secondary, el.Primary)
		b.Transparency = NumberSequence.new(0.5)
		b.Enabled = false
		b.Parent = anchor
		beams[i] = b
	end
	-- flakes blown off the rope at three points along it
	for _, i in ipairs({ 3, 6, 9 }) do
		Common.emitter(atts[i], BK.flakes(el, { Rate = 10 * math.max(lod, 0.4), Speed = NumberRange.new(2, 5) }))
	end
	budget:take("emitters", 6)
	ropes[head] = {
		segs = segs,
		anchor = anchor,
		atts = atts,
		beams = beams,
		budget = budget,
		swirl = Wind.vortex({ n = 2, color = el.Primary, life = 5 }),
	}
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local t = os.clock()
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	local r = ropes[head]
	if not r then
		return
	end
	r.swirl.update(pos - facing * 0.4, 1.4, 20, 0.6, 0)
	local tip = HookRig.tip(entry)
	local len = (pos - tip).Magnitude
	-- the rope corkscrews like a twist of wind
	local pts = HookRig.rope(tip, pos, SEGS, math.min(len * 0.05, 1.1), 3, t * 14, 1)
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

function BlizzardHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function BlizzardHook.stop(entry, data)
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
			r.swirl.stop()
		end
		head:Destroy()
		-- the rope snaps back into the palm in a puff of snow
		local _, att = Common.anchor(CFrame.new(at), 1.2)
		Common.burst(att, 8, BK.flakes(entry.el, { Speed = NumberRange.new(3, 7) }))
	end)
end

-- ===== the catch =====

-- the whiteout: a small storm that clings to the caught body (the server's Whiteout)
local function whiteout(victim: Model, el, spell, caster: Instance?, budget)
	local w = spell.Whiteout or { Time = 3.5, Radius = 5 }
	local root = Targets.root(victim)
	if not root then
		return
	end
	local untilT = os.clock() + w.Time
	BK.storm({
		el = el,
		center = function()
			local r = Targets.root(victim)
			if not r or not victim.Parent or os.clock() > untilT then
				return nil
			end
			return r.Position - Vector3.new(0, 2.6, 0)
		end,
		radius = math.min(w.Radius * 0.55, 3.2),
		height = 6,
		duration = w.Time,
		budget = budget,
		spokes = 3,
		ribbons = 2,
		mist = false,
		spin = 5,
		rate = 0.9,
	})
	-- anyone stepping into it flashes ice blue (once a second; the server slows them)
	Kit.every(function()
		local r = Targets.root(victim)
		if not r or os.clock() > untilT then
			return false
		end
		for _, body in ipairs(Targets.all()) do
			local br = body ~= caster and body ~= victim and Targets.root(body)
			if br and (br.Position - r.Position).Magnitude <= w.Radius then
				BK.overlay(body)
			end
		end
		return true
	end)
end

-- the server's BoltEnd after this screen already ended the hook (it may name the caught body only now)
function BlizzardHook.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and entry and not entry.whited and not data.fizzle then
		entry.whited = true
		local el, spell = Common.element(data.spell)
		BK.overlay(data.victim)
		whiteout(
			data.victim,
			el,
			spell or {},
			data.caster,
			Kit.budget.new(data.point, Kit.isMine(data.caster, data.victim))
		)
	end
end

function BlizzardHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		local _, att = Common.anchor(CFrame.new(point), 1.2)
		Common.burst(att, 8, BK.flakes(el, { Speed = NumberRange.new(3, 7) }))
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	-- (this screen's own hit test names no body: take the body right at the point; the server's BoltEnd confirms)
	local victim = data.victim or Wind.bodyAt(point, 3.5, data.caster)
	if victim then
		if entry then
			entry.victim = entry.victim or victim -- (HookRig.stop holds on to it while it is pulled in)
			entry.whited = true
		end
		local _, spell = Common.element(data.spell)
		Kit.starFlash(point, el.Core, 3, 2, { pop = false })
		local g = Kit.findGround(point + Vector3.new(0, 1, 0), Vector3.yAxis, 8)
		local ground = if g then g.position else point - Vector3.new(0, 3, 0)
		Wind.ring(Mesh.up(ground + Vector3.new(0, 0.5, 0), Vector3.yAxis), 0.8, 5, 0.25, el.Secondary, 0.2)
		BK.overlay(victim)
		whiteout(victim, el, spell or {}, data.caster, budget)
		Common.sound("GustCast", point)
	else
		-- a wall or the floor: a puff of snow and a gust off the surface
		BK.gust(point + normal * 0.5, normal, el, 0.8, budget)
	end
end

-- ===== a struck body =====

function BlizzardHook.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardHook
