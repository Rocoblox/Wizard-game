-- Prism Hook look (Epic wave 4, Frost + Light + Hook: "grabs a target and pulls them to you, made of Prism"; Slow,
-- Heal). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6) + option Splatter (Forms/Splatter.luau: the catch hits
-- everyone else within Splatter.Radius of the caught body). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md).
-- Prism's palette and recipe (Fx/PrismKit.luau), its own shape: a hooked shard of clear ice flung on a thread of
-- light. Readable from the showcase camera (pilot lesson): the head is big and bright, the thread has a wide halo.
--
-- In plain words, phase by phase:
--   charge   (pose "PrismHook": the right arm drawn back, whipped forward) a clear crystal grows in the palm out of
--            light motes drawn into it.
--   release  a small white-gold star, glints.
--   flight   the head: two clear crystals set in a hook (one long point, one short barb) round a white-hot spark;
--            behind it the thread of light pays out from the palm, wobbling: a white core, an ice-cyan rim, a wide
--            soft halo, glints sliding along it.
--   catch    on a body: the shard shatters with a white star and its light bursts out in splinters: short thin
--            rays fanning out all round the caught body to the reach (the new behaviour; whoever else is in it is
--            hit), ice chips; the thread holds while the body is pulled in, then snaps back into the palm.
--            On a wall / the floor: a star, the shard shatters, the thread returns.
--   hit      the body flashes ice blue (once a second), a white star, glints and ice chips.
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / late / impact, hit.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local FR = require(script.Parent.FireReactions)
local PK = require(script.Parent.PrismKit)

local PrismHook = {}

local SEGS = 10 -- thread segments
local HEAD = 2.4 -- studs long, the hooked shard

-- ===== charge =====

function PrismHook.charge(data, windUp: number)
	return PK.charge(data, windUp, {
		point = function(ch: Model): Vector3?
			return FR.palm(ch, data.spell, 0.6)
		end,
		length = 1.3,
	})
end

-- ===== release =====

function PrismHook.muzzle(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Secondary, 2.8, 2, { pop = false })
	Radiance.glints(origin, 5, el, { lod = lod, speed = { 6, 12 } })
	Common.sound("HookCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight: the head on its thread =====

type Thread = {
	anchor: BasePart,
	atts: { Attachment },
	beams: { Beam },
	point: any?,
	barb: any?,
	glide: ParticleEmitter?,
}
local threads: { [BasePart]: Thread } = setmetatable({}, { __mode = "k" }) :: any

function PrismHook.make(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local lod = budget.lod
	local head = Common.part({ -- the white-hot spark the shard is set round (small Neon)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.6,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = PK.WHITE,
	})
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(att, { -- the soft glow carrying its size on the dark floor
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(PK.WHITE, el.Primary),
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
	-- the hooked shard: a long clear point forward, a short barb raked back
	local point = PK.crystal(Mesh.along(origin, dir, 0), HEAD, 1)
	local barb = PK.crystal(Mesh.along(origin, -dir, 0), HEAD * 0.5, 0.9)
	PK.flashIn(point)
	PK.flashIn(barb)
	-- the thread of light: a white core, an ice-cyan rim, a wide soft halo, on moving attachments
	local anchor = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin) })
	local atts, beams = {}, {}
	for i = 1, SEGS + 1 do
		local a = Instance.new("Attachment")
		a.Parent = anchor
		atts[i] = a
	end
	for i = 1, SEGS do
		for _, b in
			ipairs(
				Kit.beam(
					atts[i],
					atts[i + 1],
					{ core = PK.WHITE, color = el.Primary, width = 0.16, halo = 7, alpha = 0.1 }
				)
			)
		do
			b.Enabled = false
			table.insert(beams, b)
		end
	end
	-- glints sliding along it
	local glide = Common.emitter(atts[6], {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(PK.WHITE, el.Secondary),
		LightEmission = 1,
		Rate = 10 * math.max(lod, 0.4),
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.45 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.2, 0.35),
	})
	budget:take("emitters", 3)
	threads[head] = { anchor = anchor, atts = atts, beams = beams, point = point, barb = barb, glide = glide }
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local t = os.clock()
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	local r = threads[head]
	if not r then
		return
	end
	if r.point and r.point.part.Parent then
		r.point.setBase(Mesh.along(pos - facing * 0.3, facing, t * 6))
	end
	if r.barb and r.barb.part.Parent then
		local back = (-facing + Vector3.yAxis * 0.9).Unit
		r.barb.setBase(Mesh.along(pos + facing * 0.4, back, t * 6))
	end
	local tip = HookRig.tip(entry)
	local len = (pos - tip).Magnitude
	local pts = HookRig.rope(tip, pos, SEGS, math.min(len * 0.03, 0.7), 2, t * 9, 0.35)
	for i = 1, SEGS + 1 do
		r.atts[i].WorldPosition = pts[i]
	end
	local on = len > 1.5
	for _, b in ipairs(r.beams) do
		b.Enabled = on
	end
end

function PrismHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

local function breakShard(r: Thread?, el)
	if not r then
		return
	end
	local parts = {}
	for _, c in ipairs({ r.point, r.barb }) do
		if c and c.part.Parent then
			table.insert(parts, c.part)
		end
	end
	if #parts > 0 then
		Kit.removeInOrder(parts, 0.02, "ice", { el = el, color = PK.ICE, core = PK.EDGE })
	end
	r.point, r.barb = nil, nil
end

function PrismHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local head = entry.core
		local r = threads[head]
		threads[head] = nil
		local at = HookRig.tip(entry)
		if r then
			breakShard(r, entry.el)
			Kit.fade(r.beams, 0.1)
			if r.glide then
				r.glide.Enabled = false
			end
			Common.cleanup(r.anchor, 0.5)
		end
		head:Destroy()
		-- the thread snaps back into the palm: a small star and glints
		Kit.starFlash(at, entry.el.Secondary, 1.6, 2, { pop = false, streak = false })
		Radiance.glints(at, 4, entry.el, { speed = { 3, 6 } })
	end)
end

-- ===== the catch =====

function PrismHook.late(entry, data)
	HookRig.late(entry, data)
end

function PrismHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local r = entry and entry.core and threads[entry.core]
	if data.fizzle then
		Radiance.motes(point, 8, el, { budget = budget })
		return
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	breakShard(r, el)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		FR.overlay(data.victim, PK.OVERLAY)
		-- the shard shatters and its light bursts out in splinters all round the caught body (the Splatter's reach)
		local _, spell = Common.element(data.spell)
		local reach = (spell and spell.Splatter and spell.Splatter.Radius) or 7
		Radiance.flare(point, el, 6, { budget = budget, frames = 2 })
		local n = if budget.lod >= 0.5 then 8 else 5
		local a0 = math.random() * math.pi * 2
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2 + (math.random() - 0.5) * 0.3
			local d = Vector3.new(math.cos(a), (math.random() - 0.4) * 0.35, math.sin(a)).Unit
			local col = PK.fanColor(i, n)
			local from = point + d * 0.8
			local ray = PK.ray(from, from, col, { width = 0.12, halo = 3, fringe = false, time = 0.18, fadeTime = 0.1 })
			Kit.afterFrames(1, function()
				ray.set(from, point + d * reach)
			end)
		end
		PK.shatter(point, 6, 0.6, el, budget)
		Common.sound("BeamFire", point)
	else
		Kit.starFlash(point + normal * 0.3, PK.WHITE, 3.5, 2)
		PK.shatter(point + normal * 0.4, 5, 0.6, el, budget)
		if normal.Y > 0.6 then
			Kit.groundMark("frost", point, normal, 3, { el = el, life = 2, budget = budget })
		end
	end
end

-- ===== a struck body (the caught one, and those the splinters hit) =====

function PrismHook.hit(point: Vector3, el, data)
	PK.hit(point, el, data)
end

return PrismHook
