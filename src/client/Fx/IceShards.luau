-- Ice Shards look (Frost alone, Bolt, Source RightHand; VFX overhaul phase C, frost reel look:
-- Docs/VfxReference/frost_breakdown.md). No wand: the shards form in the open right palm and are flung in a fan
-- (CastPose "Shards": a sideways fan throw).
--
-- In plain words, phase by phase:
--   charge   cold motes are pulled into the palm, a breath of mist sinks off it, then three small solid crystals
--            pop in on the palm under a little star flash (white, cooling to cyan) and grow, fanned out.
--   release  a star flash at the hand, a razor ring snapping out, lavender speed streaks thrown forward in a fan,
--            a puff of frost mist; the palm crystals are gone on the same frame (the shards take over).
--   flight   each shard is a solid crystal (CrystalShardC with its baked bright edges) that flashes white on
--            frame one and cools to cyan, spinning, with a thin white-to-lavender streak and a wisp of mist.
--   impact   a 2-frame star, lavender streaks glancing off, chips and a mist puff; in the ground or a wall the
--            shard sticks in with a few small crystals cracking out round it on a frost mark, under a short floor
--            light; on a body the struck body flashes frost blue and a crown of splinters pops off it.
--            ~1 s later the crystals glow white and pop one by one under mist (Kit.removeInOrder).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local IceShards = {}

local WHITE, EDGE = Frost.WHITE, Frost.EDGE
local LENGTH = 3.6 -- studs, one flying shard (reads at the ~25-stud showcase distance)
local WIDE = 2.4 -- CrystalShardC is a thin needle; this makes it ~0.9 thick
local HOLD = 1.0 -- seconds the stuck crystals stand before they pop

local flying: { [BasePart]: Frost.Crystal } = setmetatable({}, { __mode = "k" }) :: any
local sheaths: { [BasePart]: { Beam } } = setmetatable({}, { __mode = "k" }) :: any

-- the middle shard of the fan (seq ends in 2) draws the shared bits (muzzle, floor light); a single bolt too
local function isLead(data): boolean
	local seq = data and data.seq
	return type(seq) ~= "number" or seq < 10 or seq % 10 == 2
end

-- ===== charge: three crystals forming in the palm =====

function IceShards.charge(data, windUp: number)
	local pieces = {}
	for i = -1, 1 do
		table.insert(pieces, {
			name = "CrystalShardC",
			rel = CFrame.new(i * 0.12, -0.15, 0) * CFrame.Angles(0, 0, -i * 0.3),
			length = 1.1 - math.abs(i) * 0.2,
			wide = 1.5,
		})
	end
	return Frost.palmCharge(data, windUp, {
		pieces = pieces,
		alongAim = true,
		formAt = 0.3,
		grow = function(k)
			return 0.55 + 0.45 * k
		end,
	})
end

-- ===== release =====

function IceShards.muzzle(origin: Vector3, dir: Vector3, el, data)
	if not isLead(data) then
		return
	end
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 6, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.4, 3, 0.4),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.14,
		hold = 0,
		color = EDGE,
		alpha = { 0, 1 },
	})
	Frost.streaks(origin, 16, { dir = dir, spread = 22, speed = { 45, 80 }, life = { 0.1, 0.2 }, budget = budget })
	Frost.puff(origin, 3, 0.8, budget, { Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(0.5, 0.7) })
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

function IceShards.make(origin: Vector3, dir: Vector3, el, data)
	local core =
		Common.part({ Size = Vector3.one * 0.3, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local c = Frost.crystal("CrystalShardC", Mesh.along(origin - dir * LENGTH * 0.5, dir, 0), LENGTH, WIDE)
	if c then
		Frost.flashIn(c)
		flying[core] = c
	end
	-- the glow sheath (white-hot line, cyan rim, soft halo: reads far away), a long white-to-lavender frost trail,
	-- frost mist, glints
	sheaths[core] = Frost.sheath(core, LENGTH * 1.05, 0.34, el, 0.1)
	local tr = Frost.trail(core, 0.8, 0.3, 0.05)
	tr.Brightness = 2.5
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0, LENGTH * 0.4)
	att.Parent = core
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	Common.emitter(
		att,
		Frost.mist({
			Rate = math.floor(22 * lod + 0.5),
			LightEmission = 0.4,
			Size = Common.nseq({ { 0, 0.9 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.8),
			Lifetime = NumberRange.new(0.35, 0.55),
		})
	)
	Common.emitter(att, Frost.glitterProps({ Rate = math.floor(10 * lod + 0.5), Lifetime = NumberRange.new(0.3, 0.5) }))
	return core
end

function IceShards.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.spin = (entry.spin or 0) + dt * 10
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir)
	local c = flying[entry.core]
	if c then
		c.setBase(Mesh.along(pos - dir * LENGTH * 0.5, dir, entry.spin))
	end
end

function IceShards.stop(entry, _data)
	local core = entry.core
	local c = flying[core]
	if c then
		flying[core] = nil
		c.part:Destroy() -- the impact puts a stuck one in its place (or the hit flash covers it)
	end
	local sh = sheaths[core]
	if sh then
		sheaths[core] = nil
		Kit.fade(sh, 0.1)
	end
	for _, d in ipairs(core:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			d.Enabled = false
		end
	end
	Common.cleanup(core, 0.6)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Primary)
	end
end

function IceShards.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

function IceShards.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local dir: Vector3 = (entry and entry.dir) or -normal
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)

	if data.fizzle then -- out of range: the shard glints white and breaks into a puff
		Kit.starFlash(point, EDGE, 3, 2, { streak = false, pop = false })
		Frost.shatter(point, dir, 3, 0.5, 12)
		Frost.puff(point, 2, 1, budget)
		return
	end

	-- f0: the hit star; f1: lavender streaks glancing off, chips, mist
	Kit.starFlash(point + normal * 0.3, el.Primary, 7.5, 3)
	local out = (normal - dir * 0.3).Unit
	Frost.shatter(point + out * 0.3, out, 4, 0.7, 18)
	Frost.afterFrames(1, function()
		Frost.streaks(point, 20, { dir = out, spread = 60, speed = { 40, 75 }, life = { 0.12, 0.25 }, budget = budget })
		local _, att = Common.anchor(CFrame.lookAt(point, point + out), 1.5)
		Frost.chips(att, budget:take("particles", 12), { SpreadAngle = Vector2.new(60, 60) })
		Frost.puff(point, 3, 1.3, budget)
	end)
	Common.sound("ShardImpact", point)

	local crystals: { Frost.Crystal } = {}
	if data.victim then
		overlay(entry, data, el)
		-- a crown of splinters pops off the body where it struck, then shatters at once
		for i = 1, 5 do
			local d = (out + Frost.outDir(out, i * 1.26) * 0.9).Unit
			local c = Frost.crystal("CrystalShardC", Mesh.along(point - d * 0.1, d, math.random() * 6), 1.5, 1.6)
			if c then
				Frost.grow(c)
				table.insert(crystals, c)
			end
		end
		task.delay(0.3, function()
			Frost.popInOrder(crystals, 0.03, el, budget, 0.08)
		end)
		return
	end

	-- in a surface: the shard sticks in, a few small crystals crack out round it on a frost mark
	local stuck = Frost.crystal("CrystalShardC", Mesh.along(point + dir * 0.7, -dir, math.random() * 6), LENGTH, WIDE)
	if stuck then
		Frost.flashIn(stuck)
		table.insert(crystals, stuck)
	end
	for i = 1, 4 do
		local a = i * 1.6 + math.random() * 0.6
		local d = (normal + Frost.outDir(normal, a) * (0.6 + math.random() * 0.5)).Unit
		local base = point + Frost.outDir(normal, a) * (0.2 + math.random() * 0.3) - normal * 0.15
		local c = Frost.crystal("CrystalShardC", Mesh.along(base, d, math.random() * 6), 1 + math.random() * 0.7, 1.6)
		if c then
			Frost.afterFrames(1 + (i % 2), function()
				Frost.grow(c)
			end)
			table.insert(crystals, c)
		end
	end
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.05, normal),
		scale = Vector3.new(0.6, 2.5, 0.6),
		grow = Vector3.new(4, 0.3, 4),
		time = 0.22,
		hold = 0,
		color = WHITE,
		alpha = { 0.1, 1 },
	})
	if normal.Y > 0.6 then
		Kit.groundMark("frost", point, normal, 3.5, { el = el, budget = budget, life = HOLD + 1.6 })
	end
	if isLead(data) then
		Kit.floorLight(point, el.Light, 9, 1.6, 0.3, { budget = budget })
	end
	task.delay(HOLD, function()
		Frost.popInOrder(crystals, 0.04, el, Kit.budget.new(point, mine))
	end)
	task.delay(HOLD + 2, function() -- safety
		for _, c in ipairs(crystals) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end)
end

return IceShards
